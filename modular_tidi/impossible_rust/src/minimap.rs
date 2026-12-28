use std::sync::{Mutex, MutexGuard};

use crate::ai::grid::{cell, GridMirror};
use crate::ai::service::with_mirror;
use crate::byond::{self, Args, Value};
use crate::liquid::engine::{key_x, key_y, key_z};
use crate::liquid::service::wet_cells;

pub mod tint {
    pub const NONE: u8 = 0;
    pub const CAVE: u8 = 6;
    pub const STONE: u8 = 7;
    pub const WOOD: u8 = 8;
    pub const CARPET: u8 = 9;
    pub const ROOF: u8 = 10;
    pub const LAST_FLOOR: u8 = 10;
    pub const WATER: u8 = 11;
    pub const ROCK: u8 = 13;
    pub const STONE_WALL: u8 = 14;
    pub const WOOD_WALL: u8 = 15;
    pub const FENCE: u8 = 18;
    pub const STAIRS: u8 = 19;
    pub const WINDOW: u8 = 20;
    pub const DOOR: u8 = 21;
    pub const DOOR_OPEN: u8 = 22;
    pub const CLUTTER: u8 = 23;
    pub const SHALLOWS: u8 = 24;
    pub const DEEP: u8 = 25;
    pub const METAL: u8 = 30;
    pub const METAL_WALL: u8 = 31;
    pub const MASK: u8 = 0x1F;
}

pub const DEPTH_SHIFT: u8 = 5;
pub const MAX_DEPTH: u8 = 3;
pub const NAME_SHIFT: u16 = 5;
pub const LIQUID_NAME: u16 = 0x8000;
pub const BUILDING_NAME: u16 = 0x4000;
pub const BUILDING: u8 = 0xE1;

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

fn opening(tint: u8) -> bool {
    matches!(tint, tint::WINDOW | tint::DOOR)
}

fn upright(tint: u8) -> bool {
    opening(tint) || matches!(tint, tint::STONE_WALL | tint::WOOD_WALL | tint::METAL_WALL)
}

fn constructed(tint: u8) -> bool {
    upright(tint) || matches!(tint, tint::STONE | tint::WOOD | tint::CARPET | tint::METAL)
}

