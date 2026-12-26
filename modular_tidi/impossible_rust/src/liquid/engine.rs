use std::collections::{BTreeMap, BTreeSet, HashMap, HashSet, VecDeque};

use super::grid::{step, Grid, CARDINALS};
use super::mix::Mix;

pub const MATS: usize = 1 << 16;
pub const MAX: i32 = 100;
pub const PRESSURE_THRESHOLD: i32 = 60;
const MAX_EVENTS: usize = 200;
const MAX_FALL_EVENTS: usize = 200;
const UBEND_EPSILON: i32 = 10;
const CLEANUP_INTERVAL: u32 = 50;
const VIS_REGION_INTERVAL: u32 = 4;
const DEFAULT_BAND_EDGES: [i32; 6] = [20, 30, 40, 55, 60, 95];
pub const SOFT_KIND: u32 = 1 << 8;
pub const ALL_KINDS: u32 = 0xFFFF;

pub const OP_ADD: i32 = 1;
pub const OP_SET: i32 = 2;
pub const OP_REMOVE: i32 = 3;
pub const OP_CLEAR: i32 = 4;
pub const OP_SET_SOURCE: i32 = 5;
pub const OP_CLEAR_SOURCE: i32 = 6;
pub const OP_SET_SINK: i32 = 7;
pub const OP_CLEAR_SINK: i32 = 8;
pub const OP_SET_FLOW_DIR: i32 = 9;
pub const OP_SET_TERRAIN: i32 = 10;
pub const OP_TAKE: i32 = 11;
pub const OP_PUT: i32 = 12;
pub const OP_SET_BASIN: i32 = 13;
pub const OP_SET_AQUIFER: i32 = 14;

#[derive(Clone, Default)]
struct Cell {
    mix: Mix,
    fluidsum: i32,
    buf_sum: i32,
    flow_dir: u8,
    pressure_mask: u8,
    vis_band: u8,
    vis_mat: u16,
    moved: bool,
    is_source: bool,
    source_mat: u16,
    production: i16,
    is_sink: bool,
    absorption: i16,
    basin_level: i16,
    basin_mat: u16,
}

pub fn accepts_edit(op: i32, valid_mat: bool, b: i32) -> bool {
    match op {
        OP_ADD | OP_REMOVE | OP_PUT | OP_TAKE => valid_mat && b > 0,
        OP_SET => valid_mat && b >= 0,
        OP_SET_SOURCE => valid_mat,
        OP_CLEAR | OP_CLEAR_SOURCE | OP_SET_SINK | OP_CLEAR_SINK | OP_SET_FLOW_DIR | OP_SET_TERRAIN | OP_SET_BASIN => true,
        OP_SET_AQUIFER => valid_mat || b <= 0,
        _ => false,
    }
}

pub fn key(x: i32, y: i32, z: i32) -> u32 {
    (x as u32) | ((y as u32) << 12) | ((z as u32) << 24)
}

pub fn key_x(k: u32) -> i32 {
    (k & 0xFFF) as i32
}

pub fn key_y(k: u32) -> i32 {
    ((k >> 12) & 0xFFF) as i32
}

pub fn key_z(k: u32) -> i32 {
    ((k >> 24) & 0x7F) as i32
}

fn unkey(k: u32) -> (i32, i32, i32) {
    (key_x(k), key_y(k), key_z(k))
}

#[derive(Clone, Copy)]
struct Seep {
    mat: u16,
    every: u16,
    due: u32,
    pulses: u32,
}

#[derive(Default)]
pub struct Engine {
    pub grid: Grid,
    cells: Vec<Cell>,
    active: BTreeSet<u32>,
    sleeping: BTreeSet<u32>,
    touched: BTreeSet<u32>,
    edited: BTreeSet<u32>,
    falls: Vec<f32>,
    last_fall_tick: HashMap<u32, u32>,
    sources: BTreeSet<u32>,
    sinks: BTreeSet<u32>,
    seeps: BTreeMap<u32, Seep>,
    seep_head: i32,
    seep_pulse: i32,
    seeps_open: bool,
    basins: BTreeSet<u32>,
    wet: BTreeSet<u32>,
    last_reported: HashMap<u32, i32>,
    band_pending: BTreeMap<u32, u32>,
    report_queue: VecDeque<u32>,
    report_queued: HashSet<u32>,
    report_forced: HashSet<u32>,
    report_edges: Vec<(i32, u32)>,
    soft_hold: i32,
    soft_margin: i32,
    soft_held: VecDeque<(u32, u32)>,
    soft_holding: HashSet<u32>,
    soft_due: HashSet<u32>,
    vis_floor: i32,
    vis_stale: HashSet<u32>,
    mats: Vec<String>,
    mat_ids: HashMap<String, usize>,
    mat_rgb: Vec<u32>,
    mat_flow: Vec<u16>,
    tick_count: u32,
    edge_drain: bool,
    drained_mass: i64,
    evap_threshold: i32,
    evap_rate: i32,
    fall_min_amt: i32,
    fall_cooldown_ticks: i32,
    ubend: bool,
    ubend_rate: i32,
    band_edges: [i32; 6],
    vis_hold_ticks: i32,
    max_deltas: i32,
    dirty: BTreeSet<u32>,
    deficit: i64,
    fixed_mats: usize,
    ubend_dirty: bool,
    newly_sleeping: Vec<u32>,
    vis_regions: bool,
    vis_region_of: HashMap<u32, u32>,
    vis_region_members: HashMap<u32, Vec<u32>>,
    vis_region_depth: HashMap<u32, i32>,
    vis_region_next: u32,
    vis_region_seeds: Vec<u32>,
    vis_region_dissolve: Vec<u32>,
    vis_sent: HashMap<u32, i32>,
}

impl Engine {
    pub fn new(grid: Grid) -> Engine {
        let size = (grid.w * grid.h * grid.zn) as usize;
        Engine {
            grid,
            cells: vec![Cell::default(); size],
            mats: vec![String::new()],
            mat_rgb: vec![0],
            mat_flow: vec![1000],
            evap_rate: 1,
            seep_head: MAX,
            seep_pulse: MAX / 7,
            fall_min_amt: 10,
            fall_cooldown_ticks: 20,
            ubend_rate: 10,
            band_edges: DEFAULT_BAND_EDGES,
            vis_hold_ticks: 4,
            ubend_dirty: true,
            ..Engine::default()
        }
    }

    pub fn grow_z(&mut self, zn: i32) -> bool {
        if !self.grid.grow_z(zn) {
            return false;
        }
        self.cells
            .resize((self.grid.w * self.grid.h * self.grid.zn) as usize, Cell::default());
        self.ubend_dirty = true;
        true
    }

    pub fn ready(&self) -> bool {
        self.grid.w > 0
    }

    pub fn register_mat(&mut self, name: &str) -> Option<usize> {
        if !self.ready() {
            return None;
        }
        if let Some(&i) = self.mat_ids.get(name) {
            return Some(i);
        }
        if self.mats.len() >= MATS {
            return None;
        }
        self.mat_ids.insert(name.to_string(), self.mats.len());
        self.mats.push(name.to_string());
        self.mat_rgb.push(0);
        self.mat_flow.push(1000);
        Some(self.mats.len() - 1)
    }

    pub fn mat_count(&self) -> usize {
        self.mats.len() - 1
    }

    pub fn has_mat(&self, id: i32) -> bool {
        self.valid_mat(id)
    }

    fn valid_mat(&self, id: i32) -> bool {
        id >= 1 && (id as usize) < self.mats.len()
    }

    pub fn set_mat_color(&mut self, id: i32, rgb: u32) -> bool {
        if !self.valid_mat(id) {
            return false;
        }
        self.mat_rgb[id as usize] = rgb;
        true
    }

    pub fn set_mat_flow(&mut self, id: i32, permille: u16) -> bool {
        if !self.valid_mat(id) {
            return false;
        }
        self.mat_flow[id as usize] = permille;
        true
    }

