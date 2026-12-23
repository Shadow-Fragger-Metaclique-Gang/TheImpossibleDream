use std::collections::{HashMap, HashSet};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Mutex, MutexGuard};

use super::grid::{Annotation, GridMirror};
use super::nav::{find_path_believing, key, key_x, key_y, key_z, notice, open_route, usable_route, PathProfile, StopRule, ABILITY_MASK, ABILITY_SHIFT, QUEUE_DETOUR};
use crate::byond::{self, Args, Value};

static MIRROR: Mutex<Option<GridMirror>> = Mutex::new(None);
static GENERATION: AtomicU64 = AtomicU64::new(0);

fn changed() {
    GENERATION.fetch_add(1, Ordering::Release);
}

pub(super) fn snapshot(copy: &mut Option<GridMirror>, seen: &mut u64) {
    let generation = GENERATION.load(Ordering::Acquire);
    if copy.is_some() && generation == *seen {
        return;
    }
    let guard = mirror();
    *copy = guard.clone();
    *seen = generation;
}

pub(super) fn claims_snapshot() -> HashMap<u32, u32> {
    with_claims(|claims| claims.by_turf.clone())
}

/// Copy of SSai tile claims
#[derive(Default)]
pub struct Claims {
    pub by_turf: HashMap<u32, u32>,
    by_claimer: HashMap<u32, u32>,
}

impl Claims {
    pub fn claim(&mut self, turf: u32, claimer: u32) {
        self.release(claimer);
        if let Some(previous) = self.by_turf.insert(turf, claimer) {
            self.by_claimer.remove(&previous);
        }
        self.by_claimer.insert(claimer, turf);
    }

    pub fn release(&mut self, claimer: u32) {
        if let Some(turf) = self.by_claimer.remove(&claimer) {
            if self.by_turf.get(&turf) == Some(&claimer) {
                self.by_turf.remove(&turf);
            }
        }
    }

    pub fn clear(&mut self) {
        self.by_turf.clear();
        self.by_claimer.clear();
    }
}

static CLAIMS: Mutex<Option<Claims>> = Mutex::new(None);
static BLOCKERS: Mutex<Vec<u32>> = Mutex::new(Vec::new());

const BLOCKER_RANGE: i32 = 15;

pub fn set_blockers(flat: &[f32]) {
    let mut guard = BLOCKERS.lock().unwrap_or_else(|poisoned| poisoned.into_inner());
    guard.clear();
    guard.extend(flat.as_chunks::<3>().0.iter().map(|p| key(p[0] as i32, p[1] as i32, p[2] as i32)));
}

pub fn blockers_near(start: (i32, i32, i32), goal: (i32, i32, i32), into: &mut HashSet<u32>) {
    let start_key = key(start.0, start.1, start.2);
    let goal_key = key(goal.0, goal.1, goal.2);
    let guard = BLOCKERS.lock().unwrap_or_else(|poisoned| poisoned.into_inner());
    for &blocker in guard.iter() {
        if blocker == start_key || blocker == goal_key {
            continue;
        }
        let (x, y, z) = (super::nav::key_x(blocker), super::nav::key_y(blocker), super::nav::key_z(blocker));
        if (z == start.2 || z == goal.2) && (x - start.0).abs() <= BLOCKER_RANGE && (y - start.1).abs() <= BLOCKER_RANGE {
            into.insert(blocker);
        }
    }
}

static NOTICED: Mutex<Option<HashMap<u32, HashSet<u32>>>> = Mutex::new(None);

fn with_noticed<T>(body: impl FnOnce(&mut HashMap<u32, HashSet<u32>>) -> T) -> T {
    let mut guard = NOTICED.lock().unwrap_or_else(|poisoned| poisoned.into_inner());
    body(guard.get_or_insert_with(HashMap::new))
}

pub(super) fn start_noticing(profile: u32, claimer: u32) {
    if PathProfile::unpack(profile).short_sighted {
        with_noticed(|table| {
            table.entry(claimer).or_default();
        });
    }
}

pub fn forget(claimer: u32) {
    with_noticed(|table| table.remove(&claimer));
}

