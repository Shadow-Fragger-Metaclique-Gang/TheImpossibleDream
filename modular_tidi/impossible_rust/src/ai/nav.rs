use std::cell::Cell;
use std::collections::{HashMap, HashSet, VecDeque};

use super::grid::{cell, Annotation, GridMirror};

const STRAIGHT_COST: f32 = 10.0;
const Z_LEVEL_COST: f32 = 15.0;
/// Cost of changing z-level, same as the DM A*
const STAIR_RISE_COST: f32 = 5.0 * STRAIGHT_COST;
const BLOCKED: f32 = 10000.0;
pub const MAX_EXPANSIONS: usize = 250_000;
const ENCLOSURE_CHECK_AT: usize = 2_000;
const ENCLOSURE_LIMIT: usize = 8_000;

thread_local! {
    static LAST_EXPANSIONS: Cell<usize> = const { Cell::new(0) };
}

pub fn last_expansions() -> usize {
    LAST_EXPANSIONS.with(Cell::get)
}
/// Extra search cost allowed after the first claimed tile
pub const CLAIM_FALLBACK_COST: f32 = 4.0 * STRAIGHT_COST;
pub const NOTICE_NEAR: i32 = 5;
pub const NOTICE_SIGHT: i32 = 9;
pub const QUEUE_DETOUR: f32 = 10.0 * STRAIGHT_COST;
const BREAK_COST: f32 = 100.0 * STRAIGHT_COST;
const WALL_BREAK_COST: f32 = 200.0 * STRAIGHT_COST;
const SWIM_COST: f32 = STRAIGHT_COST;
const LEAP_COST: f32 = 2.0 * STRAIGHT_COST;
const ROCK_COSTS: [f32; 4] = [150.0 * STRAIGHT_COST, 30.0 * STRAIGHT_COST, 10.0 * STRAIGHT_COST, 10.0 * STRAIGHT_COST];
const WALL_SMASH_COSTS: [f32; 4] = [WALL_BREAK_COST, 30.0 * STRAIGHT_COST, 10.0 * STRAIGHT_COST, 10.0 * STRAIGHT_COST];
const OBJECT_SMASH_COSTS: [f32; 4] = [BREAK_COST, 10.0 * STRAIGHT_COST, 3.0 * STRAIGHT_COST, 3.0 * STRAIGHT_COST];
const DESCENT_COST: f32 = 3.0 * STRAIGHT_COST;
const SCALE_COST: f32 = 4.0 * STRAIGHT_COST;
const HANG_COST: f32 = 100.0 * STRAIGHT_COST;

/// Used to avoid ending a path on a tile claimed by another mob
pub struct StopRule<'a> {
    pub min_dist: i32,
    pub claims: &'a HashMap<u32, u32>,
    pub claimer: u32,
}

#[derive(Clone, Copy, Default, Debug, PartialEq)]
pub struct PathProfile {
    pub smash: bool,
    pub provoked: bool,
    pub strength_bonus: f32,
    pub weapon_force: f32,
    pub no_doors: bool,
    pub cardinal: bool,
    pub short_sighted: bool,
    pub breaks_in: bool,
    pub seeks_way_in: bool,
    pub swims: bool,
    pub swims_if_trapped: bool,
    pub leap: i32,
    pub no_climb: bool,
    pub digs: bool,
    pub smashes: bool,
    pub descends: bool,
    pub scales: bool,
    pub clings: bool,
    pub pace: usize,
}

pub const NO_CLIMB: u32 = 1 << 24;
pub const DIGS: u32 = 1 << 25;
pub const SMASHES: u32 = 1 << 26;
pub const PACE_SHIFT: u32 = 27;
pub const SCALES: u32 = 1 << 29;
pub const CLINGS: u32 = 1 << 30;
pub const ABILITY_SHIFT: u32 = 24;
pub const ABILITY_MASK: u32 = 127;

