use std::collections::{HashMap, HashSet};

pub const MAX_LEVEL: i32 = 3;
pub const EXPOSED: u8 = 1;

pub const OP_IGNITE: i32 = 1;
pub const OP_EXTINGUISH: i32 = 2;
pub const OP_SET_FUEL: i32 = 3;
pub const OP_SET_SPREAD: i32 = 4;
pub const OP_SET_EXPOSED: i32 = 5;
pub const OP_ADD_FUEL: i32 = 6;
pub const OP_MIN_FUEL: i32 = 7;

const DEFAULT_SEED: u32 = 0x9E37_79B9;

#[derive(Clone, Copy, Default)]
struct Cell {
    level: u8,
    fuel: u8,
    spread: u8,
    flags: u8,
}

pub fn key(x: i32, y: i32, z: i32) -> u32 {
    (x as u32) | ((y as u32) << 12) | ((z as u32) << 24)
}

fn key_x(k: u32) -> i32 {
    (k & 0xFFF) as i32
}

fn key_y(k: u32) -> i32 {
    ((k >> 12) & 0xFFF) as i32
}

fn key_z(k: u32) -> i32 {
    ((k >> 24) & 0x7F) as i32
}

fn decode_nibble(c: u8) -> i32 {
    match c {
        b'0'..=b'?' => (c - b'0') as i32,
        _ => -1,
    }
}

pub struct FireEngine {
    w: i32,
    h: i32,
    zn: i32,
    planes: Vec<Vec<Cell>>,
    active: HashSet<u32>,
    pre_level: HashMap<u32, u8>,
    edit_deltas: Vec<f32>,
    burnt_count: i64,
    douse_threshold: i32,
    rain: bool,
    rng: u32,
}

impl FireEngine {
    pub fn new(w: i32, h: i32, zn: i32) -> Option<FireEngine> {
        if w < 1 || h < 1 || zn < 1 || w > 0xFFF || h > 0xFFF || zn > 0x7F {
            return None;
        }
        Some(FireEngine {
            w,
            h,
            zn,
            planes: vec![vec![Cell::default(); (w * h) as usize]; zn as usize],
            active: HashSet::new(),
            pre_level: HashMap::new(),
            edit_deltas: Vec::new(),
            burnt_count: 0,
            douse_threshold: 5,
            rain: false,
            rng: DEFAULT_SEED,
        })
    }

    pub fn grow_z(&mut self, zn: i32) -> bool {
        if zn < self.zn || zn > 0x7F {
            return false;
        }
        self.planes.resize(zn as usize, vec![Cell::default(); (self.w * self.h) as usize]);
        self.zn = zn;
        true
    }

    pub fn zn(&self) -> i32 {
        self.zn
    }

    fn in_bounds(&self, x: i32, y: i32, z: i32) -> bool {
        x >= 1 && x <= self.w && y >= 1 && y <= self.h && z >= 1 && z <= self.zn
    }

    fn index(&self, k: u32) -> (usize, usize) {
        ((key_z(k) - 1) as usize, ((key_y(k) - 1) * self.w + (key_x(k) - 1)) as usize)
    }

    fn at(&self, k: u32) -> &Cell {
        let (p, i) = self.index(k);
        &self.planes[p][i]
    }

    fn at_mut(&mut self, k: u32) -> &mut Cell {
        let (p, i) = self.index(k);
        &mut self.planes[p][i]
    }

    fn rand(&mut self) -> u32 {
        self.rng ^= self.rng << 13;
        self.rng ^= self.rng >> 17;
        self.rng ^= self.rng << 5;
        self.rng
    }

    fn roll(&mut self, pct: i32, wet: bool) -> bool {
        if pct <= 0 {
            return false;
        }
        let num = if wet { pct } else { pct * 2 };
        if num >= 200 {
            return true;
        }
        (self.rand() % 200) < num as u32
    }

    fn mark_pre(&mut self, k: u32, level: u8) {
        self.pre_level.entry(k).or_insert(level);
    }

    fn ignite(&mut self, k: u32, level: i32) {
        let old = self.at(k).level;
        self.mark_pre(k, old);
        self.at_mut(k).level = level as u8;
        self.active.insert(k);
    }

