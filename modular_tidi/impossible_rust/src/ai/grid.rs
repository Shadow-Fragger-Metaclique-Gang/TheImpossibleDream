use std::collections::HashMap;

use super::nav::key;

pub mod cell {
    pub const CLASS_MASK: u8 = 0x07;
    pub const CLASS_NONE: u8 = 0;
    pub const CLASS_DOOR: u8 = 1;
    pub const CLASS_DOOR_LOCKED: u8 = 2;
    pub const CLASS_CLIMB: u8 = 3;
    pub const CLASS_WINDOW: u8 = 4;
    pub const CLASS_SWIM: u8 = 4;
    pub const CLASS_DENSE_OBJECT: u8 = 5;
    pub const CLASS_UNSAFE: u8 = 6;
    pub const CLASS_BREAKABLE: u8 = 7;
    pub const TURF_DENSE: u8 = 1 << 3;
    pub const LOS_HARD: u8 = 1 << 4;
    pub const LOS_SOFT: u8 = 1 << 5;
    pub const Z_MOVER: u8 = 1 << 6;
    pub const SCALABLE: u8 = 1 << 6;
    pub const OPENSPACE: u8 = 1 << 7;

    pub const SOLID: u8 = 4;

    pub fn barrier(code: u8) -> u8 {
        if code & (TURF_DENSE | OPENSPACE) != 0 {
            return SOLID;
        }
        match code & CLASS_MASK {
            CLASS_NONE => 0,
            CLASS_CLIMB => 1,
            CLASS_DOOR => 2,
            CLASS_DOOR_LOCKED => 3,
            _ => SOLID,
        }
    }

    pub fn swim(code: u8) -> bool {
        code & OPENSPACE != 0 && code & CLASS_MASK == CLASS_SWIM
    }

    pub fn gap(code: u8) -> bool {
        let class = code & CLASS_MASK;
        if code & TURF_DENSE != 0 {
            return false;
        }
        if code & OPENSPACE != 0 {
            return class == CLASS_NONE || class == CLASS_SWIM;
        }
        class == CLASS_UNSAFE
    }

    pub fn footing(code: u8) -> bool {
        code & (TURF_DENSE | OPENSPACE) == 0 && code & CLASS_MASK == CLASS_NONE
    }

    pub fn breakable(code: u8) -> bool {
        code & OPENSPACE == 0 && code & CLASS_MASK == CLASS_BREAKABLE
    }

    pub fn rock(code: u8) -> bool {
        code & TURF_DENSE != 0 && code & CLASS_MASK == CLASS_DENSE_OBJECT
    }

    pub fn dry_gap(code: u8) -> bool {
        code & TURF_DENSE == 0 && code & OPENSPACE != 0 && code & CLASS_MASK == CLASS_NONE
    }

    pub fn z_mover(code: u8) -> bool {
        code & (TURF_DENSE | Z_MOVER) == Z_MOVER
    }

    pub fn scalable(code: u8) -> bool {
        code & (TURF_DENSE | SCALABLE) == TURF_DENSE | SCALABLE
    }

    pub fn can_open(code: u8) -> bool {
        code & OPENSPACE == 0 && code & CLASS_MASK != CLASS_UNSAFE
    }

    pub fn decode_nibble(c: u8) -> i32 {
        let v = c as i32 - '0' as i32;
        if (0..=15).contains(&v) {
            v
        } else {
            -1
        }
    }

    pub fn encode_nibble(v: i32) -> char {
        (b'0' + (v & 0xF) as u8) as char
    }
}

