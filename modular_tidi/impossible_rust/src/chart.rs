use std::collections::HashMap;
use std::sync::{Mutex, MutexGuard};

use crate::ai::grid::{cell, GridMirror};
use crate::ai::service::with_mirror;
use crate::byond::{self, Args, Value};
use crate::minimap::{pack, with_atlas, Atlas, Sheet, MAX_DEPTH};

pub const UNSEEN: u8 = 0xE0;

struct Page {
    sheet: Sheet,
    names: Vec<u16>,
    drawn_at: Vec<u32>,
}

impl Page {
    fn new(area: usize) -> Page {
        Page { sheet: Sheet::filled(area, UNSEEN), names: vec![0; area], drawn_at: vec![0; area] }
    }

    fn draw(&mut self, index: usize, cell: u8, name: u16, at: u32, edits: &mut Vec<(u32, u8)>) -> bool {
        self.drawn_at[index] = at;
        let renamed = std::mem::replace(&mut self.names[index], name) != name;
        if self.sheet.cells()[index] == cell {
            return renamed;
        }
        edits.push((index as u32, cell));
        true
    }
}

#[derive(Default)]
pub struct Chart {
    pages: HashMap<i32, Page>,
    sight: HashMap<i32, Vec<u32>>,
}

#[derive(Clone, Copy)]
pub struct Frame {
    pub west: i32,
    pub south: i32,
    pub east: i32,
    pub north: i32,
}

fn open_line(grid: &GridMirror, from: (i32, i32), to: (i32, i32), z: i32) -> bool {
    let (dx, dy) = (to.0 - from.0, to.1 - from.1);
    let steps = dx.abs().max(dy.abs());
    (1..steps).all(|step| {
        let along = |start: i32, delta: i32| start + (2 * delta * step + steps).div_euclid(2 * steps);
        grid.cell_at(along(from.0, dx), along(from.1, dy), z) & cell::LOS_SOFT == 0
    })
}

fn in_sight(grid: &GridMirror, eye: (i32, i32, i32), frame: Frame) -> Vec<(i32, i32)> {
    let (ex, ey, z) = eye;
    let frame = Frame {
        west: frame.west.max(1),
        south: frame.south.max(1),
        east: frame.east.min(grid.width()),
        north: frame.north.min(grid.height()),
    };
    if frame.west > frame.east || frame.south > frame.north {
        return Vec::new();
    }
    let (left, bottom) = (frame.west - 1, frame.south - 1);
    let wide = (frame.east - frame.west + 3) as usize;
    let tall = (frame.north - frame.south + 3) as usize;
    let slot = |x: i32, y: i32| (y - bottom) as usize * wide + (x - left) as usize;
    let mut floor = vec![false; wide * tall];
    for y in bottom..=frame.north + 1 {
        for x in left..=frame.east + 1 {
            let clear = (x, y) == (ex, ey) || grid.in_bounds(x, y, z) && grid.cell_at(x, y, z) & cell::LOS_SOFT == 0;
            floor[slot(x, y)] = clear && (open_line(grid, (ex, ey), (x, y), z) || open_line(grid, (x, y), (ex, ey), z));
        }
    }
    let mut seen = Vec::new();
    for y in frame.south..=frame.north {
        for x in frame.west..=frame.east {
            let wall = grid.cell_at(x, y, z) & cell::LOS_SOFT != 0;
            let beside = || (-1..=1).any(|dy| (-1..=1).any(|dx| floor[slot(x + dx, y + dy)]));
            if floor[slot(x, y)] || wall && beside() {
                seen.push((x, y));
            }
        }
    }
    seen
}