    pub fn load_rows(&mut self, z: i32, y0: i32, y1: i32, props: &str) -> Result<(), String> {
        if z < 1 || z > self.zn || y0 < 1 || y1 > self.h || y0 > y1 {
            return Err("row range out of bounds".into());
        }
        let rows = (y1 - y0 + 1) as usize;
        let bytes = props.as_bytes();
        let expected = rows * self.w as usize * 4;
        if bytes.len() != expected {
            return Err(format!("row payload length mismatch (props={} expected {expected})", bytes.len()));
        }
        let mut pi = 0;
        for y in y0..=y1 {
            for x in 1..=self.w {
                let fhi = decode_nibble(bytes[pi]);
                let flo = decode_nibble(bytes[pi + 1]);
                let spr = decode_nibble(bytes[pi + 2]);
                let flg = decode_nibble(bytes[pi + 3]);
                pi += 4;
                if fhi < 0 || flo < 0 || spr < 0 || flg < 0 {
                    return Err(format!("bad encoding at x={x} y={y}"));
                }
                let c = self.at_mut(key(x, y, z));
                c.fuel = ((fhi << 4) | flo) as u8;
                c.spread = spr as u8;
                c.flags = flg as u8;
            }
        }
        Ok(())
    }

    pub fn load_plane(&mut self, z: i32, values: &[f32]) -> Result<(), String> {
        if z < 1 || z > self.zn {
            return Err(format!("z {z} out of bounds"));
        }
        if values.len() != (self.w * self.h) as usize {
            return Err(format!("plane length {} expected {}", values.len(), self.w * self.h));
        }
        let plane = &mut self.planes[(z - 1) as usize];
        for (cell, &v) in plane.iter_mut().zip(values) {
            let packed = v as u32;
            cell.fuel = (packed & 0xFF) as u8;
            cell.spread = ((packed >> 8) & 0xFF).min(100) as u8;
            cell.flags = ((packed >> 16) & 0xFF) as u8;
        }
        Ok(())
    }

    pub fn apply_edits(&mut self, flat: &[f32]) -> usize {
        let mut applied = 0;
        for chunk in flat.chunks_exact(5) {
            let op = chunk[0] as i32;
            let (x, y, z) = (chunk[1] as i32, chunk[2] as i32, chunk[3] as i32);
            let a = chunk[4] as i32;
            if !self.in_bounds(x, y, z) {
                continue;
            }
            let k = key(x, y, z);
            let ok = match op {
                OP_IGNITE => {
                    let lvl = (if a <= 0 { 1 } else { a }).clamp(1, MAX_LEVEL);
                    let c = self.at_mut(k);
                    if c.fuel > 0 && (c.level as i32) < lvl {
                        c.level = lvl as u8;
                        self.active.insert(k);
                        self.edit_deltas.extend_from_slice(&[x as f32, y as f32, z as f32, lvl as f32]);
                        true
                    } else {
                        false
                    }
                }
                OP_EXTINGUISH => {
                    let c = self.at_mut(k);
                    let was = c.level;
                    c.level = 0;
                    if was != 0 {
                        self.edit_deltas.extend_from_slice(&[x as f32, y as f32, z as f32, 0.0]);
                    }
                    self.active.remove(&k);
                    true
                }
                OP_SET_FUEL => {
                    if (0..=255).contains(&a) {
                        self.at_mut(k).fuel = a as u8;
                        true
                    } else {
                        false
                    }
                }
                OP_SET_SPREAD => {
                    if (0..=100).contains(&a) {
                        self.at_mut(k).spread = a as u8;
                        true
                    } else {
                        false
                    }
                }
                OP_SET_EXPOSED => {
                    let c = self.at_mut(k);
                    if a != 0 {
                        c.flags |= EXPOSED;
                    } else {
                        c.flags &= !EXPOSED;
                    }
                    true
                }
                OP_ADD_FUEL => {
                    if a > 0 {
                        let c = self.at_mut(k);
                        c.fuel = (c.fuel as i32 + a).min(255) as u8;
                        true
                    } else {
                        false
                    }
                }
                OP_MIN_FUEL => {
                    if (1..=255).contains(&a) {
                        let c = self.at_mut(k);
                        c.fuel = c.fuel.max(a as u8);
                        true
                    } else {
                        false
                    }
                }
                _ => false,
            };
            applied += ok as usize;
        }
        applied
    }