pub mod edge {
    pub const NORTH: u8 = 1;
    pub const SOUTH: u8 = 2;
    pub const EAST: u8 = 4;
    pub const WEST: u8 = 8;
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Annotation {
    DoorIntegrity = 0,
}

const ANNOTATION_KINDS: usize = 1;

#[derive(Default, Clone)]
struct Plane {
    cells: Vec<u8>,
    edges: Vec<u8>,
    annotations: [HashMap<u32, u16>; ANNOTATION_KINDS],
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub struct Opening {
    pub was: u8,
    pub serial: u32,
}

#[derive(Default, Clone)]
pub struct GridMirror {
    width: i32,
    height: i32,
    levels: i32,
    planes: Vec<Plane>,
    z_above: Vec<i32>,
    z_below: Vec<i32>,
    stair_links: HashMap<u32, [u32; 2]>,
    openings: HashMap<u32, Opening>,
    openings_made: u32,
}

impl GridMirror {
    pub fn init(&mut self, width: i32, height: i32, levels: i32) -> bool {
        if width < 1 || height < 1 || levels < 1 || width > 4095 || height > 4095 || levels > 127 {
            return false;
        }
        self.width = width;
        self.height = height;
        self.levels = levels;
        let area = width as usize * height as usize;
        self.planes = (0..levels)
            .map(|_| Plane {
                cells: vec![0; area],
                edges: vec![0; area],
                annotations: Default::default(),
            })
            .collect();
        self.z_above = vec![0; levels as usize + 1];
        self.z_below = vec![0; levels as usize + 1];
        self.stair_links.clear();
        self.openings.clear();
        true
    }

    pub fn ready(&self) -> bool {
        self.width > 0
    }

    pub fn width(&self) -> i32 {
        self.width
    }

    pub fn height(&self) -> i32 {
        self.height
    }

    pub fn levels(&self) -> i32 {
        self.levels
    }

    pub fn set_z_link(&mut self, z: i32, above: i32, below: i32) -> bool {
        if z < 1 || z > self.levels {
            return false;
        }
        if above < 0 || above > self.levels || below < 0 || below > self.levels {
            return false;
        }
        self.z_above[z as usize] = above;
        self.z_below[z as usize] = below;
        true
    }

    pub fn z_above(&self, z: i32) -> i32 {
        if z >= 1 && z <= self.levels {
            self.z_above[z as usize]
        } else {
            0
        }
    }

    pub fn z_below(&self, z: i32) -> i32 {
        if z >= 1 && z <= self.levels {
            self.z_below[z as usize]
        } else {
            0
        }
    }

    /// Replaces a stair cell's links and updates the linked cells to match
    pub fn set_stair_links(&mut self, x: i32, y: i32, z: i32, targets: &[(i32, i32, i32)]) -> bool {
        if !self.in_bounds(x, y, z) || targets.len() > 2 || targets.iter().any(|&(tx, ty, tz)| !self.in_bounds(tx, ty, tz)) {
            return false;
        }
        let here = key(x, y, z);
        if let Some(old) = self.stair_links.remove(&here) {
            for partner in old.into_iter().filter(|&partner| partner != 0) {
                self.unlink(partner, here);
            }
        }
        for &(tx, ty, tz) in targets {
            let partner = key(tx, ty, tz);
            self.link(here, partner);
            self.link(partner, here);
        }
        true
    }

    fn link(&mut self, from: u32, to: u32) {
        let slots = self.stair_links.entry(from).or_insert([0; 2]);
        if slots.contains(&to) {
            return;
        }
        if let Some(free) = slots.iter_mut().find(|slot| **slot == 0) {
            *free = to;
        }
    }

    fn unlink(&mut self, from: u32, to: u32) {
        let Some(slots) = self.stair_links.get_mut(&from) else {
            return;
        };
        for slot in slots.iter_mut().filter(|slot| **slot == to) {
            *slot = 0;
        }
        if *slots == [0; 2] {
            self.stair_links.remove(&from);
        }
    }

    pub fn stair_links_at(&self, x: i32, y: i32, z: i32) -> [u32; 2] {
        if self.stair_links.is_empty() {
            return [0; 2];
        }
        self.stair_links.get(&key(x, y, z)).copied().unwrap_or([0; 2])
    }

    pub fn in_bounds(&self, x: i32, y: i32, z: i32) -> bool {
        x >= 1 && x <= self.width && y >= 1 && y <= self.height && z >= 1 && z <= self.levels
    }

    pub fn openings(&self) -> &HashMap<u32, Opening> {
        &self.openings
    }