impl PathProfile {
    pub fn unpack(bits: u32) -> PathProfile {
        PathProfile {
            smash: bits & 1 != 0,
            provoked: bits & 2 != 0,
            no_doors: bits & 4 != 0,
            cardinal: bits & 8 != 0,
            strength_bonus: ((bits >> 4) & 0xFF) as f32,
            weapon_force: ((bits >> 12) & 0x3F) as f32,
            leap: ((bits >> 18) & 3) as i32,
            swims: bits & (1 << 20) != 0,
            swims_if_trapped: bits & (1 << 21) != 0,
            short_sighted: bits & (1 << 22) != 0,
            breaks_in: bits & (1 << 22 | SMASHES) != 0,
            descends: bits & (1 << 22) != 0,
            seeks_way_in: bits & (1 << 23) != 0,
            no_climb: bits & NO_CLIMB != 0,
            digs: bits & DIGS != 0,
            smashes: bits & SMASHES != 0,
            scales: bits & SCALES != 0,
            clings: bits & CLINGS != 0,
            pace: ((bits >> PACE_SHIFT) & 3) as usize,
        }
    }
}

pub fn key(x: i32, y: i32, z: i32) -> u32 {
    x as u32 | ((y as u32) << 12) | ((z as u32) << 24)
}

pub(crate) fn key_x(key: u32) -> i32 {
    (key & 0xFFF) as i32
}

pub(crate) fn key_y(key: u32) -> i32 {
    ((key >> 12) & 0xFFF) as i32
}

pub(crate) fn key_z(key: u32) -> i32 {
    ((key >> 24) & 0x7F) as i32
}

fn heuristic(x: i32, y: i32, z: i32, tx: i32, ty: i32, tz: i32) -> f32 {
    ((x - tx).abs() + (y - ty).abs()) as f32 * STRAIGHT_COST + (z - tz).abs() as f32 * Z_LEVEL_COST
}

fn laterally_admissible(code: u8, profile: &PathProfile) -> bool {
    let class = code & cell::CLASS_MASK;
    if cell::swim(code) {
        return profile.swims;
    }
    if class == cell::CLASS_UNSAFE || code & cell::OPENSPACE != 0 {
        return false;
    }
    if profile.no_climb && class == cell::CLASS_CLIMB {
        return false;
    }
    if code & cell::TURF_DENSE == 0 {
        return true;
    }
    profile.smash && class == cell::CLASS_WINDOW || profile.breaks_in && class == cell::CLASS_BREAKABLE || profile.digs && cell::rock(code)
}

fn enclosed(mirror: &GridMirror, goal: (i32, i32, i32), start: u32, profile: &PathProfile, min_dist: i32) -> bool {
    let mut lenient = *profile;
    lenient.swims |= profile.swims_if_trapped;
    let mut seen: HashSet<u32> = HashSet::new();
    let mut queue: VecDeque<u32> = VecDeque::new();
    for dy in -min_dist..=min_dist {
        for dx in -(min_dist - dy.abs())..=(min_dist - dy.abs()) {
            if mirror.in_bounds(goal.0 + dx, goal.1 + dy, goal.2) && seen.insert(key(goal.0 + dx, goal.1 + dy, goal.2)) {
                queue.push_back(key(goal.0 + dx, goal.1 + dy, goal.2));
            }
        }
    }
    while let Some(here) = queue.pop_front() {
        if here == start {
            return false;
        }
        if seen.len() > ENCLOSURE_LIMIT {
            return false;
        }
        let (x, y, z) = (key_x(here), key_y(here), key_z(here));
        let code = mirror.cell_at(x, y, z);
        let levels = [mirror.z_above(z), mirror.z_below(z)];
        let hatched = levels.iter().any(|&level| level != 0 && mirror.in_bounds(x, y, level) && cell::z_mover(mirror.cell_at(x, y, level)));
        if !hatched && !laterally_admissible(code, &lenient) {
            continue;
        }
        let mut from = |x: i32, y: i32, z: i32| {
            if mirror.in_bounds(x, y, z) && seen.insert(key(x, y, z)) {
                queue.push_back(key(x, y, z));
            }
        };
        for dy in -1..=1 {
            for dx in -1..=1 {
                from(x + dx, y + dy, z);
            }
        }
        for link in mirror.stair_links_at(x, y, z).into_iter().filter(|&link| link != 0) {
            from(key_x(link), key_y(link), key_z(link));
        }
        for level in levels.into_iter().filter(|&level| level != 0) {
            from(x, y, level);
        }
        if (profile.scales && cell::footing(code) || profile.clings && code & cell::TURF_DENSE != 0) && levels[1] != 0 && mirror.in_bounds(x, y, levels[1]) && cell::scalable(mirror.cell_at(x, y, levels[1])) {
            for (dx, dy) in [(0, 1), (0, -1), (1, 0), (-1, 0)] {
                if mirror.in_bounds(x + dx, y + dy, z) && cell::dry_gap(mirror.cell_at(x + dx, y + dy, z)) {
                    from(x + dx, y + dy, levels[1]);
                }
            }
        }
        if !cell::footing(code) {
            continue;
        }
        for (dx, dy) in [(0, 1), (0, -1), (1, 0), (-1, 0)] {
            for span in 1..=profile.leap + 1 {
                let (nx, ny) = (x + dx * span, y + dy * span);
                if !mirror.in_bounds(nx, ny, z) {
                    break;
                }
                if cell::gap(mirror.cell_at(nx, ny, z)) {
                    continue;
                }
                if span > 1 {
                    from(nx, ny, z);
                }
                break;
            }
        }
        if profile.descends && levels[0] != 0 && mirror.in_bounds(x, y, levels[0]) && cell::dry_gap(mirror.cell_at(x, y, levels[0])) {
            for (dx, dy) in [(0, 1), (0, -1), (1, 0), (-1, 0)] {
                from(x + dx, y + dy, levels[0]);
            }
        }
    }
    true
}