#[allow(clippy::too_many_arguments)]
pub(super) fn search(
    grid: &GridMirror,
    claims: &HashMap<u32, u32>,
    start: (i32, i32, i32),
    goal: (i32, i32, i32),
    max_cost: f32,
    profile: u32,
    avoid: &HashSet<u32>,
    min_dist: i32,
    claimer: u32,
) -> Vec<f32> {
    let mut profile = PathProfile::unpack(profile);
    if profile.swims_if_trapped && !profile.swims {
        let dry = search_as(grid, claims, start, goal, max_cost, profile, avoid, min_dist, claimer);
        if !dry.is_empty() {
            return dry;
        }
        profile.swims = true;
    }
    search_as(grid, claims, start, goal, max_cost, profile, avoid, min_dist, claimer)
}

#[allow(clippy::too_many_arguments)]
fn search_as(
    grid: &GridMirror,
    claims: &HashMap<u32, u32>,
    start: (i32, i32, i32),
    goal: (i32, i32, i32),
    max_cost: f32,
    profile: PathProfile,
    avoid: &HashSet<u32>,
    min_dist: i32,
    claimer: u32,
) -> Vec<f32> {
    let rule = StopRule { min_dist, claims, claimer };
    let mut noticed = profile.short_sighted.then(|| with_noticed(|table| table.get(&claimer).cloned().unwrap_or_default()));
    let known = noticed.as_ref().map_or(0, HashSet::len);
    if let Some(noticed) = noticed.as_mut() {
        notice(grid, start.0, start.1, start.2, noticed);
    }
    let route = |avoid: &HashSet<u32>, noticed: Option<&mut HashSet<u32>>| {
        find_path_believing(
            grid,
            start.0,
            start.1,
            start.2,
            goal.0,
            goal.1,
            goal.2,
            max_cost,
            &profile,
            avoid,
            (min_dist > 0).then_some(&rule),
            noticed,
        )
    };
    if !profile.short_sighted {
        return route(avoid, None).0;
    }
    let plan = |mut noticed: Option<&mut HashSet<u32>>| {
        let (direct, direct_cost) = route(&HashSet::new(), noticed.as_deref_mut());
        let Some(crowd) = direct.as_chunks::<3>().0.iter().position(|p| avoid.contains(&key(p[0] as i32, p[1] as i32, p[2] as i32))) else {
            return direct;
        };
        let (around, around_cost) = route(avoid, noticed);
        if !usable_route(grid, &direct, &profile) || usable_route(grid, &around, &profile) && around_cost <= direct_cost + QUEUE_DETOUR {
            return around;
        }
        direct[..crowd.max(1) * 3].to_vec()
    };
    let mut path = plan(noticed.as_mut());
    if profile.seeks_way_in && !open_route(grid, &path) && grid.openings().values().any(|opening| noticed.as_ref().is_some_and(|noticed| !noticed.contains(&opening.serial))) {
        let known = plan(None);
        if open_route(grid, &known) {
            path = known;
        }
    }
    if let Some(noticed) = noticed.filter(|noticed| noticed.len() > known) {
        with_noticed(|table| {
            if let Some(kept) = table.get_mut(&claimer) {
                kept.extend(noticed);
            }
        });
    }
    path
}

pub fn unnoticed(here: (i32, i32, i32), reach: i32, claimer: u32) -> Result<Vec<f32>, String> {
    let noticed = with_noticed(|table| table.get(&claimer).cloned().unwrap_or_default());
    with_mirror(|grid| {
        Ok(grid
            .openings()
            .iter()
            .filter(|(_, opening)| !noticed.contains(&opening.serial))
            .map(|(&cell, _)| (key_x(cell), key_y(cell), key_z(cell)))
            .filter(|&(x, y, _)| (x - here.0).abs() <= reach && (y - here.1).abs() <= reach)
            .flat_map(|(x, y, z)| [x as f32, y as f32, z as f32])
            .collect())
    })
}

pub fn with_claims<T>(body: impl FnOnce(&mut Claims) -> T) -> T {
    let mut guard = CLAIMS.lock().unwrap_or_else(|poisoned| poisoned.into_inner());
    body(guard.get_or_insert_with(Claims::default))
}

fn mirror() -> MutexGuard<'static, Option<GridMirror>> {
    MIRROR.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