fn covers(tint: u8) -> bool {
    constructed(tint) || matches!(tint, tint::ROOF | tint::FENCE | tint::STAIRS)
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
pub struct Sheet {
    cells: Vec<u8>,
    picture: String,
    changes: Vec<Change>,
    known_since: u32,
    stamp: u32,
}

impl Sheet {
    pub fn filled(area: usize, value: u8) -> Sheet {
        Sheet { cells: vec![value; area], stamp: 1, known_since: 1, ..Sheet::default() }
    }

    pub fn cells(&self) -> &[u8] {
        &self.cells
    }

    pub fn stamp(&self) -> u32 {
        self.stamp
    }

    pub fn replace(&mut self, cells: Vec<u8>) {
        if self.cells.len() != cells.len() {
            self.cells = cells;
            self.restart();
            return;
        }
        let fresh = self.cells.iter().zip(&cells).enumerate().filter(|(_, (old, new))| old != new);
        let edits: Vec<(u32, u8)> = fresh.map(|(index, (_, &value))| (index as u32, value)).collect();
        self.apply(&edits);
    }

    pub fn apply(&mut self, edits: &[(u32, u8)]) {
        if edits.is_empty() {
            return;
        }
        for &(index, value) in edits {
            self.cells[index as usize] = value;
        }
        if edits.len() > SWEEPING {
            self.restart();
            return;
        }
        self.stamp += 1;
        self.picture.clear();
        let stamp = self.stamp;
        self.changes.extend(edits.iter().map(|&(index, value)| Change { stamp, index, value }));
        if self.changes.len() > REMEMBERED {
            let dropped = self.changes[self.changes.len() - REMEMBERED - 1].stamp;
            self.changes.retain(|change| change.stamp > dropped);
            self.known_since = dropped;
        }
    }

    fn restart(&mut self) {
        self.stamp += 1;
        self.known_since = self.stamp;
        self.changes.clear();
        self.picture.clear();
    }

    pub fn changes(&self, have: u32) -> String {
        if have < self.known_since || have >= self.stamp {
            return String::new();
        }
        let bytes: Vec<u8> = self
            .changes
            .iter()
            .filter(|change| change.stamp > have)
            .flat_map(|change| [change.index as u8, (change.index >> 8) as u8, (change.index >> 16) as u8, change.value])
            .collect();
        base64(&bytes)
    }

    pub fn picture(&mut self) -> &str {
        if self.picture.is_empty() {
            self.picture = pack(&self.cells);
        }
        &self.picture
    }
}

#[derive(Default)]
struct Level {
    tints: Vec<u8>,
    names: Vec<u16>,
    wet: Vec<u8>,
    sheet: Sheet,
    stale: bool,
    plan: Vec<Plan>,
    replan: bool,
}

#[derive(Clone, Copy, Default, PartialEq, Eq)]
enum Plan {
    #[default]
    Outside,
    Building,
    Opening,
}

struct Surface {
    tint: u8,
    depth: u8,
    code: Option<u8>,
    name: u16,
}

impl Surface {
    fn liquid(tint: u8, depth: u8) -> Surface {
        let kind = if matches!(tint, tint::SHALLOWS | tint::DEEP) { tint::WATER } else { tint };
        Surface { tint, depth, code: None, name: LIQUID_NAME | kind as u16 }
    }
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
                    names: vec![0; area],
                    wet: vec![DRY; area],
                    stale: true,
                    replan: true,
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

    pub fn width(&self) -> i32 {
        self.width
    }

    pub fn height(&self) -> i32 {
        self.height
    }

    pub fn below(&self, z: i32) -> i32 {
        self.below[z as usize]
    }

    pub fn has_level(&self, z: i32) -> bool {
        z >= 1 && z as usize <= self.levels.len()
    }

    pub fn index(&self, x: i32, y: i32, z: i32) -> Option<usize> {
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

    pub fn set_mark(&mut self, x: i32, y: i32, z: i32, mark: u16) -> bool {
        let Some(index) = self.index(x, y, z) else {
            return false;
        };
        self.levels[(z - 1) as usize].names[index] = mark >> NAME_SHIFT;
        self.set_tint(x, y, z, mark as u8)
    }

    pub fn set_tint(&mut self, x: i32, y: i32, z: i32, tint: u8) -> bool {
        let Some(index) = self.index(x, y, z) else {
            return false;
        };
        let tint = tint & tint::MASK;
        if std::mem::replace(&mut self.levels[(z - 1) as usize].tints[index], tint) != tint {
            self.outdate_plans(z);
        }
        self.touch(z);
        true
    }

    fn outdate_plans(&mut self, z: i32) {
        let mut level = z;
        while level != 0 {
            self.levels[(level - 1) as usize].replan = true;
            level = self.below[level as usize];
        }
    }

    fn roofed(&self, grid: &GridMirror, x: i32, y: i32, z: i32, index: usize) -> bool {
        let mut level = self.above[z as usize];
        while level != 0 {
            let tint = self.levels[(level - 1) as usize].tints[index];
            if tint != tint::NONE || grid.cell_at(x, y, level) & cell::OPENSPACE == 0 {
                return covers(tint);
            }
            level = self.above[level as usize];
        }
        false
    }

    pub fn plan_buildings(&mut self, grid: &GridMirror, z: i32) {
        let mut level = z;
        for _ in 0..=MAX_DEPTH {
            if level == 0 {
                return;
            }
            if self.levels[(level - 1) as usize].replan {
                let plan = self.building_plan(grid, level);
                let plane = &mut self.levels[(level - 1) as usize];
                plane.plan = plan;
                plane.replan = false;
            }
            level = self.below[level as usize];
        }
    }

    fn building_plan(&self, grid: &GridMirror, z: i32) -> Vec<Plan> {
        let tints = &self.levels[(z - 1) as usize].tints;
        let wide = self.width as usize;
        let beside = |index: usize, diagonal: bool| {
            let (x, y) = ((index % wide) as i32, (index / wide) as i32);
            (-1..=1).flat_map(move |dy: i32| (-1..=1).map(move |dx: i32| (dx, dy))).filter_map(move |(dx, dy)| {
                let steps = dx.abs() + dy.abs();
                let (nx, ny) = (x + dx, y + dy);
                let inside = nx >= 0 && nx < self.width && ny >= 0 && ny < self.height;
                (inside && (steps == 1 || diagonal && steps == 2)).then(|| ny as usize * wide + nx as usize)
            })
        };
        let mut indoors: Vec<bool> = (0..tints.len())
            .map(|index| {
                let (x, y) = ((index % wide) as i32 + 1, (index / wide) as i32 + 1);
                !matches!(tints[index], tint::ROCK | tint::CAVE) && self.roofed(grid, x, y, z, index)
            })
            .collect();
        let open = |index: usize| tints[index] != tint::ROCK && !upright(tints[index]);
        let mut queue: Vec<usize> = (0..tints.len()).filter(|&index| !indoors[index] && open(index)).collect();
        while let Some(index) = queue.pop() {
            for next in beside(index, false) {
                if indoors[next] && !constructed(tints[next]) {
                    indoors[next] = false;
                    queue.push(next);
                }
            }
        }
        let shell: Vec<usize> = (0..tints.len())
            .filter(|&index| !indoors[index] && upright(tints[index]))
            .filter(|&index| beside(index, true).any(|near| indoors[near] && !upright(tints[near])))
            .collect();
        for index in shell {
            indoors[index] = true;
        }
        (0..tints.len())
            .map(|index| match indoors[index] {
                false => Plan::Outside,
                true if opening(tints[index]) && beside(index, false).any(|near| !indoors[near]) => Plan::Opening,
                true => Plan::Building,
            })
            .collect()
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

    fn row_marks(&self, z: i32, y0: i32, y1: i32, text: &str) -> Result<Vec<u16>, String> {
        if !self.has_level(z) || y0 < 1 || y1 > self.height || y0 > y1 {
            return Err("row range out of bounds".into());
        }
        let text = text.as_bytes();
        if text.len() != (y1 - y0 + 1) as usize * self.width as usize * 4 {
            return Err(format!("mark payload length mismatch ({})", text.len()));
        }
        text.as_chunks::<4>()
            .0
            .iter()
            .map(|digits| {
                digits.iter().try_fold(0u16, |mark, &digit| match cell::decode_nibble(digit) {
                    -1 => Err("bad mark encoding".to_string()),
                    nibble => Ok(mark << 4 | nibble as u16),
                })
            })
            .collect()
    }

    pub fn load_rows(&mut self, z: i32, y0: i32, y1: i32, text: &str) -> Result<(), String> {
        let marks = self.row_marks(z, y0, y1, text)?;
        let start = (y0 - 1) as usize * self.width as usize;
        let level = &mut self.levels[(z - 1) as usize];
        for (index, mark) in (start..).zip(marks) {
            level.tints[index] = mark as u8 & tint::MASK;
            level.names[index] = mark >> NAME_SHIFT;
        }
        self.outdate_plans(z);
        self.touch(z);
        Ok(())
    }

    pub fn audit_rows(&self, z: i32, y0: i32, y1: i32, text: &str) -> Result<i32, String> {
        let marks = self.row_marks(z, y0, y1, text)?;
        let start = (y0 - 1) as usize * self.width as usize;
        let level = &self.levels[(z - 1) as usize];
        let kept = (start..).map(|index| level.names[index] << NAME_SHIFT | level.tints[index] as u16);
        Ok(kept.zip(&marks).filter(|(kept, sent)| kept != *sent).count() as i32)
    }

    fn surface(&self, grid: &GridMirror, x: i32, y: i32, z: i32, index: usize) -> Surface {
        let mut level = z;
        for depth in 0..=MAX_DEPTH {
            let plane = &self.levels[(level - 1) as usize];
            let wet = plane.wet[index];
            if wet & FULL != 0 {
                return Surface::liquid(wet & tint::MASK, 0);
            }
            if wet != DRY {
                return Surface::liquid(wet, depth);
            }
            let code = grid.cell_at(x, y, level);
            let tint = plane.tints[index];
            if code & cell::OPENSPACE == 0 || tint != tint::NONE {
                return Surface { tint, depth, code: Some(code), name: plane.names[index] };
            }
            level = self.below[level as usize];
            if level == 0 {
                break;
            }
        }
        Surface { tint: tint::NONE, depth: 0, code: None, name: self.levels[(z - 1) as usize].names[index] }
    }

    fn look(&self, grid: &GridMirror, x: i32, y: i32, z: i32, index: usize) -> u8 {
        let surface = self.surface(grid, x, y, z, index);
        surface.code.map_or(surface.tint, |code| shade(surface.tint, code)) | surface.depth << DEPTH_SHIFT
    }

    pub fn terrain(&self, grid: &GridMirror, x: i32, y: i32, z: i32, index: usize) -> (u8, u16) {
        let mut level = z;
        for _ in 0..=MAX_DEPTH {
            let plane = &self.levels[(level - 1) as usize];
            match plane.plan.get(index) {
                Some(Plan::Building) => return (BUILDING, BUILDING_NAME),
                Some(Plan::Opening) => return (plane.tints[index], plane.names[index]),
                _ => {}
            }
            if !self.sees_through(grid, x, y, level, index) || self.below(level) == 0 {
                break;
            }
            level = self.below(level);
        }
        let surface = self.surface(grid, x, y, z, index);
        (surface.tint | surface.depth << DEPTH_SHIFT, surface.name)
    }

    pub fn sees_through(&self, grid: &GridMirror, x: i32, y: i32, z: i32, index: usize) -> bool {
        let plane = &self.levels[(z - 1) as usize];
        plane.wet[index] == DRY && plane.tints[index] == tint::NONE && grid.cell_at(x, y, z) & cell::OPENSPACE != 0
    }

    pub fn fits(&self, grid: &GridMirror) -> bool {
        grid.width() == self.width && grid.height() == self.height && grid.levels() as usize == self.levels.len()
    }

    fn refresh(&mut self, z: i32, grid: &GridMirror) -> Result<(), String> {
        if !self.has_level(z) {
            return Err(format!("args:no level {z}"));
        }
        if !self.fits(grid) {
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
        level.sheet.replace(cells);
        Ok(())
    }

    pub fn changes(&mut self, z: i32, have: u32, grid: &GridMirror) -> Result<String, String> {
        self.refresh(z, grid)?;
        Ok(self.levels[(z - 1) as usize].sheet.changes(have))
    }

    pub fn stamp(&mut self, z: i32, grid: &GridMirror) -> Result<u32, String> {
        self.refresh(z, grid)?;
        Ok(self.levels[(z - 1) as usize].sheet.stamp())
    }

    pub fn picture(&mut self, z: i32, grid: &GridMirror) -> Result<&str, String> {
        self.refresh(z, grid)?;
        Ok(self.levels[(z - 1) as usize].sheet.picture())
    }

    pub fn cell(&mut self, x: i32, y: i32, z: i32, grid: &GridMirror) -> Result<u8, String> {
        let index = self.index(x, y, z).ok_or("args:cell out of bounds")?;
        self.refresh(z, grid)?;
        Ok(self.levels[(z - 1) as usize].sheet.cells()[index])
    }
}

static ATLAS: Mutex<Option<Atlas>> = Mutex::new(None);

fn atlas() -> MutexGuard<'static, Option<Atlas>> {
    ATLAS.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

pub fn with_atlas<T>(body: impl FnOnce(&mut Atlas) -> Result<T, String>) -> Result<T, String> {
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
            atlas.set_mark(c[0] as i32, c[1] as i32, c[2] as i32, c[4] as u16);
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