fn leap_landing(mirror: &GridMirror, x: i32, y: i32, z: i32, dx: i32, dy: i32, reach: i32) -> Option<(u32, u8, i32)> {
    for span in 1..=reach + 1 {
        let (nx, ny) = (x + dx * span, y + dy * span);
        if !mirror.in_bounds(nx, ny, z) {
            return None;
        }
        let code = mirror.cell_at(nx, ny, z);
        if cell::gap(code) {
            continue;
        }
        return (span > 1 && cell::footing(code)).then(|| (key(nx, ny, z), code, span));
    }
    None
}

#[allow(clippy::too_many_arguments)]
pub fn move_cost(
    mirror: &GridMirror,
    _fx: i32,
    _fy: i32,
    fz: i32,
    tx: i32,
    ty: i32,
    tz: i32,
    profile: &PathProfile,
) -> f32 {
    entry_cost(mirror, mirror.cell_at(tx, ty, tz), fz, tx, ty, tz, profile)
}

fn pit_floor(mirror: &GridMirror, x: i32, y: i32, z: i32) -> Option<u32> {
    let below = mirror.z_below(z);
    (below != 0 && cell::dry_gap(mirror.cell_at(x, y, z)) && mirror.in_bounds(x, y, below)).then(|| key(x, y, below))
}

pub fn notice(mirror: &GridMirror, x: i32, y: i32, z: i32, noticed: &mut HashSet<u32>) {
    if mirror.openings().is_empty() {
        return;
    }
    for ny in y - NOTICE_SIGHT..=y + NOTICE_SIGHT {
        for nx in x - NOTICE_SIGHT..=x + NOTICE_SIGHT {
            if !mirror.in_bounds(nx, ny, z) {
                continue;
            }
            let Some(opening) = mirror.openings().get(&key(nx, ny, z)).or_else(|| pit_floor(mirror, nx, ny, z).and_then(|floor| mirror.openings().get(&floor))) else {
                continue;
            };
            if noticed.contains(&opening.serial) {
                continue;
            }
            let near = (nx - x).abs().max((ny - y).abs()) <= NOTICE_NEAR;
            let seen = || [(0, 0), (0, 1), (0, -1), (1, 0), (-1, 0)].iter().any(|&(dx, dy)| !mirror.los_blocked(x, y, z, nx + dx, ny + dy, z, true));
            if near || seen() {
                noticed.insert(opening.serial);
            }
        }
    }
}