    pub fn set_config(&mut self, name: &str, value: f32) -> bool {
        let v = value as i32;
        match name {
            "edge_drain" => self.edge_drain = value != 0.0,
            "evap_threshold" => self.evap_threshold = v,
            "evap_rate" => self.evap_rate = v,
            "fall_min_amt" => self.fall_min_amt = v,
            "fall_cooldown_ticks" => self.fall_cooldown_ticks = v,
            "ubend" => {
                self.ubend = value != 0.0;
                self.ubend_dirty = true;
            }
            "ubend_rate" => self.ubend_rate = v,
            "vis_hold_ticks" => self.vis_hold_ticks = v,
            "vis_regions" => {
                self.vis_regions = value != 0.0;
                if !self.vis_regions {
                    self.clear_vis_regions();
                }
            }
            "max_deltas" => self.max_deltas = v,
            "vis_floor" => self.vis_floor = v.max(0),
            "seep_head" => self.seep_head = v.clamp(1, MAX),
            "seep_pulse" => self.seep_pulse = v.clamp(1, MAX),
            "report_edge" => self.add_report_edge(v),
            "soft_hold" => self.soft_hold = v.max(0),
            "soft_margin" => self.soft_margin = v.max(0),
            "fixed_mats" => self.fixed_mats = v.max(0) as usize,
            _ => match name.strip_prefix("band").and_then(|n| n.parse::<usize>().ok()) {
                Some(n @ 1..=6) if name.len() == 5 => self.band_edges[n - 1] = v,
                _ => return false,
            },
        }
        true
    }

    pub fn backlog_count(&self) -> usize {
        self.report_queue.len()
    }

    pub fn active_count(&self) -> usize {
        self.active.len()
    }

    pub fn sleeping_count(&self) -> usize {
        self.sleeping.len()
    }

    pub fn drained_mass(&self) -> i64 {
        self.drained_mass
    }

    fn in_bounds(&self, x: i32, y: i32, z: i32) -> bool {
        self.grid.in_bounds(x, y, z)
    }

    fn idx(&self, k: u32) -> usize {
        let (x, y, z) = unkey(k);
        (((z - 1) * self.grid.h + (y - 1)) * self.grid.w + (x - 1)) as usize
    }

    fn cell(&self, k: u32) -> &Cell {
        &self.cells[self.idx(k)]
    }

    fn cell_mut(&mut self, k: u32) -> &mut Cell {
        let i = self.idx(k);
        &mut self.cells[i]
    }

    fn scale_flow(&self, base: i32, mat: usize) -> i32 {
        ((base as i64 * self.mat_flow[mat] as i64) / 1000) as i32
    }

    fn blend_rgb(&self, c: &Cell) -> u32 {
        let (mut r, mut g, mut b, mut w) = (0u32, 0u32, 0u32, 0u32);
        for (m, amt, _) in c.mix.entries() {
            let (amt, rgb) = (amt as i32, self.mat_rgb[m]);
            if amt <= 0 || rgb == 0 {
                continue;
            }
            let amt = amt as u32;
            r = r.wrapping_add(((rgb >> 16) & 0xff) * amt);
            g = g.wrapping_add(((rgb >> 8) & 0xff) * amt);
            b = b.wrapping_add((rgb & 0xff) * amt);
            w = w.wrapping_add(amt);
        }
        if w == 0 {
            return 0;
        }
        ((r / w) << 16) | ((g / w) << 8) | (b / w)
    }

    fn band_for(&self, total: i32) -> i32 {
        if total <= 0 {
            return 0;
        }
        for (i, edge) in self.band_edges.iter().enumerate() {
            if total <= *edge {
                return i as i32 + 1;
            }
        }
        7
    }

    fn touch(&mut self, k: u32) {
        self.touched.insert(k);
    }

    fn activate(&mut self, k: u32) {
        self.active.insert(k);
        self.sleeping.remove(&k);
    }

    fn recompute_sum(&mut self, k: u32) {
        let c = self.cell_mut(k);
        let sum = c.mix.vol_sum();
        let changed = sum != c.fluidsum;
        c.fluidsum = sum;
        self.ubend_dirty |= changed;
        self.dirty.insert(k);
    }

    pub fn take_dirty(&mut self) -> Vec<u32> {
        std::mem::take(&mut self.dirty).into_iter().collect()
    }

    pub fn cell_snapshot(&self, k: u32) -> (i32, Vec<(u16, i16)>) {
        let c = self.cell(k);
        let types = c
            .mix
            .entries()
            .map(|(m, amt, buf)| (m as u16, amt as i32 + (buf as i32).min(0)))
            .filter(|(_, amt)| *amt > 0)
            .map(|(m, amt)| (m, amt as i16))
            .collect();
        (c.fluidsum, types)
    }

    pub fn deficit(&self) -> i64 {
        self.deficit
    }

    fn take_from_pool(&mut self, k: u32, m: usize, amount: i32) {
        let here = self.cell_mut(k).mix.reduce(m, amount);
        let mut remaining = amount - here;
        if remaining > 0 && self.wet.contains(&k) {
            let mut members = Vec::new();
            self.pool_members(k, &mut members);
            for member in members {
                if remaining == 0 {
                    break;
                }
                if member == k {
                    continue;
                }
                let take = self.cell_mut(member).mix.reduce(m, remaining);
                if take <= 0 {
                    continue;
                }
                remaining -= take;
                self.recompute_sum(member);
                self.activate(member);
                self.edited.insert(member);
                self.wake_neighbors(member);
            }
        }
        self.deficit += remaining as i64;
    }

    fn pool_link(&self, from: u32, x: i32, y: i32, z: i32) -> Option<u32> {
        let (fx, fy, fz) = unkey(from);
        if !self.in_bounds(x, y, z) || self.grid.blocks_flow(x, y, z) || self.grid.edge_blocked(fx, fy, fz, x, y, z) {
            return None;
        }
        let nk = key(x, y, z);
        (self.wet.contains(&nk) && self.has_liquid(nk)).then_some(nk)
    }

    fn pool_members(&self, start: u32, out: &mut Vec<u32>) {
        out.clear();
        out.push(start);
        let mut seen: HashSet<u32> = HashSet::new();
        seen.insert(start);
        let mut next = 0;
        while next < out.len() {
            let k = out[next];
            next += 1;
            let (x, y, z) = unkey(k);
            if self.grid.blocks_flow(x, y, z) {
                continue;
            }
            for dir in CARDINALS {
                let (dx, dy) = step(dir);
                if let Some(nk) = self.pool_link(k, x + dx, y + dy, z) {
                    if seen.insert(nk) {
                        out.push(nk);
                    }
                }
            }
        }
        out.sort_unstable();
    }

    fn wake_neighbors(&mut self, k: u32) {
        let (x, y, z) = unkey(k);
        for dir in CARDINALS {
            let (dx, dy) = step(dir);
            let (nx, ny) = (x + dx, y + dy);
            if !self.in_bounds(nx, ny, z) {
                continue;
            }
            let nk = key(nx, ny, z);
            if self.cell(nk).fluidsum > 0 {
                self.activate(nk);
            }
        }
    }

    fn evaporate(&mut self, k: u32) {
        let c = self.cell(k);
        let (mut best, mut best_amt) = (0usize, 0i16);
        for (m, amt, _) in c.mix.entries() {
            if amt > 0 && (best == 0 || amt > best_amt) {
                best = m;
                best_amt = amt;
            }
        }
        if best == 0 {
            return;
        }
        let wanted = self.evap_rate.min(best_amt as i32);
        let amt = self.cell_mut(k).mix.reduce(best, wanted);
        self.drained_mass += amt as i64;
        self.recompute_sum(k);
        self.touch(k);
        self.wake_neighbors(k);
        if self.cell(k).fluidsum == 0 {
            self.active.remove(&k);
            self.sleeping.remove(&k);
            self.wet.remove(&k);
            self.ubend_dirty = true;
        }
    }