    pub fn set_config(&mut self, name: &str, value: f32) -> bool {
        match name {
            "douse_threshold" => self.douse_threshold = (value as i32).max(0),
            "rain" => self.rain = value != 0.0,
            "seed" => {
                let s = value as i64 as u32;
                self.rng = if s != 0 { s } else { DEFAULT_SEED };
            }
            _ => return false,
        }
        true
    }

    pub fn tick(&mut self, dousing: impl Fn(i32, i32, i32) -> i32, out: &mut Vec<f32>) {
        self.pre_level.clear();
        let mut order: Vec<u32> = self.active.iter().copied().collect();
        order.sort_unstable();
        let mut burnt: Vec<f32> = Vec::new();

        for k in order {
            let (x, y, z) = (key_x(k), key_y(k), key_z(k));
            let level = self.at(k).level;
            if level == 0 {
                continue;
            }
            self.mark_pre(k, level);

            if dousing(x, y, z) >= self.douse_threshold {
                self.at_mut(k).level = 0;
                self.active.remove(&k);
                continue;
            }

            let fuel = self.at(k).fuel as i32 - level as i32;
            if fuel <= 0 {
                let c = self.at_mut(k);
                c.fuel = 0;
                c.level = 0;
                self.active.remove(&k);
                burnt.extend_from_slice(&[x as f32, y as f32, z as f32]);
                self.burnt_count += 1;
                continue;
            }
            self.at_mut(k).fuel = fuel as u8;

            let wet = self.rain && (self.at(k).flags & EXPOSED) != 0;
            let spread = self.at(k).spread as i32;
            if self.roll(spread, wet) {
                let c = self.at_mut(k);
                c.level = (c.level as i32 + 1).min(MAX_LEVEL) as u8;
            }

            for dy in -1..=1 {
                for dx in -1..=1 {
                    if dx == 0 && dy == 0 {
                        continue;
                    }
                    let (nx, ny) = (x + dx, y + dy);
                    if !self.in_bounds(nx, ny, z) {
                        continue;
                    }
                    let nk = key(nx, ny, z);
                    let (nfuel, nlevel, nspread) = {
                        let nc = self.at(nk);
                        (nc.fuel, nc.level, nc.spread)
                    };
                    if nfuel == 0 || nlevel != 0 {
                        continue;
                    }
                    if dousing(nx, ny, z) >= self.douse_threshold {
                        continue;
                    }
                    if self.roll(nspread as i32, wet) {
                        self.ignite(nk, 1);
                    }
                }
            }
        }

        let mut changed: Vec<u32> = self
            .pre_level
            .iter()
            .filter(|(k, pre)| self.at(**k).level != **pre)
            .map(|(k, _)| *k)
            .collect();
        changed.sort_unstable();

        out.push((self.edit_deltas.len() / 4 + changed.len()) as f32);
        out.append(&mut self.edit_deltas);
        for k in changed {
            out.extend_from_slice(&[key_x(k) as f32, key_y(k) as f32, key_z(k) as f32, self.at(k).level as f32]);
        }
        out.push((burnt.len() / 3) as f32);
        out.extend_from_slice(&burnt);
        self.pre_level.clear();
    }

    pub fn props_at(&self, x: i32, y: i32, z: i32) -> [f32; 4] {
        if !self.in_bounds(x, y, z) {
            return [0.0; 4];
        }
        let c = self.at(key(x, y, z));
        [c.level as f32, c.fuel as f32, c.spread as f32, c.flags as f32]
    }

    pub fn active_count(&self) -> usize {
        self.active.len()
    }

    pub fn burnt_count(&self) -> i64 {
        self.burnt_count
    }

    pub fn raining(&self) -> bool {
        self.rain
    }
}