fn believed_cell(mirror: &GridMirror, from: u32, into: u32, noticed: &mut Option<&mut HashSet<u32>>) -> Option<u8> {
    let code = mirror.cell_at(key_x(into), key_y(into), key_z(into));
    let Some(noticed) = noticed.as_deref_mut() else {
        return Some(code);
    };
    let Some(opening) = mirror.openings().get(&into) else {
        return Some(code);
    };
    if noticed.contains(&opening.serial) {
        return Some(code);
    }
    if mirror.openings().get(&from).is_some_and(|behind| noticed.contains(&behind.serial)) {
        noticed.insert(opening.serial);
        return Some(code);
    }
    (cell::barrier(opening.was) < cell::SOLID || cell::breakable(opening.was)).then_some(opening.was)
}

fn crosses_only(mirror: &GridMirror, path: &[f32], allowed: impl Fn(u8) -> bool) -> bool {
    !path.is_empty() && path.as_chunks::<3>().0.iter().skip(1).all(|p| allowed(mirror.cell_at(p[0] as i32, p[1] as i32, p[2] as i32)))
}

pub fn open_route(mirror: &GridMirror, path: &[f32]) -> bool {
    crosses_only(mirror, path, |code| cell::barrier(code) < cell::SOLID)
}

pub fn usable_route(mirror: &GridMirror, path: &[f32], profile: &PathProfile) -> bool {
    crosses_only(mirror, path, |code| cell::barrier(code) < cell::SOLID || profile.breaks_in && cell::breakable(code) || profile.swims && cell::swim(code) || profile.digs && cell::rock(code))
}

#[allow(clippy::too_many_arguments)]
fn entry_cost(mirror: &GridMirror, code: u8, fz: i32, tx: i32, ty: i32, tz: i32, profile: &PathProfile) -> f32 {
    if cell::swim(code) {
        return if profile.swims { STRAIGHT_COST + SWIM_COST } else { BLOCKED };
    }
    if profile.breaks_in && cell::breakable(code) {
        let pace = if profile.smashes { profile.pace } else { 0 };
        return STRAIGHT_COST + if code & cell::TURF_DENSE != 0 { WALL_SMASH_COSTS[pace] } else { OBJECT_SMASH_COSTS[pace] };
    }
    if profile.digs && cell::rock(code) {
        return STRAIGHT_COST + ROCK_COSTS[profile.pace];
    }
    if code & cell::TURF_DENSE != 0 {
        return BLOCKED;
    }
    let obstacle = match code & cell::CLASS_MASK {
        cell::CLASS_NONE => 0.0,
        cell::CLASS_DOOR => {
            if profile.no_doors {
                return BLOCKED;
            }
            10.0
        }
        cell::CLASS_DOOR_LOCKED => {
            if !profile.provoked {
                return BLOCKED;
            }
            let mut integrity = mirror.annotation_at(tx, ty, tz, Annotation::DoorIntegrity) as f32;
            if integrity <= 0.0 {
                integrity = 100.0;
            }
            if profile.weapon_force > 0.0 {
                let denominator = profile.weapon_force + profile.strength_bonus;
                let break_difficulty = integrity / if denominator < 1.0 { 1.0 } else { denominator };
                let cost = 100.0 * break_difficulty;
                if cost < 50.0 {
                    50.0
                } else {
                    cost
                }
            } else if profile.strength_bonus > 20.0 {
                let cost = 200.0 - profile.strength_bonus;
                if cost < 100.0 {
                    100.0
                } else {
                    cost
                }
            } else {
                return BLOCKED;
            }
        }
        cell::CLASS_CLIMB => {
            if profile.no_climb {
                return BLOCKED;
            }
            15.0
        }
        cell::CLASS_WINDOW => {
            let cost = 50.0 - profile.strength_bonus;
            if cost < 5.0 {
                5.0
            } else {
                cost
            }
        }
        _ => return BLOCKED,
    };
    if fz != tz {
        return Z_LEVEL_COST + obstacle;
    }
    STRAIGHT_COST + obstacle
}

#[derive(Clone, Copy, Default)]
struct SearchNode {
    cost: f32,
    parent: u32,
    has_parent: bool,
    closed: bool,
}

#[derive(Clone, Copy)]
struct OpenEntry {
    estimate: f32,
    key: u32,
}

#[derive(Default)]
struct OpenList {
    heap: Vec<OpenEntry>,
}

impl OpenList {
    fn ranks_below(a: &OpenEntry, b: &OpenEntry) -> bool {
        a.estimate > b.estimate
    }