    pub fn apply_edits(&mut self, flat: &[f32]) -> usize {
        if !self.ready() {
            return 0;
        }
        let mut applied = 0;
        for chunk in flat.as_chunks::<6>().0 {
            let op = chunk[0] as i32;
            let (x, y, z) = (chunk[1] as i32, chunk[2] as i32, chunk[3] as i32);
            let (a, b) = (chunk[4] as i32, chunk[5] as i32);
            if !self.in_bounds(x, y, z) {
                continue;
            }
            let k = key(x, y, z);
            let valid_a = self.valid_mat(a);
            if !accepts_edit(op, valid_a, b) {
                continue;
            }
            match op {
                OP_ADD => {
                    let c = self.cell_mut(k);
                    let room = MAX - (c.fluidsum + c.buf_sum);
                    let amt = b.clamp(0, room.max(0));
                    c.mix.add_vol(a as usize, amt);
                }
                OP_SET => {
                    self.cell_mut(k).mix.set_clamped(a as usize, b);
                }
                OP_REMOVE => {
                    self.cell_mut(k).mix.reduce(a as usize, b);
                }
                OP_CLEAR => {
                    self.cell_mut(k).mix.clear_vol();
                    self.report_forced.insert(k);
                }
                OP_SET_SOURCE => {
                    let c = self.cell_mut(k);
                    c.is_source = true;
                    c.source_mat = a as u16;
                    c.production = b.clamp(0, i16::MAX as i32) as i16;
                    self.sources.insert(k);
                }
                OP_CLEAR_SOURCE => {
                    let c = self.cell_mut(k);
                    c.is_source = false;
                    c.production = 0;
                    self.sources.remove(&k);
                }
                OP_SET_SINK => {
                    let c = self.cell_mut(k);
                    c.is_sink = true;
                    c.absorption = b.clamp(0, i16::MAX as i32) as i16;
                    self.sinks.insert(k);
                }
                OP_CLEAR_SINK => {
                    let c = self.cell_mut(k);
                    c.is_sink = false;
                    c.absorption = 0;
                    self.sinks.remove(&k);
                }
                OP_SET_FLOW_DIR => {
                    self.cell_mut(k).flow_dir = (a & 0xF) as u8;
                }
                OP_SET_TERRAIN => {
                    self.grid.set_terrain(x, y, z, a as u8);
                }
                OP_PUT => {
                    self.cell_mut(k).mix.put(a as usize, b);
                }
                OP_SET_AQUIFER => {
                    if valid_a && b > 0 {
                        let due = self.seeps.get(&k).map_or(self.tick_count.wrapping_add(1), |seep| seep.due);
                        let pulses = self.seeps.get(&k).map_or(0, |seep| seep.pulses);
                        self.seeps.insert(
                            k,
                            Seep {
                                mat: a as u16,
                                every: b.min(u16::MAX as i32) as u16,
                                due,
                                pulses,
                            },
                        );
                    } else {
                        self.seeps.remove(&k);
                    }
                }
                OP_SET_BASIN => {
                    let c = self.cell_mut(k);
                    if valid_a && b > 0 {
                        c.basin_mat = a as u16;
                        c.basin_level = b.min(MAX) as i16;
                        self.basins.insert(k);
                    } else {
                        c.basin_mat = 0;
                        c.basin_level = 0;
                        self.basins.remove(&k);
                    }
                }
                OP_TAKE => {
                    self.take_from_pool(k, a as usize, b);
                }
                _ => {}
            }
            self.recompute_sum(k);
            self.activate(k);
            self.edited.insert(k);
            self.ubend_dirty = true;
            if (OP_ADD..=OP_CLEAR).contains(&op) || op >= OP_SET_TERRAIN {
                self.wake_neighbors(k);
            }
            applied += 1;
        }
        applied
    }

    fn transfer_buffered(&mut self, from: u32, to: u32, m: usize, amt: i32) {
        let src = self.cell_mut(from);
        src.mix.add_buf(m, -amt);
        src.buf_sum -= amt;
        let dst = self.cell_mut(to);
        dst.mix.add_buf(m, amt);
        dst.buf_sum += amt;
    }

    fn mark_receiver(&mut self, k: u32) {
        self.activate(k);
        self.cell_mut(k).moved = true;
        self.touch(k);
    }

    fn update_cell(&mut self, k: u32) {
        let (x, y, z) = unkey(k);
        let mut did_move = false;

        let mut next = self.cell(k).mix.next_with_vol(0);
        while let Some(m) = next {
            next = self.cell(k).mix.next_with_vol(m);
            let c = self.cell(k);
            let mut cur = c.mix.vol(m) as i32 + (c.mix.buf(m) as i32).min(0);
            if cur <= 0 {
                continue;
            }
            self.cell_mut(k).pressure_mask = 0;

            let bz = self.grid.z_below(z);
            if bz != 0
                && self.in_bounds(x, y, bz)
                && !self.grid.blocks_flow(x, y, bz)
                && (self.grid.is_breached(x, y, z) || (self.grid.is_openspace(x, y, z) && !self.leaks(k, key(x, y, bz))))
            {
                let bk = key(x, y, bz);
                let below = self.cell(bk);
                let space = (MAX - (below.fluidsum + below.buf_sum)).max(0);
                let drop = self.scale_flow(cur.min(space), m);
                if drop > 0 {
                    self.transfer_buffered(k, bk, m, drop);
                    self.mark_receiver(bk);
                    if drop >= self.fall_min_amt {
                        let due = match self.last_fall_tick.get(&bk) {
                            None => true,
                            Some(t) => self.tick_count.wrapping_sub(*t) >= self.fall_cooldown_ticks as u32,
                        };
                        if due && self.falls.len() / 4 < MAX_FALL_EVENTS {
                            self.falls
                                .extend_from_slice(&[x as f32, y as f32, bz as f32, drop as f32]);
                            self.last_fall_tick.insert(bk, self.tick_count);
                        }
                    }
                    cur -= drop;
                    did_move = true;
                }
            }

            if cur <= 0 {
                continue;
            }

            let mut lateral_moved = false;
            let flow_dir = self.cell(k).flow_dir;
            let mut preferred: Option<u32> = None;
            if flow_dir != 0 {
                let (dx, dy) = step(flow_dir);
                let (fx, fy) = (x + dx, y + dy);
                if (dx != 0 || dy != 0)
                    && self.in_bounds(fx, fy, z)
                    && !self.grid.blocks_flow(fx, fy, z)
                    && !self.grid.edge_blocked(x, y, z, fx, fy, z)
                    && self.cell(key(fx, fy, z)).fluidsum < cur
                    && !self.leaks(k, key(fx, fy, z))
                {
                    preferred = Some(key(fx, fy, z));
                }
            }

            let mut low: Vec<(Option<u32>, u8)> = Vec::with_capacity(4);
            for dir in CARDINALS {
                let (dx, dy) = step(dir);
                let (nx, ny) = (x + dx, y + dy);
                if !self.in_bounds(nx, ny, z) {
                    if self.edge_drain && !self.grid.edge_blocked(x, y, z, nx, ny, z) && !self.is_basin(k) && !self.cell(k).is_source {
                        low.push((None, dir));
                    }
                    continue;
                }
                if self.grid.blocks_flow(nx, ny, z) || self.grid.edge_blocked(x, y, z, nx, ny, z) {
                    continue;
                }
                let nk = key(nx, ny, z);
                if self.cell(nk).fluidsum < cur && !self.leaks(k, nk) {
                    low.push((Some(nk), dir));
                }
            }

            if !low.is_empty() {
                if let Some(pk) = preferred.filter(|p| low.iter().any(|(n, _)| *n == Some(*p))) {
                    let p = self.cell(pk);
                    let mut flow = ((cur - p.fluidsum) * 6) / 10;
                    let proom = MAX - (p.fluidsum + p.buf_sum);
                    if flow > proom {
                        flow = proom;
                    }
                    if flow > 0 {
                        flow = self.scale_flow(flow.min(cur), m);
                    }
                    if flow > 0 {
                        self.transfer_buffered(k, pk, m, flow);
                        self.cell_mut(k).pressure_mask |= flow_dir;
                        self.mark_receiver(pk);
                        cur -= flow;
                        did_move = true;
                        lateral_moved = true;
                    }
                }

                let total: i32 = cur
                    + low
                        .iter()
                        .filter_map(|(n, _)| n.map(|nk| self.cell(nk).fluidsum))
                        .sum::<i32>();
                let target = total / (low.len() as i32 + 1);

                for (n, dir) in low.iter().copied() {
                    let mut flow = target - n.map_or(0, |nk| self.cell(nk).fluidsum);
                    if let Some(nk) = n {
                        let nc = self.cell(nk);
                        let nroom = MAX - (nc.fluidsum + nc.buf_sum);
                        if flow > nroom {
                            flow = nroom;
                        }
                    }
                    if flow <= 0 {
                        continue;
                    }
                    flow = self.scale_flow(flow.min(cur), m);
                    if flow <= 0 {
                        continue;
                    }
                    match n {
                        Some(nk) => {
                            self.transfer_buffered(k, nk, m, flow);
                            self.mark_receiver(nk);
                        }
                        None => {
                            let c = self.cell_mut(k);
                            c.mix.add_buf(m, -flow);
                            c.buf_sum -= flow;
                            self.drained_mass += flow as i64;
                        }
                    }
                    self.cell_mut(k).pressure_mask |= dir;
                    cur -= flow;
                    did_move = true;
                    lateral_moved = true;
                }
            }

            if !lateral_moved && !low.is_empty() && cur > 0 {
                let candidates: Vec<(u32, u8)> = low
                    .iter()
                    .filter_map(|(n, dir)| n.map(|nk| (nk, *dir)))
                    .filter(|(nk, _)| {
                        let sc = self.cell(*nk);
                        sc.fluidsum <= cur - 2 && sc.fluidsum + sc.buf_sum < MAX
                    })
                    .collect();
                let amt = self.scale_flow(1, m);
                if !candidates.is_empty() && amt > 0 {
                    let mut h = k
                        .wrapping_mul(374761393)
                        .wrapping_add(self.tick_count.wrapping_mul(668265263))
                        .wrapping_add((m as u32).wrapping_mul(2246822519));
                    h = (h ^ (h >> 13)).wrapping_mul(1274126177);
                    let (nk, dir) = candidates[(h % candidates.len() as u32) as usize];
                    self.transfer_buffered(k, nk, m, amt);
                    self.mark_receiver(nk);
                    self.cell_mut(k).pressure_mask |= dir;
                    did_move = true;
                }
            }
        }

        let c = self.cell(k);
        let projected = c.fluidsum + c.buf_sum;
        if projected > MAX && !self.is_basin(k) {
            let az = self.grid.z_above(z);
            if az != 0
                && self.in_bounds(x, y, az)
                && self.grid.is_openspace(x, y, az)
                && !self.grid.blocks_flow(x, y, az)
            {
                let ak = key(x, y, az);
                let above = self.cell(ak);
                let room = MAX - (above.fluidsum + above.buf_sum);
                let push = (projected - MAX).min(room);
                if push > 0 {
                    let mut transferred = 0;
                    let mut next = self.cell(k).mix.next_with_mass(0);
                    while let Some(m) = next {
                        next = self.cell(k).mix.next_with_mass(m);
                        if self.mat_flow[m] == 0 {
                            continue;
                        }
                        let c = self.cell(k);
                        let amt = c.mix.vol(m) as i32 + c.mix.buf(m) as i32;
                        if amt <= 0 {
                            continue;
                        }
                        let t = (push * amt) / projected;
                        if t > 0 {
                            self.transfer_buffered(k, ak, m, t);
                            transferred += t;
                        }
                    }
                    let mut remainder = push - transferred;
                    let mut next = self.cell(k).mix.next_with_mass(0);
                    while let Some(m) = next {
                        next = self.cell(k).mix.next_with_mass(m);
                        if remainder <= 0 {
                            break;
                        }
                        if self.mat_flow[m] == 0 {
                            continue;
                        }
                        let c = self.cell(k);
                        let left = c.mix.vol(m) as i32 + c.mix.buf(m) as i32;
                        if left <= 0 {
                            continue;
                        }
                        let take = remainder.min(left);
                        self.transfer_buffered(k, ak, m, take);
                        transferred += take;
                        remainder -= take;
                    }
                    if transferred > 0 {
                        self.mark_receiver(ak);
                        did_move = true;
                    }
                }
            }
        }

        if did_move {
            self.cell_mut(k).moved = true;
            self.touch(k);
        }
    }