pub(crate) fn with_mirror<T>(body: impl FnOnce(&mut GridMirror) -> Result<T, String>) -> Result<T, String> {
    let mut guard = mirror();
    let grid = guard.as_mut().ok_or_else(|| "state:nav grid not initialised".to_string())?;
    body(grid)
}

fn change_mirror<T>(body: impl FnOnce(&mut GridMirror) -> Result<T, String>) -> Result<T, String> {
    let mut guard = mirror();
    let grid = guard.as_mut().ok_or_else(|| "state:nav grid not initialised".to_string())?;
    let out = body(grid);
    changed();
    drop(guard);
    out
}

fn ok() -> Result<Value, String> {
    byond::string("ok")
}

macro_rules! export {
    ($name:ident, |$args:ident| $body:block) => {
        #[no_mangle]
        pub unsafe extern "C" fn $name(n: u32, v: *const Value) -> Value {
            let $args = unsafe { Args::new(n, v) };
            byond::export(move || $body)
        }
    };
}

pub(super) use export;

pub fn init(width: i32, height: i32, levels: i32, links: &[f32]) -> Result<(), String> {
    let mut grid = GridMirror::default();
    if !grid.init(width, height, levels) {
        return Err(format!("args:bad grid size {width}x{height}x{levels}"));
    }
    for link in links.as_chunks::<3>().0 {
        if !grid.set_z_link(link[0] as i32, link[1] as i32, link[2] as i32) {
            return Err(format!("args:bad z link {} {} {}", link[0], link[1], link[2]));
        }
    }
    let mut guard = mirror();
    *guard = Some(grid);
    with_noticed(HashMap::clear);
    changed();
    drop(guard);
    crate::minimap::reset(width, height, levels, links);
    Ok(())
}

pub fn update_cells(flat: &[f32]) -> Result<usize, String> {
    let applied = change_mirror(|grid| {
        Ok(flat
            .as_chunks::<5>()
            .0
            .iter()
            .filter(|c| grid.set_cell(c[0] as i32, c[1] as i32, c[2] as i32, c[3] as u8))
            .count())
    });
    crate::minimap::update(flat);
    applied
}

pub fn update_edges(flat: &[f32]) -> Result<usize, String> {
    change_mirror(|grid| {
        Ok(flat
            .as_chunks::<4>()
            .0
            .iter()
            .filter(|c| grid.set_edge(c[0] as i32, c[1] as i32, c[2] as i32, c[3] as u8))
            .count())
    })
}

pub fn update_door_integrity(flat: &[f32]) -> Result<usize, String> {
    change_mirror(|grid| {
        Ok(flat
            .as_chunks::<4>()
            .0
            .iter()
            .filter(|c| {
                grid.set_annotation(c[0] as i32, c[1] as i32, c[2] as i32, Annotation::DoorIntegrity, c[3].clamp(0.0, 65535.0) as u16)
            })
            .count())
    })
}

pub fn update_stairs(flat: &[f32]) -> Result<usize, String> {
    change_mirror(|grid| {
        Ok(flat
            .as_chunks::<9>()
            .0
            .iter()
            .filter(|c| {
                let targets: Vec<(i32, i32, i32)> = c[3..]
                    .as_chunks::<3>()
                    .0
                    .iter()
                    .filter(|t| t[2] > 0.0)
                    .map(|t| (t[0] as i32, t[1] as i32, t[2] as i32))
                    .collect();
                grid.set_stair_links(c[0] as i32, c[1] as i32, c[2] as i32, &targets)
            })
            .count())
    })
}

/// `min_dist` > 0 skips claimed tiles
#[allow(clippy::too_many_arguments)]
pub fn find(
    start: (i32, i32, i32),
    goal: (i32, i32, i32),
    max_cost: f32,
    profile: u32,
    avoid: &[f32],
    min_dist: i32,
    claimer: u32,
    use_blockers: bool,
) -> Result<Vec<f32>, String> {
    let mut blocked: HashSet<u32> = avoid
        .as_chunks::<3>()
        .0
        .iter()
        .map(|p| key(p[0] as i32, p[1] as i32, p[2] as i32))
        .collect();
    if use_blockers {
        blockers_near(start, goal, &mut blocked);
    }
    start_noticing(profile, claimer);
    with_claims(|claims| with_mirror(|grid| Ok(search(grid, &claims.by_turf, start, goal, max_cost, profile, &blocked, min_dist, claimer))))
}