    fn is_empty(&self) -> bool {
        self.heap.is_empty()
    }

    fn top(&self) -> OpenEntry {
        self.heap[0]
    }

    fn push(&mut self, entry: OpenEntry) {
        self.heap.push(entry);
        let count = self.heap.len();
        if count >= 2 {
            self.sift_up(count - 1, 0, entry);
        }
    }

    fn pop(&mut self) {
        let count = self.heap.len();
        if count >= 2 {
            let last = count - 1;
            let value = self.heap[last];
            self.heap[last] = self.heap[0];
            self.sift_hole_down(0, last, value);
        }
        self.heap.pop();
    }

    fn sift_up(&mut self, mut hole: usize, top: usize, value: OpenEntry) {
        while top < hole {
            let parent = (hole - 1) >> 1;
            if !Self::ranks_below(&self.heap[parent], &value) {
                break;
            }
            self.heap[hole] = self.heap[parent];
            hole = parent;
        }
        self.heap[hole] = value;
    }

    fn sift_hole_down(&mut self, mut hole: usize, bottom: usize, value: OpenEntry) {
        let top = hole;
        let mut index = hole;
        let max_non_leaf = (bottom - 1) >> 1;
        while index < max_non_leaf {
            index = 2 * index + 2;
            if Self::ranks_below(&self.heap[index], &self.heap[index - 1]) {
                index -= 1;
            }
            self.heap[hole] = self.heap[index];
            hole = index;
        }
        if index == max_non_leaf && bottom.is_multiple_of(2) {
            self.heap[hole] = self.heap[bottom - 1];
            hole = bottom - 1;
        }
        self.sift_up(hole, top, value);
    }
}

#[allow(clippy::too_many_arguments)]
pub fn find_path(
    mirror: &GridMirror,
    sx: i32,
    sy: i32,
    sz: i32,
    tx: i32,
    ty: i32,
    tz: i32,
    max_cost: f32,
    profile: &PathProfile,
) -> Vec<f32> {
    find_path_avoiding(mirror, sx, sy, sz, tx, ty, tz, max_cost, profile, &HashSet::new())
}

#[allow(clippy::too_many_arguments)]
pub fn find_path_avoiding(
    mirror: &GridMirror,
    sx: i32,
    sy: i32,
    sz: i32,
    tx: i32,
    ty: i32,
    tz: i32,
    max_cost: f32,
    profile: &PathProfile,
    avoid: &HashSet<u32>,
) -> Vec<f32> {
    find_path_stopping(mirror, sx, sy, sz, tx, ty, tz, max_cost, profile, avoid, None)
}

fn trace_path(nodes: &mut HashMap<u32, SearchNode>, end: u32) -> Vec<f32> {
    let mut out = Vec::new();
    let mut reversed = Vec::new();
    let mut walk = end;
    loop {
        reversed.push(walk);
        let node = *nodes.entry(walk).or_default();
        if !node.has_parent {
            break;
        }
        walk = node.parent;
        if reversed.len() > nodes.len() {
            return out;
        }
    }
    out.reserve(reversed.len() * 3);
    for &step in reversed.iter().rev() {
        out.extend_from_slice(&[key_x(step) as f32, key_y(step) as f32, key_z(step) as f32]);
    }
    out
}

#[allow(clippy::too_many_arguments)]
pub fn find_path_stopping(
    mirror: &GridMirror,
    sx: i32,
    sy: i32,
    sz: i32,
    tx: i32,
    ty: i32,
    tz: i32,
    max_cost: f32,
    profile: &PathProfile,
    avoid: &HashSet<u32>,
    stop: Option<&StopRule>,
) -> Vec<f32> {
    find_path_believing(mirror, sx, sy, sz, tx, ty, tz, max_cost, profile, avoid, stop, None).0
}

