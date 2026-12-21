use std::sync::{Mutex, MutexGuard};

use crate::ai::grid::{cell, GridMirror};
use crate::ai::service::with_mirror;
use crate::byond::{self, Args, Value};
use crate::liquid::engine::{key_x, key_y, key_z};
use crate::liquid::service::wet_cells;

pub mod tint {
    pub const NONE: u8 = 0;
    pub const LAST_FLOOR: u8 = 10;
    pub const WATER: u8 = 11;
    pub const DOOR: u8 = 21;
    pub const DOOR_OPEN: u8 = 22;
    pub const CLUTTER: u8 = 23;
    pub const SHALLOWS: u8 = 24;
    pub const DEEP: u8 = 25;
    pub const METAL: u8 = 30;
    pub const MASK: u8 = 0x1F;
}

pub const DEPTH_SHIFT: u8 = 5;
pub const MAX_DEPTH: u8 = 3;

const WADE: i32 = 10;
const SWIM: i32 = 50;
const DRY: u8 = 0;
const FULL: u8 = 0x80;

const SWEEPING: usize = 2048;
const REMEMBERED: usize = 8192;

const BASE64: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

fn surface(total: i32, liquid: u8) -> u8 {
    let liquid = liquid & tint::MASK;
    match total {
        ..=WADE => DRY,
        ..=SWIM if liquid == tint::WATER => tint::SHALLOWS,
        ..=SWIM => liquid,
        _ if liquid == tint::WATER => tint::DEEP | FULL,
        _ => liquid | FULL,
    }
}

fn shade(tint: u8, code: u8) -> u8 {
    if tint == tint::DOOR && cell::barrier(code) == 0 {
        return tint::DOOR_OPEN;
    }
    let cluttered = matches!(code & cell::CLASS_MASK, cell::CLASS_CLIMB | cell::CLASS_DENSE_OBJECT | cell::CLASS_BREAKABLE);
    let floor = tint <= tint::LAST_FLOOR || tint == tint::METAL;
    if floor && cluttered && code & (cell::TURF_DENSE | cell::OPENSPACE) == 0 {
        return tint::CLUTTER;
    }
    tint
}

fn base64(bytes: &[u8]) -> String {
    let mut text = String::with_capacity(bytes.len().div_ceil(3) * 4);
    for chunk in bytes.chunks(3) {
        let bits = (chunk[0] as u32) << 16 | (*chunk.get(1).unwrap_or(&0) as u32) << 8 | *chunk.get(2).unwrap_or(&0) as u32;
        for slot in 0..4 {
            if slot <= chunk.len() {
                text.push(BASE64[(bits >> (18 - 6 * slot) & 63) as usize] as char);
            } else {
                text.push('=');
            }
        }
    }
    text
}

pub fn pack(cells: &[u8]) -> String {
    let mut runs = Vec::with_capacity(cells.len() / 2);
    let mut cursor = 0;
    while cursor < cells.len() {
        let value = cells[cursor];
        let length = cells[cursor..].iter().take(255).take_while(|&&next| next == value).count();
        runs.push(length as u8);
        runs.push(value);
        cursor += length;
    }
    base64(&runs)
}

#[derive(Clone, Copy)]
struct Change {
    stamp: u32,
    index: u32,
    value: u8,
}

#[derive(Default)]
struct Level {
    tints: Vec<u8>,
    wet: Vec<u8>,
    cells: Vec<u8>,
    picture: String,
    changes: Vec<Change>,
    known_since: u32,
    stale: bool,
    stamp: u32,
}

#[derive(Default)]
pub struct Atlas {
    width: i32,
    height: i32,
    levels: Vec<Level>,
    above: Vec<i32>,
    below: Vec<i32>,
}

impl Atlas {
    pub fn new(width: i32, height: i32, levels: i32, links: &[f32]) -> Option<Atlas> {
        if width < 1 || height < 1 || levels < 1 {
            return None;
        }
        let area = width as usize * height as usize;
        let mut atlas = Atlas {
            width,
            height,
            levels: (0..levels)
                .map(|_| Level {
                    tints: vec![tint::NONE; area],
                    wet: vec![DRY; area],
                    stale: true,
                    ..Level::default()
                })
                .collect(),
            above: vec![0; levels as usize + 1],
            below: vec![0; levels as usize + 1],
        };
        for link in links.as_chunks::<3>().0 {
            let (z, above, below) = (link[0] as i32, link[1] as i32, link[2] as i32);
            if atlas.has_level(z) {
                atlas.above[z as usize] = if atlas.has_level(above) { above } else { 0 };
                atlas.below[z as usize] = if atlas.has_level(below) { below } else { 0 };
            }
        }
        Some(atlas)
    }

    fn has_level(&self, z: i32) -> bool {
        z >= 1 && z as usize <= self.levels.len()
    }