    fn commit_buffers(&mut self, order: &[u32]) {
        for &k in order {
            let c = self.cell(k);
            if c.buf_sum == 0 {
                if self.evap_threshold > 0 && !c.is_source && c.fluidsum > 0 && c.fluidsum < self.evap_threshold {
                    self.evaporate(k);
                }
                continue;
            }
            let c = self.cell_mut(k);
            c.mix.commit();
            c.buf_sum = 0;
            self.recompute_sum(k);
            self.touch(k);
            self.wake_neighbors(k);
        }
    }

    fn move_committed(&mut self, from: u32, to: u32, m: usize, amt: i32) -> i32 {
        let moved = self.cell_mut(from).mix.reduce(m, amt);
        self.cell_mut(to).mix.add_vol(m, moved);
        moved
    }

    fn process_pressure(&mut self, order: &[u32], events: &mut Vec<f32>) {
        for &k in order {
            let source_total = self.cell(k).fluidsum;
            if source_total < PRESSURE_THRESHOLD {
                continue;
            }
            let (x, y, z) = unkey(k);
            for outlet in [
                Some(CARDINALS[0]),
                Some(CARDINALS[1]),
                Some(CARDINALS[2]),
                Some(CARDINALS[3]),
                None,
            ] {
                let (mut tx, mut ty, mut tz) = (x, y, z);
                if let Some(dir) = outlet {
                    let (dx, dy) = step(dir);
                    tx += dx;
                    ty += dy;
                } else {
                    if !self.grid.is_openspace(x, y, z) {
                        continue;
                    }
                    tz = self.grid.z_below(z);
                    if tz == 0 {
                        continue;
                    }
                }
                if !self.in_bounds(tx, ty, tz)
                    || self.grid.blocks_flow(tx, ty, tz)
                    || self.grid.edge_blocked(x, y, z, tx, ty, tz)
                {
                    continue;
                }
                let tk = key(tx, ty, tz);
                if self.leaks(k, tk) {
                    continue;
                }
                let dst = self.cell(tk);
                if dst.fluidsum >= PRESSURE_THRESHOLD {
                    continue;
                }
                let total_pressure = source_total - PRESSURE_THRESHOLD;
                let max_push = MAX - (dst.fluidsum + dst.buf_sum);
                let amount = (total_pressure.min(max_push) * 3) / 10;
                if amount <= 0 {
                    continue;
                }

                let mut transferred = 0;
                let mut next = self.cell(k).mix.next_with_vol(0);
                while let Some(m) = next {
                    next = self.cell(k).mix.next_with_vol(m);
                    if self.mat_flow[m] == 0 {
                        continue;
                    }
                    let amt = self.cell(k).mix.vol(m) as i32;
                    if amt <= 0 {
                        continue;
                    }
                    let t = ((amount * amt) / source_total).min(amt);
                    if t > 0 {
                        transferred += self.move_committed(k, tk, m, t);
                    }
                }
                let mut remainder = amount - transferred;
                let mut next = self.cell(k).mix.next_with_vol(0);
                while let Some(m) = next {
                    next = self.cell(k).mix.next_with_vol(m);
                    if remainder <= 0 {
                        break;
                    }
                    if self.mat_flow[m] == 0 {
                        continue;
                    }
                    let left = self.cell(k).mix.vol(m) as i32;
                    if left <= 0 {
                        continue;
                    }
                    let take = remainder.min(left);
                    let moved = self.move_committed(k, tk, m, take);
                    transferred += moved;
                    remainder -= moved;
                }
                if transferred <= 0 {
                    continue;
                }
                self.recompute_sum(k);
                self.recompute_sum(tk);
                self.cell_mut(k).moved = true;
                self.cell_mut(tk).moved = true;
                self.activate(tk);
                self.touch(k);
                self.touch(tk);
                self.wake_neighbors(k);

                if transferred >= 5 && events.len() / 7 < MAX_EVENTS {
                    events.extend_from_slice(&[
                        x as f32,
                        y as f32,
                        z as f32,
                        tx as f32,
                        ty as f32,
                        tz as f32,
                        transferred as f32,
                    ]);
                }
            }
        }
    }

    fn process_sources(&mut self) {
        let keys: Vec<u32> = self.sources.iter().copied().collect();
        for k in keys {
            let c = self.cell(k);
            if !c.is_source || !self.valid_mat(c.source_mat as i32) {
                continue;
            }
            let amt = MAX.min(c.production as i32).min(MAX - (c.fluidsum + c.buf_sum));
            if amt <= 0 {
                if c.fluidsum > MAX {
                    let (x, y, z) = unkey(k);
                    let az = self.grid.z_above(z);
                    if az != 0
                        && self.in_bounds(x, y, az)
                        && self.grid.is_openspace(x, y, az)
                        && !self.grid.blocks_flow(x, y, az)
                        && self.cell(key(x, y, az)).fluidsum < MAX
                    {
                        self.activate(k);
                    }
                }
                continue;
            }
            let mat = c.source_mat as usize;
            self.cell_mut(k).mix.add_vol(mat, amt);
            self.recompute_sum(k);
            self.activate(k);
            self.touch(k);
            self.update_cell(k);
        }
    }