    fn write_cell(&mut self, x: i32, y: i32, z: i32, code: u8) {
        let index = self.index(x, y);
        let old = std::mem::replace(&mut self.planes[(z - 1) as usize].cells[index], code);
        if old == code {
            return;
        }
        let here = key(x, y, z);
        if let Some(opening) = self.openings.get(&here) {
            if cell::barrier(code) >= cell::barrier(opening.was) {
                self.openings.remove(&here);
            }
        } else if cell::can_open(old) && cell::barrier(code) < cell::barrier(old) {
            self.openings_made += 1;
            let serial = self.openings_made;
            self.openings.insert(here, Opening { was: old, serial });
        }
    }

    fn index(&self, x: i32, y: i32) -> usize {
        (y - 1) as usize * self.width as usize + (x - 1) as usize
    }

    fn key(x: i32, y: i32) -> u32 {
        ((y as u32) << 16) | x as u32
    }

    fn row_range_valid(&self, z: i32, y0: i32, y1: i32) -> bool {
        !(z < 1 || z > self.levels || y0 < 1 || y1 > self.height || y0 > y1)
    }

    pub fn load_rows(&mut self, z: i32, y0: i32, y1: i32, cells: &str, edges: &str) -> Result<(), String> {
        if !self.row_range_valid(z, y0, y1) {
            return Err("row range out of bounds".into());
        }
        let rows = (y1 - y0 + 1) as usize;
        let width = self.width as usize;
        let (cells, edges) = (cells.as_bytes(), edges.as_bytes());
        if cells.len() != rows * width * 2 || edges.len() != rows * width {
            return Err(format!(
                "row payload length mismatch (cells={} edges={} expected {}/{})",
                cells.len(),
                edges.len(),
                rows * width * 2,
                rows * width
            ));
        }
        let mut cell_cursor = 0;
        let mut edge_cursor = 0;
        for y in y0..=y1 {
            for x in 1..=self.width {
                let high = cell::decode_nibble(cells[cell_cursor]);
                let low = cell::decode_nibble(cells[cell_cursor + 1]);
                let mask = cell::decode_nibble(edges[edge_cursor]);
                cell_cursor += 2;
                edge_cursor += 1;
                if high < 0 || low < 0 || mask < 0 {
                    return Err(format!("bad encoding at x={x} y={y}"));
                }
                self.write_cell(x, y, z, ((high << 4) | low) as u8);
                let index = self.index(x, y);
                self.planes[(z - 1) as usize].edges[index] = mask as u8;
            }
        }
        Ok(())
    }

    pub fn audit_rows(
        &self,
        z: i32,
        y0: i32,
        y1: i32,
        cells: &str,
        edges: &str,
        mut detail: Option<&mut Vec<i32>>,
    ) -> Result<i32, String> {
        if !self.row_range_valid(z, y0, y1) {
            return Err("row range out of bounds".into());
        }
        let rows = (y1 - y0 + 1) as usize;
        let width = self.width as usize;
        let (cells, edges) = (cells.as_bytes(), edges.as_bytes());
        if cells.len() != rows * width * 2 || edges.len() != rows * width {
            return Err("row payload length mismatch".into());
        }
        let plane = &self.planes[(z - 1) as usize];
        let mut cell_cursor = 0;
        let mut edge_cursor = 0;
        let mut mismatches = 0;
        for y in y0..=y1 {
            for x in 1..=self.width {
                let high = cell::decode_nibble(cells[cell_cursor]);
                let low = cell::decode_nibble(cells[cell_cursor + 1]);
                let mask = cell::decode_nibble(edges[edge_cursor]);
                cell_cursor += 2;
                edge_cursor += 1;
                if high < 0 || low < 0 || mask < 0 {
                    return Err(format!("bad encoding at x={x} y={y}"));
                }
                let dm_cell = ((high << 4) | low) as u8;
                let dm_edge = mask as u8;
                let index = self.index(x, y);
                if plane.cells[index] != dm_cell || plane.edges[index] != dm_edge {
                    mismatches += 1;
                    if let Some(out) = detail.as_deref_mut() {
                        if out.len() < 16 * 6 {
                            out.extend_from_slice(&[
                                x,
                                y,
                                dm_cell as i32,
                                plane.cells[index] as i32,
                                dm_edge as i32,
                                plane.edges[index] as i32,
                            ]);
                        }
                    }
                }
            }
        }
        Ok(mismatches)
    }