    fn index(&self, x: i32, y: i32, z: i32) -> Option<usize> {
        let inside = x >= 1 && x <= self.width && y >= 1 && y <= self.height && self.has_level(z);
        inside.then(|| (y - 1) as usize * self.width as usize + (x - 1) as usize)
    }

    pub fn touch(&mut self, z: i32) {
        let mut level = z;
        for _ in 0..=MAX_DEPTH {
            if !self.has_level(level) {
                return;
            }
            self.levels[(level - 1) as usize].stale = true;
            level = self.above[level as usize];
        }
    }

    pub fn set_tint(&mut self, x: i32, y: i32, z: i32, tint: u8) -> bool {
        let Some(index) = self.index(x, y, z) else {
            return false;
        };
        self.levels[(z - 1) as usize].tints[index] = tint & tint::MASK;
        self.touch(z);
        true
    }

    pub fn soak(&mut self, x: i32, y: i32, z: i32, total: i32, liquid: u8) {
        let Some(index) = self.index(x, y, z) else {
            return;
        };
        let wet = surface(total, liquid);
        if std::mem::replace(&mut self.levels[(z - 1) as usize].wet[index], wet) != wet {
            self.touch(z);
        }
    }

    fn row_tints(&self, z: i32, y0: i32, y1: i32, text: &str) -> Result<Vec<u8>, String> {
        if !self.has_level(z) || y0 < 1 || y1 > self.height || y0 > y1 {
            return Err("row range out of bounds".into());
        }
        let text = text.as_bytes();
        if text.len() != (y1 - y0 + 1) as usize * self.width as usize * 2 {
            return Err(format!("tint payload length mismatch ({})", text.len()));
        }
        text.as_chunks::<2>()
            .0
            .iter()
            .map(|pair| {
                let (high, low) = (cell::decode_nibble(pair[0]), cell::decode_nibble(pair[1]));
                if high < 0 || low < 0 {
                    return Err("bad tint encoding".to_string());
                }
                Ok(((high << 4) | low) as u8 & tint::MASK)
            })
            .collect()
    }

    pub fn load_rows(&mut self, z: i32, y0: i32, y1: i32, text: &str) -> Result<(), String> {
        let tints = self.row_tints(z, y0, y1, text)?;
        let start = (y0 - 1) as usize * self.width as usize;
        self.levels[(z - 1) as usize].tints[start..start + tints.len()].copy_from_slice(&tints);
        self.touch(z);
        Ok(())
    }

    pub fn audit_rows(&self, z: i32, y0: i32, y1: i32, text: &str) -> Result<i32, String> {
        let tints = self.row_tints(z, y0, y1, text)?;
        let start = (y0 - 1) as usize * self.width as usize;
        let kept = &self.levels[(z - 1) as usize].tints[start..start + tints.len()];
        Ok(kept.iter().zip(&tints).filter(|(kept, sent)| kept != sent).count() as i32)
    }

    fn look(&self, grid: &GridMirror, x: i32, y: i32, z: i32, index: usize) -> u8 {
        let mut level = z;
        for depth in 0..=MAX_DEPTH {
            let plane = &self.levels[(level - 1) as usize];
            let wet = plane.wet[index];
            if wet & FULL != 0 {
                return wet & tint::MASK;
            }
            if wet != DRY {
                return wet | depth << DEPTH_SHIFT;
            }
            let code = grid.cell_at(x, y, level);
            let tint = plane.tints[index];
            if code & cell::OPENSPACE == 0 || tint != tint::NONE {
                return shade(tint, code) | depth << DEPTH_SHIFT;
            }
            level = self.below[level as usize];
            if level == 0 {
                break;
            }
        }
        tint::NONE
    }

    fn refresh(&mut self, z: i32, grid: &GridMirror) -> Result<(), String> {
        if !self.has_level(z) {
            return Err(format!("args:no level {z}"));
        }
        if grid.width() != self.width || grid.height() != self.height || grid.levels() as usize != self.levels.len() {
            return Err("state:map and nav grid differ in size".into());
        }
        if !self.levels[(z - 1) as usize].stale {
            return Ok(());
        }
        let mut cells = Vec::with_capacity(self.width as usize * self.height as usize);
        for y in 1..=self.height {
            for x in 1..=self.width {
                cells.push(self.look(grid, x, y, z, cells.len()));
            }
        }
        let level = &mut self.levels[(z - 1) as usize];
        level.stale = false;
        if level.cells == cells {
            return Ok(());
        }
        level.stamp += 1;
        let stamp = level.stamp;
        let moved = level.cells.iter().zip(&cells).filter(|(old, new)| old != new).count();
        if level.cells.len() != cells.len() || moved > SWEEPING {
            level.changes.clear();
            level.known_since = stamp;
        } else {
            let fresh = level.cells.iter().zip(&cells).enumerate().filter(|(_, (old, new))| old != new);
            level.changes.extend(fresh.map(|(index, (_, &value))| Change { stamp, index: index as u32, value }));
            if level.changes.len() > REMEMBERED {
                let dropped = level.changes[level.changes.len() - REMEMBERED - 1].stamp;
                level.changes.retain(|change| change.stamp > dropped);
                level.known_since = dropped;
            }
        }
        level.cells = cells;
        level.picture.clear();
        Ok(())
    }