    fn absorb(&mut self, k: u32, amount: i32) {
        let total = self.cell(k).fluidsum;
        let amount = amount.min(total);
        if amount <= 0 {
            return;
        }
        let mut removed = 0;
        let mut next = self.cell(k).mix.next_with_vol(0);
        while let Some(m) = next {
            next = self.cell(k).mix.next_with_vol(m);
            let share = (amount * self.cell(k).mix.vol(m) as i32) / total;
            if share > 0 {
                removed += self.cell_mut(k).mix.reduce(m, share);
            }
        }
        let mut next = self.cell(k).mix.next_with_vol(0);
        while let Some(m) = next {
            next = self.cell(k).mix.next_with_vol(m);
            if removed >= amount {
                break;
            }
            removed += self.cell_mut(k).mix.reduce(m, amount - removed);
        }
        self.drained_mass += removed as i64;
        self.recompute_sum(k);
        self.activate(k);
        self.touch(k);
        self.wake_neighbors(k);
    }

    fn landing_room(&self, x: i32, y: i32, z: i32) -> Option<i32> {
        let mut landing = None;
        let mut level = z;
        loop {
            let bz = self.grid.z_below(level);
            if bz == 0 || !self.in_bounds(x, y, bz) || self.grid.blocks_flow(x, y, bz) {
                break;
            }
            landing = Some(key(x, y, bz));
            if !self.grid.is_openspace(x, y, bz) {
                break;
            }
            level = bz;
        }
        landing.map(|k| {
            let c = self.cell(k);
            (MAX - (c.fluidsum + c.buf_sum)).max(0)
        })
    }

    fn seep_interval(k: u32, seep: Seep) -> u32 {
        let (low, high) = ((seep.every as u32 / 7).max(1), seep.every as u32 * 2);
        let mut h = k
            .wrapping_mul(374761393)
            .wrapping_add(seep.pulses.wrapping_mul(668265263));
        h = (h ^ (h >> 13)).wrapping_mul(1274126177);
        h ^= h >> 16;
        low + h % (high - low + 1)
    }

    fn process_seeps(&mut self) {
        let keys: Vec<u32> = self.seeps.keys().copied().collect();
        let mut open = false;
        for k in keys {
            let (x, y, z) = unkey(k);
            if self.grid.blocks_flow(x, y, z) || self.is_basin(k) || self.cell(k).is_source {
                continue;
            }
            let falls = self.grid.is_openspace(x, y, z).then(|| self.landing_room(x, y, z)).flatten();
            let keep = match falls {
                Some(room) if room > 0 => None,
                Some(_) => Some(0),
                None => Some(self.seep_head),
            };
            if let Some(keep) = keep {
                let sum = self.cell(k).fluidsum;
                if sum > keep {
                    self.absorb(k, sum - keep);
                }
                if self.cell(k).fluidsum >= keep {
                    if let Some(above) = self.open_above(x, y, z) {
                        let stacked = self.cell(above).fluidsum;
                        self.absorb(above, stacked);
                    }
                }
            }
            let c = self.cell(k);
            let room = keep.map_or(self.seep_pulse, |keep| keep - c.fluidsum).min(MAX - (c.fluidsum + c.buf_sum));
            open |= room > 0;
            let seep = self.seeps[&k];
            if self.tick_count.wrapping_sub(seep.due) >= 1 << 31 {
                continue;
            }
            let due = self.tick_count.wrapping_add(Self::seep_interval(k, seep));
            if let Some(entry) = self.seeps.get_mut(&k) {
                entry.due = due;
                entry.pulses = entry.pulses.wrapping_add(1);
            }
            let amount = self.seep_pulse.min(room);
            if amount > 0 {
                self.cell_mut(k).mix.add_vol(seep.mat as usize, amount);
                self.recompute_sum(k);
                self.activate(k);
                self.touch(k);
            }
        }
        self.seeps_open = open;
    }

    fn sink_mats(&self, k: u32) -> Vec<usize> {
        let fixed = if self.fixed_mats > 0 { self.fixed_mats.min(self.mats.len() - 1) } else { self.mats.len() - 1 };
        let mut passes: Vec<usize> = (1..=fixed).collect();
        passes.extend(self.cell(k).mix.entries().filter(|e| e.0 > fixed && e.1 > 0).map(|e| e.0));
        passes
    }

    fn is_basin(&self, k: u32) -> bool {
        self.cell(k).basin_level > 0
    }

    fn leaks(&self, from: u32, to: u32) -> bool {
        let level = self.cell(from).basin_level;
        level > 0 && self.cell(to).basin_level != level
    }

    fn process_basins(&mut self) {
        let mut keys: Vec<u32> = self
            .active
            .iter()
            .chain(self.touched.iter())
            .copied()
            .filter(|&k| self.is_basin(k))
            .collect();
        keys.sort_unstable();
        keys.dedup();
        for k in keys {
            let c = self.cell(k);
            let level = c.basin_level as i32;
            let total = c.fluidsum;
            if total == level || level <= 0 {
                continue;
            }
            if total < level {
                let mat = c.basin_mat as usize;
                self.cell_mut(k).mix.add_vol(mat, level - total);
            } else {
                let excess = total - level;
                let mut removed = 0;
                let mut next = self.cell(k).mix.next_with_vol(0);
                while let Some(m) = next {
                    next = self.cell(k).mix.next_with_vol(m);
                    let t = (excess * self.cell(k).mix.vol(m) as i32) / total;
                    if t > 0 {
                        removed += self.cell_mut(k).mix.reduce(m, t);
                    }
                }
                let mut next = self.cell(k).mix.next_with_vol(0);
                while let Some(m) = next {
                    next = self.cell(k).mix.next_with_vol(m);
                    if removed >= excess {
                        break;
                    }
                    removed += self.cell_mut(k).mix.reduce(m, excess - removed);
                }
                self.drained_mass += removed as i64;
            }
            self.recompute_sum(k);
            self.activate(k);
            self.touch(k);
            self.wake_neighbors(k);
        }
    }

    fn process_sinks(&mut self) {
        let keys: Vec<u32> = self.sinks.iter().copied().collect();
        for k in keys {
            if !self.cell(k).is_sink {
                continue;
            }
            for m in self.sink_mats(k) {
                let c = self.cell_mut(k);
                let absorption = c.absorption as i32;
                c.mix.reduce(m, absorption);
                self.recompute_sum(k);
                self.update_cell(k);
            }
            self.activate(k);
            self.touch(k);
            self.wake_neighbors(k);
        }
    }

    fn open_above(&self, x: i32, y: i32, z: i32) -> Option<u32> {
        let az = self.grid.z_above(z);
        if az != 0 && self.in_bounds(x, y, az) && self.grid.is_openspace(x, y, az) && !self.grid.blocks_flow(x, y, az) {
            Some(key(x, y, az))
        } else {
            None
        }
    }

    fn head(&self, k: u32) -> i32 {
        key_z(k) * MAX + self.cell(k).fluidsum
    }