impl Chart {
    pub fn survey(&mut self, atlas: &mut Atlas, grid: &GridMirror, eye: (i32, i32, i32), frame: Frame, at: u32) -> Result<bool, String> {
        if !atlas.fits(grid) {
            return Err("state:map and nav grid differ in size".into());
        }
        if !grid.in_bounds(eye.0, eye.1, eye.2) {
            return Err("args:eye out of bounds".into());
        }
        atlas.plan_buildings(grid, eye.2);
        let mut seen = in_sight(grid, eye, frame);
        let mut sight = HashMap::new();
        let mut changed = false;
        let mut z = eye.2;
        for _ in 0..=MAX_DEPTH {
            if seen.is_empty() || !atlas.has_level(z) {
                break;
            }
            let area = atlas.width() as usize * atlas.height() as usize;
            let page = self.pages.entry(z).or_insert_with(|| Page::new(area));
            let mut edits = Vec::new();
            let mut spots = Vec::with_capacity(seen.len());
            seen.retain(|&(x, y)| {
                let Some(index) = atlas.index(x, y, z) else {
                    return false;
                };
                let (cell, name) = atlas.terrain(grid, x, y, z, index);
                changed |= page.draw(index, cell, name, at, &mut edits);
                spots.push(index as u32);
                atlas.sees_through(grid, x, y, z, index)
            });
            page.sheet.apply(&edits);
            sight.insert(z, spots);
            z = atlas.below(z);
        }
        changed |= self.sight != sight;
        self.sight = sight;
        Ok(changed)
    }

    pub fn reveal(&mut self, atlas: &mut Atlas, grid: &GridMirror, z: i32, at: u32) -> Result<(), String> {
        if !atlas.fits(grid) {
            return Err("state:map and nav grid differ in size".into());
        }
        if !atlas.has_level(z) {
            return Err(format!("args:no level {z}"));
        }
        atlas.plan_buildings(grid, z);
        let area = atlas.width() as usize * atlas.height() as usize;
        let page = self.pages.entry(z).or_insert_with(|| Page::new(area));
        let mut edits = Vec::new();
        for y in 1..=atlas.height() {
            for x in 1..=atlas.width() {
                let index = (y - 1) as usize * atlas.width() as usize + (x - 1) as usize;
                let (cell, name) = atlas.terrain(grid, x, y, z, index);
                page.draw(index, cell, name, at, &mut edits);
            }
        }
        page.sheet.apply(&edits);
        Ok(())
    }

    pub fn copy_from(&mut self, other: &Chart) -> usize {
        let mut copied = 0;
        for (&z, theirs) in &other.pages {
            let page = self.pages.entry(z).or_insert_with(|| Page::new(theirs.names.len()));
            let mut edits = Vec::new();
            for index in 0..theirs.names.len().min(page.names.len()) {
                if theirs.drawn_at[index] > page.drawn_at[index] {
                    let drawn = (theirs.sheet.cells()[index], theirs.names[index], theirs.drawn_at[index]);
                    copied += page.draw(index, drawn.0, drawn.1, drawn.2, &mut edits) as usize;
                }
            }
            page.sheet.apply(&edits);
        }
        copied
    }

    pub fn stamp(&self, z: i32) -> u32 {
        self.pages.get(&z).map_or(0, |page| page.sheet.stamp())
    }

    pub fn picture(&mut self, z: i32) -> &str {
        self.pages.get_mut(&z).map_or("", |page| page.sheet.picture())
    }

    pub fn changes(&self, z: i32, have: u32) -> String {
        self.pages.get(&z).map_or(String::new(), |page| page.sheet.changes(have))
    }

    pub fn sight(&self, z: i32) -> String {
        let (Some(spots), Some(page)) = (self.sight.get(&z), self.pages.get(&z)) else {
            return String::new();
        };
        let mut mask = vec![0; page.names.len()];
        for &index in spots {
            mask[index as usize] = 1;
        }
        pack(&mask)
    }

    pub fn cell(&self, z: i32, index: usize) -> u8 {
        self.pages.get(&z).and_then(|page| page.sheet.cells().get(index)).copied().unwrap_or(UNSEEN)
    }

    pub fn name(&self, z: i32, index: usize) -> Option<u16> {
        if self.cell(z, index) == UNSEEN {
            return None;
        }
        self.pages.get(&z).map(|page| page.names[index])
    }
}