    pub fn set_cell(&mut self, x: i32, y: i32, z: i32, code: u8) -> bool {
        if !self.in_bounds(x, y, z) {
            return false;
        }
        self.write_cell(x, y, z, code);
        true
    }

    pub fn set_edge(&mut self, x: i32, y: i32, z: i32, mask: u8) -> bool {
        if !self.in_bounds(x, y, z) || mask > 0xF {
            return false;
        }
        let index = self.index(x, y);
        self.planes[(z - 1) as usize].edges[index] = mask;
        true
    }

    pub fn set_annotation(&mut self, x: i32, y: i32, z: i32, kind: Annotation, value: u16) -> bool {
        if !self.in_bounds(x, y, z) {
            return false;
        }
        let map = &mut self.planes[(z - 1) as usize].annotations[kind as usize];
        if value == 0 {
            map.remove(&Self::key(x, y));
        } else {
            map.insert(Self::key(x, y), value);
        }
        true
    }

    pub fn cell_at(&self, x: i32, y: i32, z: i32) -> u8 {
        if self.in_bounds(x, y, z) {
            self.planes[(z - 1) as usize].cells[self.index(x, y)]
        } else {
            0
        }
    }

    pub fn edge_at(&self, x: i32, y: i32, z: i32) -> u8 {
        if self.in_bounds(x, y, z) {
            self.planes[(z - 1) as usize].edges[self.index(x, y)]
        } else {
            0
        }
    }

    pub fn annotation_at(&self, x: i32, y: i32, z: i32, kind: Annotation) -> u16 {
        if !self.in_bounds(x, y, z) {
            return 0;
        }
        self.planes[(z - 1) as usize].annotations[kind as usize]
            .get(&Self::key(x, y))
            .copied()
            .unwrap_or(0)
    }

    pub fn checksum(&self, z: i32) -> u32 {
        if z < 1 || z > self.levels {
            return 0;
        }
        let plane = &self.planes[(z - 1) as usize];
        let hash = plane
            .cells
            .iter()
            .chain(plane.edges.iter())
            .fold(2_166_136_261u32, |hash, &byte| {
                (hash ^ byte as u32).wrapping_mul(16_777_619)
            });
        hash & 0xFF_FFFF
    }

    fn cell_blocks_los(&self, x: i32, y: i32, z: i32, cover: bool) -> bool {
        if !self.in_bounds(x, y, z) {
            return true;
        }
        let code = self.planes[(z - 1) as usize].cells[self.index(x, y)];
        code & (if cover { cell::LOS_SOFT } else { cell::LOS_HARD }) != 0
    }

    #[allow(clippy::too_many_arguments)]
    pub fn los_blocked(&self, x1: i32, y1: i32, z1: i32, x2: i32, y2: i32, z2: i32, cover: bool) -> bool {
        if z1 != z2 || !self.in_bounds(x1, y1, z1) || !self.in_bounds(x2, y2, z2) {
            return true;
        }
        let (mut px, mut py) = (x1, y1);
        let (dx, dy) = (x2 - x1, y2 - y1);
        let (dx_abs, dy_abs) = (dx.abs(), dy.abs());
        let (step_x, step_y) = (dx.signum(), dy.signum());
        let mut x_error = dx_abs >> 1;
        let mut y_error = dy_abs >> 1;
        if dx_abs >= dy_abs {
            for _ in 0..dx_abs {
                y_error += dy_abs;
                if y_error >= dx_abs {
                    y_error -= dx_abs;
                    py += step_y;
                }
                px += step_x;
                if self.cell_blocks_los(px, py, z1, cover) {
                    return true;
                }
            }
        } else {
            for _ in 0..dy_abs {
                x_error += dx_abs;
                if x_error >= dy_abs {
                    x_error -= dy_abs;
                    px += step_x;
                }
                py += step_y;
                if self.cell_blocks_los(px, py, z1, cover) {
                    return true;
                }
            }
        }
        false
    }
}