    fn equalize_columns(&mut self) {
        if !self.ubend || !self.ubend_dirty {
            return;
        }
        self.ubend_dirty = false;
        let cells: Vec<u32> = self.wet.iter().copied().collect();
        let mut parent: HashMap<u32, u32> = HashMap::new();
        fn find(parent: &mut HashMap<u32, u32>, k: u32) -> u32 {
            if let std::collections::hash_map::Entry::Vacant(slot) = parent.entry(k) {
                slot.insert(k);
                return k;
            }
            let mut root = k;
            while parent[&root] != root {
                root = parent[&root];
            }
            let mut walk = k;
            while parent[&walk] != root {
                let next = parent[&walk];
                parent.insert(walk, root);
                walk = next;
            }
            root
        }
        fn unite(parent: &mut HashMap<u32, u32>, a: u32, b: u32) {
            let ra = find(parent, a);
            let rb = find(parent, b);
            if ra != rb {
                parent.insert(ra, rb);
            }
        }

        for &k in &cells {
            find(&mut parent, k);
            let (x, y, z) = unkey(k);
            let full = self.cell(k).fluidsum >= MAX;
            if full {
                if let Some(ak) = self.open_above(x, y, z) {
                    if self.wet.contains(&ak) {
                        unite(&mut parent, k, ak);
                    }
                }
            }
            for dir in CARDINALS {
                let (dx, dy) = step(dir);
                let (nx, ny) = (x + dx, y + dy);
                if !self.in_bounds(nx, ny, z)
                    || self.grid.blocks_flow(nx, ny, z)
                    || self.grid.edge_blocked(x, y, z, nx, ny, z)
                {
                    continue;
                }
                let nk = key(nx, ny, z);
                if full && self.wet.contains(&nk) && self.cell(nk).fluidsum >= MAX {
                    unite(&mut parent, k, nk);
                }
            }
        }

        let mut grouped: BTreeMap<u32, Vec<u32>> = BTreeMap::new();
        for &k in &cells {
            let root = find(&mut parent, k);
            grouped.entry(root).or_default().push(k);
        }

        for members in grouped.values() {
            let mut donors: Vec<u32> = Vec::new();
            let mut receivers: Vec<u32> = Vec::new();
            let mut seen: HashSet<u32> = HashSet::new();
            for &k in members {
                let c = self.cell(k);
                if c.is_source || c.basin_level > 0 {
                    continue;
                }
                if c.fluidsum > 0 && c.fluidsum < MAX && seen.insert(k) {
                    receivers.push(k);
                }
            }
            for &k in members {
                let c = self.cell(k);
                if c.is_source || c.basin_level > 0 || c.fluidsum < MAX {
                    continue;
                }
                let (x, y, z) = unkey(k);
                let Some(ak) = self.open_above(x, y, z) else {
                    continue;
                };
                if self.cell(ak).is_source || self.cell(ak).basin_level > 0 {
                    continue;
                }
                if self.cell(ak).fluidsum < MAX && seen.insert(ak) {
                    receivers.push(ak);
                }
            }
            for &k in members {
                let c = self.cell(k);
                if c.is_source || c.basin_level > 0 {
                    continue;
                }
                let (x, y, z) = unkey(k);
                let az = self.grid.z_above(z);
                let is_donor = if c.fluidsum > 0 && c.fluidsum < MAX {
                    let above_wet = az != 0 && self.in_bounds(x, y, az) && self.cell(key(x, y, az)).fluidsum > 0;
                    !above_wet
                } else if c.fluidsum >= MAX {
                    match self.open_above(x, y, z) {
                        Some(ak) => self.cell(ak).fluidsum == 0,
                        None => false,
                    }
                } else {
                    false
                };
                if is_donor {
                    donors.push(k);
                }
            }
            if donors.is_empty() || receivers.is_empty() {
                continue;
            }

            donors.sort_by(|a, b| self.head(*b).cmp(&self.head(*a)).then(a.cmp(b)));
            receivers.sort_by(|a, b| self.head(*a).cmp(&self.head(*b)).then(a.cmp(b)));

            let mut budget = self.ubend_rate;
            let (mut di, mut ri) = (0usize, 0usize);
            while di < donors.len() && ri < receivers.len() && budget > 0 {
                let (dk, rk) = (donors[di], receivers[ri]);
                if dk == rk {
                    ri += 1;
                    continue;
                }
                let (hd, hr) = (self.head(dk), self.head(rk));
                if hd <= hr + UBEND_EPSILON {
                    break;
                }
                let d_sum = self.cell(dk).fluidsum;
                let r = self.cell(rk);
                let r_room = MAX - (r.fluidsum + r.buf_sum);
                let k = budget.min((hd - hr) / 2).min(d_sum).min(r_room);
                if k <= 0 {
                    if d_sum <= 0 {
                        di += 1;
                        continue;
                    }
                    if r.fluidsum + r.buf_sum >= MAX {
                        ri += 1;
                        continue;
                    }
                    break;
                }

                let mut transferred = 0;
                let mut next = self.cell(dk).mix.next_with_vol(0);
                while let Some(m) = next {
                    next = self.cell(dk).mix.next_with_vol(m);
                    let amt = self.cell(dk).mix.vol(m) as i32;
                    if amt <= 0 {
                        continue;
                    }
                    let t = ((k * amt) / d_sum).min(amt);
                    if t > 0 {
                        transferred += self.move_committed(dk, rk, m, t);
                    }
                }
                let mut remainder = k - transferred;
                let mut next = self.cell(dk).mix.next_with_vol(0);
                while let Some(m) = next {
                    next = self.cell(dk).mix.next_with_vol(m);
                    if remainder <= 0 {
                        break;
                    }
                    let left = self.cell(dk).mix.vol(m) as i32;
                    if left <= 0 {
                        continue;
                    }
                    let take = remainder.min(left);
                    remainder -= self.move_committed(dk, rk, m, take);
                }
                self.recompute_sum(dk);
                self.recompute_sum(rk);
                self.cell_mut(dk).moved = true;
                self.cell_mut(rk).moved = true;
                self.touch(dk);
                self.touch(rk);
                self.activate(dk);
                self.activate(rk);
                self.wake_neighbors(dk);

                budget -= k;
                if self.cell(dk).fluidsum <= 0 {
                    di += 1;
                }
                let r = self.cell(rk);
                if r.fluidsum + r.buf_sum >= MAX {
                    ri += 1;
                }
            }
        }
    }

    fn has_liquid(&self, k: u32) -> bool {
        self.cell(k).fluidsum >= 1
    }

    fn update_pools(&mut self, order: &[u32]) {
        for &k in order {
            let c = self.cell(k);
            if !(c.moved || c.fluidsum >= 1) {
                continue;
            }
            let has = self.has_liquid(k);
            let tracked = self.wet.contains(&k);
            if !has && tracked {
                self.wet.remove(&k);
                self.ubend_dirty = true;
            }
            if has && !tracked {
                self.wet.insert(k);
                self.ubend_dirty = true;
            }
        }
        let newly = std::mem::take(&mut self.newly_sleeping);
        let sleeping: Vec<u32> = if self.evap_threshold > 0 {
            self.sleeping.iter().copied().collect()
        } else {
            let mut keys: Vec<u32> = newly.into_iter().filter(|k| self.sleeping.contains(k)).collect();
            keys.sort_unstable();
            keys.dedup();
            keys
        };
        let mut to_evaporate: Vec<u32> = Vec::new();
        for k in sleeping {
            if self.evap_threshold > 0 {
                let c = self.cell(k);
                if !c.is_source && c.fluidsum > 0 && c.fluidsum < self.evap_threshold {
                    to_evaporate.push(k);
                }
            }
            if self.has_liquid(k) && !self.wet.contains(&k) {
                self.wet.insert(k);
                self.ubend_dirty = true;
            }
        }
        for k in to_evaporate {
            self.evaporate(k);
        }
    }

    fn cleanup_inactive(&mut self) {
        let to_remove: Vec<u32> = self
            .active
            .iter()
            .copied()
            .filter(|&k| {
                let c = self.cell(k);
                let (x, y, z) = unkey(k);
                let open = self.grid.is_openspace(x, y, z) || self.grid.is_breached(x, y, z);
                let keep = (open && c.fluidsum > 0) || (!open && (c.moved || c.buf_sum > 1));
                !keep
            })
            .collect();
        for k in to_remove {
            self.cell_mut(k).moved = false;
            self.active.remove(&k);
            if self.cell(k).fluidsum > 0 {
                self.sleeping.insert(k);
                self.newly_sleeping.push(k);
                if self.vis_regions {
                    self.vis_region_seeds.push(k);
                }
            }
        }
        let dry: Vec<u32> = self.wet.iter().copied().filter(|&k| !self.has_liquid(k)).collect();
        for k in dry {
            self.wet.remove(&k);
            self.ubend_dirty = true;
        }
    }

    fn clear_vis_regions(&mut self) {
        for k in self.vis_sent.keys().copied().collect::<Vec<u32>>() {
            self.band_pending.entry(k).or_insert(0);
        }
        self.vis_region_of.clear();
        self.vis_region_members.clear();
        self.vis_region_depth.clear();
        self.vis_region_seeds.clear();
        self.vis_region_dissolve.clear();
    }