#[allow(clippy::too_many_arguments)]
pub fn find_path_believing(
    mirror: &GridMirror,
    sx: i32,
    sy: i32,
    sz: i32,
    tx: i32,
    ty: i32,
    tz: i32,
    max_cost: f32,
    profile: &PathProfile,
    avoid: &HashSet<u32>,
    stop: Option<&StopRule>,
    mut noticed: Option<&mut HashSet<u32>>,
) -> (Vec<f32>, f32) {
    let out = (Vec::new(), 0.0);
    if !mirror.in_bounds(sx, sy, sz) || !mirror.in_bounds(tx, ty, tz) {
        return out;
    }
    let start = key(sx, sy, sz);
    let goal = key(tx, ty, tz);
    let mut nodes: HashMap<u32, SearchNode> = HashMap::new();
    let mut open = OpenList::default();
    nodes.insert(start, SearchNode::default());
    open.push(OpenEntry {
        estimate: heuristic(sx, sy, sz, tx, ty, tz),
        key: start,
    });

    let mut expansions = 0usize;
    let mut neighbors = [(0u32, 0u8, 0.0f32); 20];
    let mut fallback: Option<(u32, f32)> = None;
    while !open.is_empty() {
        let current = open.top().key;
        open.pop();

        let current_node = nodes.entry(current).or_default();
        if current_node.closed {
            continue;
        }
        current_node.closed = true;
        let current_cost = current_node.cost;

        if current == goal {
            return (trace_path(&mut nodes, current), current_cost);
        }
        if let Some(rule) = stop {
            let (cx, cy, cz) = (key_x(current), key_y(current), key_z(current));
            if cz == tz && (cx - tx).abs() + (cy - ty).abs() <= rule.min_dist {
                match rule.claims.get(&current) {
                    Some(&owner) if owner != rule.claimer => {
                        if fallback.is_none() {
                            fallback = Some((current, current_cost));
                        }
                    }
                    _ => return (trace_path(&mut nodes, current), current_cost),
                }
            }
            if let Some((claimed, claimed_cost)) = fallback {
                if current_cost > claimed_cost + CLAIM_FALLBACK_COST {
                    return (trace_path(&mut nodes, claimed), claimed_cost);
                }
            }
        }

        expansions += 1;
        LAST_EXPANSIONS.with(|count| count.set(expansions));
        if expansions == ENCLOSURE_CHECK_AT && fallback.is_none() && enclosed(mirror, (tx, ty, tz), start, profile, stop.map_or(0, |rule| rule.min_dist)) {
            return out;
        }
        if expansions > MAX_EXPANSIONS {
            return match fallback {
                Some((claimed, claimed_cost)) => (trace_path(&mut nodes, claimed), claimed_cost),
                None => out,
            };
        }

        let (cx, cy, cz) = (key_x(current), key_y(current), key_z(current));
        let stairs = mirror.stair_links_at(cx, cy, cz);
        let mut neighbor_count = 0;
        for dy in -1..=1 {
            for dx in -1..=1 {
                if (dx == 0 && dy == 0) || (profile.cardinal && dx != 0 && dy != 0) {
                    continue;
                }
                let (nx, ny) = (cx + dx, cy + dy);
                if !mirror.in_bounds(nx, ny, cz) {
                    continue;
                }
                // Walking off a stair toward its partner changes z instead
                if stairs.iter().any(|&link| link != 0 && key_x(link) == nx && key_y(link) == ny) {
                    continue;
                }
                let candidate = key(nx, ny, cz);
                let Some(code) = believed_cell(mirror, current, candidate, &mut noticed) else {
                    continue;
                };
                let (candidate, code, extra) = if profile.descends && (dx == 0 || dy == 0) && cell::dry_gap(code) {
                    let Some(floor) = pit_floor(mirror, nx, ny, cz) else {
                        continue;
                    };
                    match believed_cell(mirror, current, floor, &mut noticed) {
                        Some(landing) if cell::footing(landing) => (floor, landing, DESCENT_COST),
                        _ => continue,
                    }
                } else {
                    (candidate, code, 0.0)
                };
                if !laterally_admissible(code, profile) {
                    continue;
                }
                if candidate != goal && avoid.contains(&candidate) {
                    continue;
                }
                // Never stop on the target's tile
                if candidate == goal && stop.is_some_and(|rule| rule.min_dist > 0) {
                    continue;
                }
                neighbors[neighbor_count] = (candidate, code, extra);
                neighbor_count += 1;
            }
        }
        for &link in stairs.iter().filter(|&&link| link != 0) {
            let Some(code) = believed_cell(mirror, current, link, &mut noticed) else {
                continue;
            };
            if !laterally_admissible(code, profile) {
                continue;
            }
            if link != goal && avoid.contains(&link) {
                continue;
            }
            if link == goal && stop.is_some_and(|rule| rule.min_dist > 0) {
                continue;
            }
            neighbors[neighbor_count] = (link, code, 0.0);
            neighbor_count += 1;
        }
        if cell::z_mover(mirror.cell_at(cx, cy, cz)) {
            let above = mirror.z_above(cz);
            if above != 0 && mirror.in_bounds(cx, cy, above) {
                let hatch = key(cx, cy, above);
                if let Some(code) = believed_cell(mirror, current, hatch, &mut noticed) {
                    neighbors[neighbor_count] = (hatch, code, 0.0);
                    neighbor_count += 1;
                }
            }
            let below = mirror.z_below(cz);
            if below != 0 && mirror.in_bounds(cx, cy, below) {
                let hatch = key(cx, cy, below);
                if let Some(code) = believed_cell(mirror, current, hatch, &mut noticed) {
                    neighbors[neighbor_count] = (hatch, code, 0.0);
                    neighbor_count += 1;
                }
            }
        }

        let above = mirror.z_above(cz);
        if (profile.scales || profile.clings) && above != 0 && mirror.in_bounds(cx, cy, above) && cell::dry_gap(mirror.cell_at(cx, cy, above)) {
            for (dx, dy) in [(0, 1), (0, -1), (1, 0), (-1, 0)] {
                let (nx, ny) = (cx + dx, cy + dy);
                if !mirror.in_bounds(nx, ny, cz) || !cell::scalable(mirror.cell_at(nx, ny, cz)) {
                    continue;
                }
                let rim = key(nx, ny, above);
                let Some(code) = believed_cell(mirror, current, rim, &mut noticed) else {
                    continue;
                };
                let hangs = code & cell::TURF_DENSE != 0;
                if hangs && !(profile.clings && laterally_admissible(code, profile)) || !hangs && !(profile.scales && cell::footing(code)) {
                    continue;
                }
                if rim != goal && avoid.contains(&rim) || rim == goal && stop.is_some_and(|rule| rule.min_dist > 0) {
                    continue;
                }
                neighbors[neighbor_count] = (rim, code, if hangs { SCALE_COST + HANG_COST } else { SCALE_COST });
                neighbor_count += 1;
            }
        }

        for (dx, dy) in [(0, 1), (0, -1), (1, 0), (-1, 0)] {
            let Some((landing, code, span)) = leap_landing(mirror, cx, cy, cz, dx, dy, profile.leap) else {
                continue;
            };
            if landing != goal && avoid.contains(&landing) || landing == goal && stop.is_some_and(|rule| rule.min_dist > 0) {
                continue;
            }
            neighbors[neighbor_count] = (landing, code, LEAP_COST + STRAIGHT_COST * (span - 1) as f32);
            neighbor_count += 1;
        }

        for &(neighbor, code, extra) in &neighbors[..neighbor_count] {
            let known = nodes.get(&neighbor).copied();
            if known.is_some_and(|node| node.closed) {
                continue;
            }
            let (nx, ny, nz) = (key_x(neighbor), key_y(neighbor), key_z(neighbor));
            let step = extra
                + if nz != cz && (nx != cx || ny != cy) {
                    entry_cost(mirror, code, nz, nx, ny, nz, profile) + STAIR_RISE_COST
                } else {
                    entry_cost(mirror, code, cz, nx, ny, nz, profile)
                };
            let tentative = current_cost + step;
            if max_cost > 0.0 && tentative > max_cost {
                continue;
            }
            if known.is_some_and(|node| tentative >= node.cost) {
                continue;
            }
            let node = nodes.entry(neighbor).or_default();
            node.cost = tentative;
            node.parent = current;
            node.has_parent = true;
            open.push(OpenEntry {
                estimate: tentative + heuristic(nx, ny, nz, tx, ty, tz),
                key: neighbor,
            });
        }
    }
    match fallback {
        Some((claimed, claimed_cost)) => (trace_path(&mut nodes, claimed), claimed_cost),
        None => out,
    }
}