    pub fn changes(&mut self, z: i32, have: u32, grid: &GridMirror) -> Result<String, String> {
        self.refresh(z, grid)?;
        let level = &self.levels[(z - 1) as usize];
        if have < level.known_since || have >= level.stamp {
            return Ok(String::new());
        }
        let bytes: Vec<u8> = level
            .changes
            .iter()
            .filter(|change| change.stamp > have)
            .flat_map(|change| [change.index as u8, (change.index >> 8) as u8, (change.index >> 16) as u8, change.value])
            .collect();
        Ok(base64(&bytes))
    }

    pub fn stamp(&mut self, z: i32, grid: &GridMirror) -> Result<u32, String> {
        self.refresh(z, grid)?;
        Ok(self.levels[(z - 1) as usize].stamp)
    }

    pub fn picture(&mut self, z: i32, grid: &GridMirror) -> Result<&str, String> {
        self.refresh(z, grid)?;
        let level = &mut self.levels[(z - 1) as usize];
        if level.picture.is_empty() {
            level.picture = pack(&level.cells);
        }
        Ok(&level.picture)
    }

    pub fn cell(&mut self, x: i32, y: i32, z: i32, grid: &GridMirror) -> Result<u8, String> {
        let index = self.index(x, y, z).ok_or("args:cell out of bounds")?;
        self.refresh(z, grid)?;
        Ok(self.levels[(z - 1) as usize].cells[index])
    }
}

static ATLAS: Mutex<Option<Atlas>> = Mutex::new(None);

fn atlas() -> MutexGuard<'static, Option<Atlas>> {
    ATLAS.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

fn with_atlas<T>(body: impl FnOnce(&mut Atlas) -> Result<T, String>) -> Result<T, String> {
    let mut guard = atlas();
    body(guard.as_mut().ok_or_else(|| "state:map not initialised".to_string())?)
}

pub fn reset(width: i32, height: i32, levels: i32, links: &[f32]) {
    let mut guard = atlas();
    let mut fresh = Atlas::new(width, height, levels, links);
    if let Some(atlas) = fresh.as_mut() {
        for (cell, total, liquid) in wet_cells() {
            atlas.soak(key_x(cell), key_y(cell), key_z(cell), total, liquid);
        }
    }
    *guard = fresh;
}

pub fn soak(cells: &[(u32, i32, u8)]) {
    if let Some(atlas) = atlas().as_mut() {
        for &(cell, total, liquid) in cells {
            atlas.soak(key_x(cell), key_y(cell), key_z(cell), total, liquid);
        }
    }
}

pub fn update(flat: &[f32]) {
    if let Some(atlas) = atlas().as_mut() {
        for c in flat.as_chunks::<5>().0 {
            atlas.set_tint(c[0] as i32, c[1] as i32, c[2] as i32, c[4] as u8);
        }
    }
}

pub fn load_rows(z: i32, y0: i32, y1: i32, text: &str) -> Result<(), String> {
    with_atlas(|atlas| atlas.load_rows(z, y0, y1, text).map_err(|e| format!("args:{e}")))
}

pub fn audit_rows(z: i32, y0: i32, y1: i32, text: &str) -> Result<i32, String> {
    with_atlas(|atlas| atlas.audit_rows(z, y0, y1, text).map_err(|e| format!("args:{e}")))
}

pub fn stamp(z: i32) -> Result<u32, String> {
    with_atlas(|atlas| with_mirror(|grid| atlas.stamp(z, grid)))
}

pub fn picture(z: i32) -> Result<String, String> {
    with_atlas(|atlas| with_mirror(|grid| atlas.picture(z, grid).map(str::to_string)))
}

pub fn changes(z: i32, have: u32) -> Result<String, String> {
    with_atlas(|atlas| with_mirror(|grid| atlas.changes(z, have, grid)))
}

pub fn cell_at(x: i32, y: i32, z: i32) -> Result<u8, String> {
    with_atlas(|atlas| with_mirror(|grid| atlas.cell(x, y, z, grid)))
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

export!(map_stamp, |args| { byond::num(stamp(args.num(0)? as i32)? as f32) });

export!(map_picture, |args| { byond::string(&picture(args.num(0)? as i32)?) });

export!(map_changes, |args| { byond::string(&changes(args.num(0)? as i32, args.num(1)? as u32)?) });

export!(map_cell, |args| {
    byond::num(cell_at(args.num(0)? as i32, args.num(1)? as i32, args.num(2)? as i32)? as f32)
});