    fn vis_override(&self, k: u32) -> Option<i32> {
        self.vis_region_of.get(&k).and_then(|r| self.vis_region_depth.get(r).copied())
    }

    fn vis_region_eligible(&self, k: u32) -> bool {
        self.sleeping.contains(&k) && self.cell(k).fluidsum > 0 && !self.is_basin(k)
    }

    /// Gives connected settled cells one visual depth
    fn refresh_vis_regions(&mut self) {
        if !self.vis_regions {
            return;
        }
        for &k in self.active.iter().chain(self.touched.iter()) {
            if let Some(&r) = self.vis_region_of.get(&k) {
                self.vis_region_dissolve.push(r);
            }
        }
        if !self.tick_count.is_multiple_of(VIS_REGION_INTERVAL) {
            return;
        }
        let mut dissolve = std::mem::take(&mut self.vis_region_dissolve);
        dissolve.sort_unstable();
        dissolve.dedup();
        let mut seeds = std::mem::take(&mut self.vis_region_seeds);
        for r in dissolve {
            if let Some(members) = self.vis_region_members.remove(&r) {
                self.vis_region_depth.remove(&r);
                for m in members {
                    self.vis_region_of.remove(&m);
                    self.band_pending.entry(m).or_insert(0);
                    seeds.push(m);
                }
            }
        }
        let mut stack: Vec<u32> = Vec::new();
        for seed in seeds {
            if self.vis_region_of.contains_key(&seed) || !self.vis_region_eligible(seed) {
                continue;
            }
            let id = self.vis_region_next;
            self.vis_region_next = self.vis_region_next.wrapping_add(1);
            let mut members: Vec<u32> = Vec::new();
            let mut sum: i64 = 0;
            self.vis_region_of.insert(seed, id);
            stack.push(seed);
            while let Some(k) = stack.pop() {
                members.push(k);
                sum += self.cell(k).fluidsum as i64;
                let (x, y, z) = unkey(k);
                for dir in CARDINALS {
                    let (dx, dy) = step(dir);
                    let (nx, ny) = (x + dx, y + dy);
                    if !self.in_bounds(nx, ny, z) || self.grid.blocks_flow(nx, ny, z) || self.grid.edge_blocked(x, y, z, nx, ny, z) {
                        continue;
                    }
                    let nk = key(nx, ny, z);
                    match self.vis_region_of.get(&nk).copied() {
                        Some(other) if other == id => {}
                        Some(other) => {
                            if let Some(absorbed) = self.vis_region_members.remove(&other) {
                                self.vis_region_depth.remove(&other);
                                for m in absorbed {
                                    self.vis_region_of.insert(m, id);
                                    stack.push(m);
                                }
                            }
                        }
                        None => {
                            if self.vis_region_eligible(nk) {
                                self.vis_region_of.insert(nk, id);
                                stack.push(nk);
                            }
                        }
                    }
                }
            }
            if members.len() < 2 {
                self.vis_region_of.remove(&seed);
                continue;
            }
            let depth = ((sum as f64) / (members.len() as f64)).round() as i32;
            for &m in &members {
                self.band_pending.entry(m).or_insert(0);
            }
            self.vis_region_members.insert(id, members);
            self.vis_region_depth.insert(id, depth);
        }
    }

    fn update_vis_bands(&mut self, bands: &mut Vec<f32>) {
        for &k in &self.touched {
            self.band_pending.entry(k).or_insert(0);
        }
        let mut budget = if self.max_deltas > 0 { self.max_deltas } else { -1 };
        let pending: Vec<u32> = self.band_pending.keys().copied().collect();
        for k in pending {
            if budget == 0 {
                break;
            }
            let over = if self.vis_regions { self.vis_override(k) } else { None };
            let c = self.cell(k);
            let live = self.band_for(over.unwrap_or(c.fluidsum));
            let (mut dom, mut dom_amt) = (0usize, 0i32);
            if live > 0 {
                for (m, amt, _) in c.mix.entries() {
                    if amt as i32 > dom_amt {
                        dom_amt = amt as i32;
                        dom = m;
                    }
                }
            }
            let (vis_band, vis_mat) = (c.vis_band as i32, c.vis_mat as usize);
            let rgb = self.blend_rgb(c);
            let sent = self.vis_sent.get(&k).copied().unwrap_or(-1);
            let wanted = over.unwrap_or(-1);
            let shown = if sent >= 0 { sent } else { c.fluidsum };
            let display = over.unwrap_or(c.fluidsum);
            let alike = self.vis_floor > 0 && self.display_class(shown) == self.display_class(display);
            if live == vis_band && dom == vis_mat && (sent == wanted || alike) {
                if sent != wanted {
                    self.vis_stale.insert(k);
                }
                self.band_pending.remove(&k);
                continue;
            }
            let snap = (vis_band == 0 && live > 0) || (!alike && self.vis_stale.contains(&k));
            if !snap {
                let held = self.band_pending.get_mut(&k).expect("pending band");
                *held += 1;
                if (*held as i32) < self.vis_hold_ticks {
                    continue;
                }
            }
            let c = self.cell_mut(k);
            c.vis_band = live as u8;
            c.vis_mat = dom as u16;
            bands.extend_from_slice(&[
                key_x(k) as f32,
                key_y(k) as f32,
                key_z(k) as f32,
                live as f32,
                dom as f32,
                rgb as f32,
            ]);
            self.vis_stale.remove(&k);
            if self.vis_regions {
                bands.push(wanted as f32);
                if wanted >= 0 {
                    self.vis_sent.insert(k, wanted);
                } else {
                    self.vis_sent.remove(&k);
                }
            }
            if budget > 0 {
                budget -= 1;
            }
            self.band_pending.remove(&k);
        }
    }

    fn report_class(&self, sum: i32) -> usize {
        self.report_edges.partition_point(|edge| edge.0 <= sum)
    }

    fn edges_between(&self, low: i32, high: i32) -> &[(i32, u32)] {
        let from = self.report_edges.partition_point(|edge| edge.0 <= low);
        let to = self.report_edges.partition_point(|edge| edge.0 <= high);
        &self.report_edges[from..to.max(from)]
    }

    fn soft_crossed(&self, last: i32, sum: i32) -> bool {
        let (low, high) = if sum > last {
            (last, sum - self.soft_margin)
        } else {
            (sum + self.soft_margin, last)
        };
        self.edges_between(low, high).iter().any(|edge| edge.1 == SOFT_KIND)
    }

    fn crossing(&self, k: u32, soft_due: bool) -> Option<u32> {
        let last = self.last_reported.get(&k).copied().unwrap_or(0);
        let sum = self.cell(k).fluidsum;
        if sum == last {
            return None;
        }
        if self.report_edges.is_empty() {
            return Some(0);
        }
        let mut kinds = 0;
        let mut hard = false;
        for edge in self.edges_between(last.min(sum), last.max(sum)) {
            kinds |= edge.1;
            hard |= edge.1 != SOFT_KIND;
        }
        (hard || (soft_due && self.soft_crossed(last, sum))).then_some(kinds)
    }

    fn hold_soft(&mut self, k: u32) {
        let last = self.last_reported.get(&k).copied().unwrap_or(0);
        if self.soft_crossed(last, self.cell(k).fluidsum) && self.soft_holding.insert(k) {
            self.soft_held
                .push_back((self.tick_count.wrapping_add(self.soft_hold as u32), k));
        }
    }

    fn display_class(&self, depth: i32) -> usize {
        if depth <= self.vis_floor {
            0
        } else {
            self.report_class(depth)
        }
    }

    fn add_report_edge(&mut self, packed: i32) {
        let (depth, kinds) = (packed & 0xFF, (packed >> 8) as u32);
        match self.report_edges.binary_search_by_key(&depth, |edge| edge.0) {
            Ok(at) => {
                let before = self.report_edges[at].1;
                self.report_edges[at].1 |= kinds;
                if before != SOFT_KIND || self.report_edges[at].1 == SOFT_KIND {
                    return;
                }
            }
            Err(at) => {
                self.report_edges.insert(at, (depth, kinds));
                if kinds == SOFT_KIND {
                    return;
                }
            }
        }
        let known: Vec<u32> = self.last_reported.keys().copied().chain(self.wet.iter().copied()).collect();
        for k in known {
            if self.crossing(k, false).is_some() {
                self.queue_report(k);
            }
            if self.vis_sent.contains_key(&k) {
                self.band_pending.entry(k).or_insert(0);
            }
        }
    }