fn coords(args: &Args, first: usize) -> Result<(i32, i32, i32), String> {
    Ok((args.num(first)? as i32, args.num(first + 1)? as i32, args.num(first + 2)? as i32))
}

export!(nav_init, |args| {
    let (width, height, levels) = coords(&args, 0)?;
    init(width, height, levels, &args.nums(3)?)?;
    ok()
});

export!(nav_load_rows, |args| {
    let z = args.num(0)? as i32;
    let y0 = args.num(1)? as i32;
    let y1 = args.num(2)? as i32;
    let cells = args.text(3)?;
    let edges = args.text(4)?;
    let tints = args.text(5)?;
    change_mirror(|grid| grid.load_rows(z, y0, y1, &cells, &edges).map_err(|e| format!("args:{e}")))?;
    crate::minimap::load_rows(z, y0, y1, &tints)?;
    ok()
});

export!(nav_audit_rows, |args| {
    let z = args.num(0)? as i32;
    let y0 = args.num(1)? as i32;
    let y1 = args.num(2)? as i32;
    let cells = args.text(3)?;
    let edges = args.text(4)?;
    let tints = args.text(5)?;
    let mismatches = with_mirror(|grid| grid.audit_rows(z, y0, y1, &cells, &edges, None).map_err(|e| format!("args:{e}")))?;
    byond::num((mismatches + crate::minimap::audit_rows(z, y0, y1, &tints)?) as f32)
});

export!(nav_update_cells, |args| {
    let applied = update_cells(&args.nums(0)?)?;
    byond::num(applied as f32)
});

export!(nav_update_edges, |args| {
    let applied = update_edges(&args.nums(0)?)?;
    byond::num(applied as f32)
});

export!(nav_update_doors, |args| {
    let applied = update_door_integrity(&args.nums(0)?)?;
    byond::num(applied as f32)
});

export!(nav_update_stairs, |args| {
    let applied = update_stairs(&args.nums(0)?)?;
    byond::num(applied as f32)
});

export!(nav_find_path, |args| {
    let start = coords(&args, 0)?;
    let goal = coords(&args, 3)?;
    let max_cost = args.num(6)?;
    let avoid = if args.len() > 8 { args.nums(8)? } else { Vec::new() };
    let min_dist = if args.len() > 9 { args.num(9)? as i32 } else { 0 };
    let claimer = if args.len() > 10 { args.num(10)? as u32 } else { 0 };
    let use_blockers = args.len() > 11 && args.num(11)? != 0.0;
    let abilities = if args.len() > 12 { args.num(12)? as u32 & ABILITY_MASK } else { 0 };
    let profile = args.num(7)? as u32 | abilities << ABILITY_SHIFT;
    byond::list_of_nums(&find(start, goal, max_cost, profile, &avoid, min_dist, claimer, use_blockers)?)
});

export!(nav_set_blockers, |args| {
    set_blockers(&args.nums(0)?);
    ok()
});

export!(nav_forget, |args| {
    forget(args.num(0)? as u32);
    ok()
});

export!(nav_unnoticed, |args| {
    byond::list_of_nums(&unnoticed(coords(&args, 0)?, args.num(3)? as i32, args.num(4)? as u32)?)
});

export!(nav_claim, |args| {
    let (x, y, z) = coords(&args, 0)?;
    let claimer = args.num(3)? as u32;
    with_claims(|claims| claims.claim(key(x, y, z), claimer));
    ok()
});

export!(nav_release_claim, |args| {
    let claimer = args.num(0)? as u32;
    with_claims(|claims| claims.release(claimer));
    ok()
});

export!(nav_clear_claims, |_args| {
    with_claims(|claims| claims.clear());
    ok()
});

export!(nav_claim_owner, |args| {
    let (x, y, z) = coords(&args, 0)?;
    let owner = with_claims(|claims| claims.by_turf.get(&key(x, y, z)).copied().unwrap_or(0));
    byond::num(owner as f32)
});

export!(nav_cell, |args| {
    let (x, y, z) = coords(&args, 0)?;
    let code = with_mirror(|grid| Ok(grid.cell_at(x, y, z)))?;
    byond::num(code as f32)
});