#[derive(Default)]
struct Shelf {
    charts: HashMap<u32, Chart>,
    made: u32,
}

static SHELF: Mutex<Option<Shelf>> = Mutex::new(None);

fn shelf() -> MutexGuard<'static, Option<Shelf>> {
    SHELF.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

fn with_chart<T>(id: u32, body: impl FnOnce(&mut Chart) -> Result<T, String>) -> Result<T, String> {
    let mut guard = shelf();
    let chart = guard.as_mut().and_then(|shelf| shelf.charts.get_mut(&id));
    body(chart.ok_or_else(|| format!("args:no chart {id}"))?)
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

export!(chart_clear, |_args| {
    *shelf() = None;
    byond::num(1.0)
});

export!(chart_new, |_args| {
    let mut guard = shelf();
    let shelf = guard.get_or_insert_default();
    shelf.made += 1;
    let id = shelf.made;
    shelf.charts.insert(id, Chart::default());
    byond::num(id as f32)
});

export!(chart_drop, |args| {
    let id = args.num(0)? as u32;
    if let Some(shelf) = shelf().as_mut() {
        shelf.charts.remove(&id);
    }
    byond::num(1.0)
});

export!(chart_survey, |args| {
    let spot = |i: usize| args.num(i).map(|n| n as i32);
    let eye = (spot(1)?, spot(2)?, spot(3)?);
    let frame = Frame { west: spot(4)?, south: spot(5)?, east: spot(6)?, north: spot(7)? };
    let at = args.num(8)? as u32;
    let changed = with_chart(args.num(0)? as u32, |chart| with_atlas(|atlas| with_mirror(|grid| chart.survey(atlas, grid, eye, frame, at))))?;
    byond::num(changed as u32 as f32)
});

export!(chart_reveal, |args| {
    let (z, at) = (args.num(1)? as i32, args.num(2)? as u32);
    with_chart(args.num(0)? as u32, |chart| with_atlas(|atlas| with_mirror(|grid| chart.reveal(atlas, grid, z, at))))?;
    byond::num(1.0)
});

export!(chart_copy, |args| {
    let (to, from) = (args.num(0)? as u32, args.num(1)? as u32);
    let mut guard = shelf();
    let shelf = guard.as_mut().ok_or("state:no charts")?;
    let mut chart = shelf.charts.remove(&to).ok_or_else(|| format!("args:no chart {to}"))?;
    let copied = shelf.charts.get(&from).map(|other| chart.copy_from(other));
    shelf.charts.insert(to, chart);
    byond::num(copied.ok_or_else(|| format!("args:no chart {from}"))? as f32)
});

export!(chart_stamp, |args| {
    let z = args.num(1)? as i32;
    byond::num(with_chart(args.num(0)? as u32, |chart| Ok(chart.stamp(z)))? as f32)
});

export!(chart_picture, |args| {
    let z = args.num(1)? as i32;
    byond::string(&with_chart(args.num(0)? as u32, |chart| Ok(chart.picture(z).to_string()))?)
});

export!(chart_changes, |args| {
    let (z, have) = (args.num(1)? as i32, args.num(2)? as u32);
    byond::string(&with_chart(args.num(0)? as u32, |chart| Ok(chart.changes(z, have)))?)
});

export!(chart_sight, |args| {
    let z = args.num(1)? as i32;
    byond::string(&with_chart(args.num(0)? as u32, |chart| Ok(chart.sight(z)))?)
});

export!(chart_name, |args| {
    let (x, y, z) = (args.num(1)? as i32, args.num(2)? as i32, args.num(3)? as i32);
    let index = with_atlas(|atlas| atlas.index(x, y, z).ok_or_else(|| "args:spot out of bounds".to_string()))?;
    let name = with_chart(args.num(0)? as u32, |chart| Ok(chart.name(z, index)))?;
    byond::num(name.map_or(-1.0, |name| name as f32))
});