    fn queue_report(&mut self, k: u32) {
        if self.report_queued.insert(k) {
            self.report_queue.push_back(k);
        }
    }

    pub fn held_count(&self) -> usize {
        self.soft_held.len()
    }

    pub fn display_depth(&self, x: i32, y: i32, z: i32) -> i32 {
        if !self.in_bounds(x, y, z) {
            return 0;
        }
        let k = key(x, y, z);
        self.vis_override(k).unwrap_or(self.cell(k).fluidsum)
    }

    pub fn tick(&mut self, out: &mut Vec<f32>) {
        self.touched = std::mem::take(&mut self.edited);
        self.falls.clear();

        let order: Vec<u32> = self.active.iter().copied().collect();
        let mut reset: Vec<u32> = Vec::new();
        for &k in &order {
            self.sleeping.remove(&k);
            if self.cell(k).moved {
                reset.push(k);
            }
        }

        for &k in &order {
            self.update_cell(k);
        }

        let committed: Vec<u32> = self.active.iter().copied().collect();
        self.commit_buffers(&committed);

        let mut events: Vec<f32> = Vec::new();
        let pressure_order: Vec<u32> = self.active.iter().copied().collect();
        self.process_pressure(&pressure_order, &mut events);
        self.process_sources();
        self.process_seeps();
        self.process_sinks();
        self.process_basins();
        self.equalize_columns();

        let pool_order: Vec<u32> = self.active.iter().copied().collect();
        self.update_pools(&pool_order);
        for k in reset {
            self.cell_mut(k).moved = false;
        }
        self.tick_count = self.tick_count.wrapping_add(1);
        if self.tick_count.is_multiple_of(CLEANUP_INTERVAL) {
            self.cleanup_inactive();
        }

        let emit: Vec<u32> = self.touched.iter().copied().collect();
        for k in emit {
            if self.report_forced.contains(&k) || self.crossing(k, self.soft_hold == 0).is_some() {
                self.queue_report(k);
            } else if self.soft_hold > 0 {
                self.hold_soft(k);
            }
        }
        while let Some(&(due, k)) = self.soft_held.front() {
            if self.tick_count.wrapping_sub(due) >= 1 << 31 {
                break;
            }
            self.soft_held.pop_front();
            self.soft_holding.remove(&k);
            if self.crossing(k, true).is_some() {
                self.soft_due.insert(k);
                self.queue_report(k);
            }
        }
        let wide = !self.report_edges.is_empty();
        let mut reported: Vec<f32> = Vec::new();
        let mut budget = if self.max_deltas > 0 { self.max_deltas } else { -1 };
        while budget != 0 {
            let Some(k) = self.report_queue.pop_front() else {
                break;
            };
            self.report_queued.remove(&k);
            let forced = self.report_forced.remove(&k);
            let due = self.soft_due.remove(&k) || self.soft_hold == 0;
            let kinds = match self.crossing(k, due) {
                _ if forced => ALL_KINDS,
                Some(kinds) => kinds,
                None => continue,
            };
            if budget > 0 {
                budget -= 1;
            }
            let sum = self.cell(k).fluidsum;
            if sum == 0 {
                self.last_reported.remove(&k);
            } else {
                self.last_reported.insert(k, sum);
            }
            reported.extend_from_slice(&[key_x(k) as f32, key_y(k) as f32, key_z(k) as f32, sum as f32]);
            if wide {
                reported.push(kinds as f32);
            }
        }
        self.refresh_vis_regions();
        let mut bands: Vec<f32> = Vec::new();
        self.update_vis_bands(&mut bands);

        out.push((reported.len() / if wide { 5 } else { 4 }) as f32);
        out.extend_from_slice(&reported);
        out.push((events.len() / 7) as f32);
        out.extend_from_slice(&events);
        out.push((self.falls.len() / 4) as f32);
        out.extend_from_slice(&self.falls);
        out.push((bands.len() / if self.vis_regions { 7 } else { 6 }) as f32);
        out.extend_from_slice(&bands);
    }

    pub fn total(&self, x: i32, y: i32, z: i32) -> i32 {
        if !self.ready() || !self.in_bounds(x, y, z) {
            return 0;
        }
        self.cell(key(x, y, z)).fluidsum
    }

    pub fn amount(&self, x: i32, y: i32, z: i32, mat: usize) -> i32 {
        if !self.ready() || !self.in_bounds(x, y, z) || mat == 0 {
            return 0;
        }
        self.cell(key(x, y, z)).mix.available(mat).max(0)
    }

    pub fn types_at(&self, x: i32, y: i32, z: i32, out: &mut Vec<f32>) {
        out.clear();
        if !self.ready() || !self.in_bounds(x, y, z) {
            return;
        }
        let c = self.cell(key(x, y, z));
        for (m, amt, buf) in c.mix.entries() {
            let amt = amt as i32 + (buf as i32).min(0);
            if amt > 0 {
                out.push(m as f32);
                out.push(amt as f32);
            }
        }
    }

    pub fn pool_cells(&self, x: i32, y: i32, z: i32, out: &mut Vec<f32>) {
        out.clear();
        if !self.ready() || !self.in_bounds(x, y, z) {
            return;
        }
        let k = key(x, y, z);
        if !self.wet.contains(&k) || !self.has_liquid(k) {
            out.extend_from_slice(&[x as f32, y as f32, z as f32]);
            return;
        }
        let mut members = Vec::new();
        self.pool_members(k, &mut members);
        for member in members {
            out.extend_from_slice(&[key_x(member) as f32, key_y(member) as f32, key_z(member) as f32]);
        }
    }

    pub fn pool_stats(&self, x: i32, y: i32, z: i32) -> [f32; 3] {
        let mut out = [1.0, 0.0, 0.0];
        if !self.ready() || !self.in_bounds(x, y, z) {
            return out;
        }
        let k = key(x, y, z);
        if !self.wet.contains(&k) || !self.has_liquid(k) {
            let sum = self.cell(k).fluidsum as f32;
            out[1] = sum;
            out[2] = sum;
            return out;
        }
        let mut members = Vec::new();
        self.pool_members(k, &mut members);
        let count = members.len().max(1) as i64;
        let sum: i64 = members.iter().map(|&member| self.cell(member).fluidsum as i64).sum();
        out[0] = count as f32;
        out[1] = sum as f32 / count as f32;
        out[2] = sum as f32;
        out
    }

    pub fn pools(&self, limit: usize, out: &mut Vec<f32>) {
        out.clear();
        if !self.ready() {
            out.push(0.0);
            return;
        }
        let mut grouped: HashSet<u32> = HashSet::new();
        let mut members = Vec::new();
        let mut rows: Vec<(u32, i64, i64)> = Vec::new();
        for &k in &self.wet {
            if !self.has_liquid(k) || grouped.contains(&k) {
                continue;
            }
            self.pool_members(k, &mut members);
            let sum: i64 = members.iter().map(|&member| self.cell(member).fluidsum as i64).sum();
            grouped.extend(members.iter().copied());
            rows.push((members[0], members.len() as i64, sum));
        }
        rows.sort_by(|a, b| b.2.cmp(&a.2).then(a.0.cmp(&b.0)));
        out.push(rows.len() as f32);
        for (first, count, sum) in rows.into_iter().take(limit) {
            out.extend_from_slice(&[
                key_x(first) as f32,
                key_y(first) as f32,
                key_z(first) as f32,
                count as f32,
                sum as f32,
            ]);
        }
    }

    pub fn is_idle(&self) -> bool {
        self.active.is_empty()
            && self.soft_held.is_empty()
            && !self.seeps_open
            && self.edited.is_empty()
            && self.report_queue.is_empty()
            && self.band_pending.is_empty()
            && (!self.ubend || !self.ubend_dirty)
            && self.vis_region_seeds.is_empty()
            && self.vis_region_dissolve.is_empty()
    }

    pub fn total_mass(&self) -> i64 {
        self.cells.iter().map(|c| c.mix.mass()).sum()
    }
}

#[cfg(feature = "parity")]
#[path = "parity.rs"]
mod parity;
