use std::collections::{HashMap, VecDeque};
use std::hash::{BuildHasherDefault, Hasher};

use super::tuning::Tuning;
use crate::liquid::engine::{key, key_x, key_y, key_z};
use crate::liquid::grid;

pub const MAX_LEVEL: i32 = 3;
pub const EMBERS: i32 = -1;
pub const EXPOSED: u8 = 0x01;
pub const BLOCKS: u8 = grid::BLOCKS;
pub const OPENSPACE: u8 = grid::OPENSPACE;
const TERRAIN: u8 = BLOCKS | OPENSPACE;
const TURF_FLAGS: u8 = EXPOSED | TERRAIN;
const HAS_OBJECTS: u8 = 0x02;
pub(super) const IN_SMOKE: u8 = 0x04;
const IN_FIRE: u8 = 0x08;
const LEVEL_QUEUED: u8 = 0x40;
pub(super) const SMOKE_QUEUED: u8 = 0x80;

pub const OP_IGNITE: i32 = 1;
pub const OP_EXTINGUISH: i32 = 2;
pub const OP_SET_FUEL: i32 = 3;
pub const OP_SET_SPREAD: i32 = 4;
pub const OP_SET_EXPOSED: i32 = 5;
pub const OP_MIN_FUEL: i32 = 7;
pub const OP_SET_TERRAIN: i32 = 8;

pub const DENSE: usize = 0;
pub const LIGHT: usize = 1;
pub const VOLATILE: usize = 2;
pub const GREASY: usize = 3;
pub const QUALITIES: usize = 4;
pub const SURVEY_ROW: usize = 3 + QUALITIES;

const UNIT: f32 = 64.0;
const MAX_OBJECT_FUEL: f32 = 4000.0;
const UNSENT: i8 = i8::MIN;
const SWEEP_TICKS: u32 = 64;
const DEFAULT_SEED: u32 = 0x9E37_79B9;

const AROUND: [(i32, i32); 8] = [(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1)];

#[derive(Default)]
struct KeyHasher(u64);

impl Hasher for KeyHasher {
    fn finish(&self) -> u64 {
        self.0
    }

    fn write(&mut self, bytes: &[u8]) {
        for b in bytes {
            self.write_u32(*b as u32);
        }
    }

    fn write_u32(&mut self, v: u32) {
        let mixed = (self.0 ^ v as u64).wrapping_mul(0x9E37_79B9_7F4A_7C15);
        self.0 = mixed ^ (mixed >> 32);
    }
}

type KeyMap<T> = HashMap<u32, T, BuildHasherDefault<KeyHasher>>;

#[derive(Clone, Copy, Default)]
pub(super) struct Cell {
    fuel: u16,
    pub(super) smoke: u16,
    level: i8,
    sent_level: i8,
    pub(super) band: u8,
    pub(super) sent_band: u8,
    spread: u8,
    pub(super) flags: u8,
}

#[derive(Clone, Default)]
struct Pile {
    objects: [i32; QUALITIES],
    eaten: [i32; QUALITIES],
    slick: i32,
    ash: i32,
    embers: i32,
    ember_fuel: i32,
    surveyed: Option<u32>,
    touched: u32,
    queued: bool,
    fresh: bool,
}

impl Pile {
    fn fuel(&self) -> i32 {
        self.objects.iter().sum::<i32>() + self.slick
    }
}

pub struct CellView {
    pub level: i32,
    pub fuel: i32,
    pub band: i32,
    pub smoke: i32,
}

fn fixed(units: f32) -> i32 {
    (units * UNIT).round() as i32
}

pub struct FireEngine {
    w: i32,
    h: i32,
    zn: i32,
    pub(super) planes: Vec<Vec<Cell>>,
    links: Vec<(i32, i32)>,
    piles: KeyMap<Pile>,
    pub(super) tuning: Tuning,
    active: Vec<u32>,
    pub(super) smoky: Vec<u32>,
    pub(super) flows: Vec<(u32, i32)>,
    pub(super) touched: Vec<u32>,
    touched_planes: Vec<i32>,
    level_queue: VecDeque<u32>,
    burnt_queue: VecDeque<u32>,
    pub(super) smoke_queue: VecDeque<u32>,
    survey_queue: VecDeque<u32>,
    burning: usize,
    burnt_count: i64,
    clock: u32,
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
            links: vec![(0, 0); zn as usize],
            piles: KeyMap::default(),
            tuning: Tuning::default(),
            active: Vec::new(),
            smoky: Vec::new(),
            flows: Vec::new(),
            touched: Vec::new(),
            touched_planes: Vec::new(),
            level_queue: VecDeque::new(),
            burnt_queue: VecDeque::new(),
            smoke_queue: VecDeque::new(),
            survey_queue: VecDeque::new(),
            burning: 0,
            burnt_count: 0,
            clock: 0,
            rng: DEFAULT_SEED,
        })
    }

    pub fn grow_z(&mut self, zn: i32) -> bool {
        if zn < self.zn || zn > 0x7F {
            return false;
        }
        self.planes.resize(zn as usize, vec![Cell::default(); (self.w * self.h) as usize]);
        self.links.resize(zn as usize, (0, 0));
        self.zn = zn;
        true
    }

    pub fn set_z_link(&mut self, z: i32, above: i32, below: i32) -> bool {
        if z < 1 || z > self.zn || !(0..=self.zn).contains(&above) || !(0..=self.zn).contains(&below) {
            return false;
        }
        self.links[(z - 1) as usize] = (above, below);
        true
    }

    pub fn size(&self) -> (i32, i32, i32) {
        (self.w, self.h, self.zn)
    }

    fn in_bounds(&self, x: i32, y: i32, z: i32) -> bool {
        x >= 1 && x <= self.w && y >= 1 && y <= self.h && z >= 1 && z <= self.zn
    }

    pub(super) fn index(&self, k: u32) -> (usize, usize) {
        ((key_z(k) - 1) as usize, ((key_y(k) - 1) * self.w + (key_x(k) - 1)) as usize)
    }

    pub(super) fn at(&self, k: u32) -> &Cell {
        let (p, i) = self.index(k);
        &self.planes[p][i]
    }

    pub(super) fn at_mut(&mut self, k: u32) -> &mut Cell {
        let (p, i) = self.index(k);
        &mut self.planes[p][i]
    }

    pub(super) fn beside(&self, k: u32, dx: i32, dy: i32) -> Option<u32> {
        let (x, y, z) = (key_x(k) + dx, key_y(k) + dy, key_z(k));
        self.in_bounds(x, y, z).then(|| key(x, y, z))
    }

    pub(super) fn above(&self, k: u32) -> Option<u32> {
        let z = self.links[(key_z(k) - 1) as usize].0;
        (z > 0).then(|| key(key_x(k), key_y(k), z))
    }

    fn below(&self, k: u32) -> Option<u32> {
        let z = self.links[(key_z(k) - 1) as usize].1;
        (z > 0).then(|| key(key_x(k), key_y(k), z))
    }

    pub(super) fn blocked(&self, k: u32) -> bool {
        self.at(k).flags & BLOCKS != 0
    }

    fn open(&self, k: u32) -> bool {
        self.at(k).flags & OPENSPACE != 0
    }

    fn corner_closed(&self, k: u32, dx: i32, dy: i32) -> bool {
        dx != 0
            && dy != 0
            && self.beside(k, dx, 0).is_some_and(|n| self.blocked(n))
            && self.beside(k, 0, dy).is_some_and(|n| self.blocked(n))
    }

    fn rand(&mut self) -> u32 {
        self.rng ^= self.rng << 13;
        self.rng ^= self.rng >> 17;
        self.rng ^= self.rng << 5;
        self.rng
    }

    fn chance(&mut self, p: f32) -> bool {
        p > 0.0 && (p >= 1.0 || ((self.rand() >> 8) as f32) < p * 16_777_216.0)
    }

    fn pile(&mut self, k: u32) -> &mut Pile {
        let clock = self.clock;
        let pile = self.piles.entry(k).or_default();
        pile.touched = clock;
        pile
    }

    fn total_fuel(&self, k: u32) -> i32 {
        let cell = self.at(k);
        let piled = if cell.flags & HAS_OBJECTS != 0 {
            self.piles.get(&k).map_or(0, Pile::fuel)
        } else {
            0
        };
        cell.fuel as i32 + piled
    }

    fn mark_objects(&mut self, k: u32) {
        let any = self.piles.get(&k).is_some_and(|p| p.fuel() > 0);
        let cell = self.at_mut(k);
        if any {
            cell.flags |= HAS_OBJECTS;
        } else {
            cell.flags &= !HAS_OBJECTS;
        }
        self.touched.push(k);
    }

    fn turf_quality(&self, cell: &Cell) -> usize {
        if cell.spread as f32 >= self.tuning.light_turf_spread {
            LIGHT
        } else {
            DENSE
        }
    }

    fn load(&self, k: u32) -> (f32, f32) {
        let t = &self.tuning;
        let heats = [t.heat_dense, t.heat_light, t.heat_volatile, t.heat_greasy];
        let cell = self.at(k);
        let mut load = 0.0;
        let mut hottest: f32 = 0.0;
        let mut add = |amount: i32, heat: f32| {
            if amount > 0 {
                load += amount as f32 / UNIT * heat;
                hottest = hottest.max(heat);
            }
        };
        add(cell.fuel as i32, heats[self.turf_quality(cell)]);
        if cell.flags & HAS_OBJECTS != 0 {
            if let Some(pile) = self.piles.get(&k) {
                for (amount, heat) in pile.objects.iter().zip(heats) {
                    add(*amount, heat);
                }
                add(pile.slick, heats[VOLATILE]);
            }
        }
        (load, hottest)
    }

    fn ease(&self, k: u32) -> f32 {
        let cell = self.at(k);
        let mut ease: f32 = if cell.fuel > 0 { cell.spread as f32 } else { 0.0 };
        if cell.flags & HAS_OBJECTS != 0 {
            if let Some(pile) = self.piles.get(&k) {
                let t = &self.tuning;
                let eases = [t.ease_dense, t.ease_light, t.ease_volatile, t.ease_greasy];
                for (amount, each) in pile.objects.iter().zip(eases) {
                    if *amount > 0 {
                        ease = ease.max(each);
                    }
                }
                if pile.slick > 0 {
                    ease = ease.max(t.ease_volatile);
                }
            }
        }
        ease
    }

    fn set_level(&mut self, k: u32, level: i32) {
        let cell = self.at_mut(k);
        let was = cell.level as i32;
        cell.level = level as i8;
        let joins = level != 0 && cell.flags & IN_FIRE == 0;
        if joins {
            cell.flags |= IN_FIRE;
        }
        let queues = cell.sent_level != cell.level && cell.flags & LEVEL_QUEUED == 0;
        if queues {
            cell.flags |= LEVEL_QUEUED;
        }
        if joins {
            self.active.push(k);
        }
        if queues {
            self.level_queue.push_back(k);
        }
        self.burning = self.burning + (level > 0) as usize - (was > 0) as usize;
        self.touched.push(k);
        if level > 0 && was <= 0 {
            let pile = self.pile(k);
            pile.ash = 0;
            pile.fresh = true;
        } else if level <= 0 && was > 0 && self.piles.get(&k).is_some_and(|p| p.eaten.iter().any(|e| *e > 0)) {
            self.request_survey(k);
        }
    }

    fn request_survey(&mut self, k: u32) {
        let pile = self.pile(k);
        if !pile.queued {
            pile.queued = true;
            self.survey_queue.push_back(k);
        }
    }

    fn survey_age(&self, k: u32) -> f32 {
        match self.piles.get(&k).and_then(|p| p.surveyed) {
            Some(at) => self.clock.wrapping_sub(at) as f32,
            None => f32::INFINITY,
        }
    }

    fn request_front(&mut self, k: u32) {
        if self.open(k) {
            return;
        }
        if self.survey_age(k) >= self.tuning.survey_front {
            self.request_survey(k);
        } else {
            self.pile(k);
        }
    }

    pub fn load_plane(&mut self, z: i32, values: &[f32]) -> Result<(), String> {
        if z < 1 || z > self.zn {
            return Err(format!("z {z} out of bounds"));
        }
        if values.len() != (self.w * self.h) as usize {
            return Err(format!("plane length {} expected {}", values.len(), self.w * self.h));
        }
        for (cell, &v) in self.planes[(z - 1) as usize].iter_mut().zip(values) {
            let packed = v as u32;
            cell.fuel = fixed((packed & 0xFF) as f32) as u16;
            cell.spread = ((packed >> 8) & 0xFF).min(100) as u8;
            cell.flags = (cell.flags & !TURF_FLAGS) | (((packed >> 16) & 0xFF) as u8 & TURF_FLAGS);
        }
        self.touched_planes.push(z);
        Ok(())
    }

    pub fn apply_edits(&mut self, flat: &[f32]) -> usize {
        let mut applied = 0;
        for chunk in flat.as_chunks::<5>().0 {
            let (x, y, z) = (chunk[1] as i32, chunk[2] as i32, chunk[3] as i32);
            if self.in_bounds(x, y, z) {
                applied += self.apply_edit(chunk[0] as i32, key(x, y, z), chunk[4] as i32) as usize;
            }
        }
        applied
    }

    fn apply_edit(&mut self, op: i32, k: u32, a: i32) -> bool {
        match op {
            OP_IGNITE => {
                let level = (if a <= 0 { 1 } else { a }).clamp(1, MAX_LEVEL);
                if self.total_fuel(k) <= 0 || self.at(k).level as i32 >= level {
                    return false;
                }
                self.at_mut(k).sent_level = UNSENT;
                self.set_level(k, level);
            }
            OP_EXTINGUISH => {
                if self.at(k).level != 0 {
                    self.set_level(k, 0);
                }
            }
            OP_SET_FUEL if (0..=255).contains(&a) => {
                let cell = self.at_mut(k);
                cell.fuel = fixed(a as f32) as u16;
                let level = cell.level as i32;
                if level != 0 {
                    cell.sent_level = UNSENT;
                    self.set_level(k, level);
                }
                self.touched.push(k);
            }
            OP_SET_SPREAD if (0..=100).contains(&a) => self.at_mut(k).spread = a as u8,
            OP_SET_EXPOSED => {
                let cell = self.at_mut(k);
                cell.flags = if a != 0 { cell.flags | EXPOSED } else { cell.flags & !EXPOSED };
            }
            OP_MIN_FUEL if (1..=255).contains(&a) => {
                let other = self.at(k).fuel as i32 + self.piles.get(&k).map_or(0, |p| p.fuel() - p.slick);
                let wanted = fixed(a as f32) - other;
                if wanted > 0 {
                    let pile = self.pile(k);
                    pile.slick = pile.slick.max(wanted);
                    self.mark_objects(k);
                }
            }
            OP_SET_TERRAIN => {
                let cell = self.at_mut(k);
                cell.flags = (cell.flags & !TERRAIN) | (a as u8 & TERRAIN);
                if cell.flags & OPENSPACE != 0 {
                    self.fall_through(k);
                }
            }
            _ => return false,
        }
        true
    }

    fn fall_through(&mut self, k: u32) {
        let level = self.at(k).level;
        if level == 0 {
            return;
        }
        self.set_level(k, 0);
        let Some(below) = self.below(k).filter(|_| level > 0) else { return };
        self.request_front(below);
        if self.at(below).level <= 0 && self.total_fuel(below) > 0 {
            self.set_level(below, 1);
        }
    }

    pub fn apply_surveys(&mut self, flat: &[f32]) -> usize {
        let mut applied = 0;
        let clock = self.clock;
        for row in flat.as_chunks::<SURVEY_ROW>().0 {
            let (x, y, z) = (row[0] as i32, row[1] as i32, row[2] as i32);
            if !self.in_bounds(x, y, z) {
                continue;
            }
            let k = key(x, y, z);
            let pile = self.pile(k);
            for (q, amount) in row[3..].iter().enumerate() {
                pile.objects[q] = (fixed(amount.clamp(0.0, MAX_OBJECT_FUEL)) - pile.eaten[q]).max(0);
            }
            pile.surveyed = Some(clock);
            self.mark_objects(k);
            applied += 1;
        }
        applied
    }

    pub fn set_config(&mut self, name: &str, value: f32) -> bool {
        if name == "seed" {
            let s = value as i64 as u32;
            self.rng = if s != 0 { s } else { DEFAULT_SEED };
            return true;
        }
        self.tuning.set(name, value)
    }

    pub fn accepts_config(name: &str, value: f32) -> bool {
        name == "seed" || Tuning::accepts(name, value)
    }

    pub fn step(&mut self, dousing: impl Fn(i32, i32, i32) -> i32) {
        self.clock = self.clock.wrapping_add(1);
        for i in 0..self.active.len() {
            self.burn(self.active[i], &dousing);
        }
        let mut active = std::mem::take(&mut self.active);
        active.retain(|&k| {
            let cell = self.at_mut(k);
            if cell.level == 0 {
                cell.flags &= !IN_FIRE;
            }
            cell.level != 0
        });
        self.active = active;
        self.drift_smoke();
        if self.clock.is_multiple_of(SWEEP_TICKS) {
            self.sweep_piles();
        }
    }

    fn sweep_piles(&mut self) {
        let keep = (self.tuning.survey_front * 2.0) as u32;
        let mut piles = std::mem::take(&mut self.piles);
        piles.retain(|&k, pile| {
            let stays = self.at(k).level != 0 || pile.queued || self.clock.wrapping_sub(pile.touched) < keep;
            if !stays {
                self.at_mut(k).flags &= !HAS_OBJECTS;
                self.touched.push(k);
            }
            stays
        });
        self.piles = piles;
    }

    fn burn(&mut self, k: u32, dousing: &impl Fn(i32, i32, i32) -> i32) {
        let cell = *self.at(k);
        let level = cell.level as i32;
        if level == 0 {
            return;
        }
        if dousing(key_x(k), key_y(k), key_z(k)) as f32 >= self.tuning.douse_threshold {
            self.set_level(k, 0);
            return;
        }
        let exposed = cell.flags & EXPOSED != 0;
        let wet = exposed && self.raining();
        if level < 0 {
            self.smoulder(k, wet);
            return;
        }

        let around = AROUND.map(|(dx, dy)| self.beside(k, dx, dy));
        let mut near = 0;
        let mut strongest = 0;
        for n in around.into_iter().flatten() {
            let lit = self.at(n).level as i32;
            near += (lit > 0) as i32;
            strongest = strongest.max(lit);
        }
        let due = self.survey_age(k) >= self.tuning.survey_burning;
        if due {
            self.request_survey(k);
        }
        if std::mem::take(&mut self.pile(k).fresh) || due {
            for n in around.into_iter().flatten() {
                self.request_front(n);
            }
            if level == MAX_LEVEL {
                for n in self.over(k).into_iter().flatten() {
                    self.request_front(n);
                }
            }
        }

        let (smokiness, slick) = self.consume(k, level);
        self.emit_smoke(k, smokiness * level as f32);
        self.touched.push(k);
        if self.total_fuel(k) <= 0 {
            self.die_down(k);
            return;
        }

        let (load, heat) = self.load(k);
        let t = &self.tuning;
        let near = near as f32;
        let mut ceiling = if load >= t.fuel_raging || (near >= t.near_raging && load >= t.fuel_medium) {
            3
        } else if load >= t.fuel_medium || (near >= t.near_medium && load >= t.fuel_support) {
            2
        } else {
            1
        };
        let damp = if wet { t.rain_factor } else { 1.0 };
        let mut grow = t.grow * heat * damp;
        if strongest > level {
            grow *= 2.0;
        }
        if wet {
            ceiling = (ceiling - 1).max(1);
        }
        let shrink = t.shrink;
        let mut fizzle = 0.0;
        if level == 1 && !slick {
            if load < t.fuel_medium && near < t.near_medium {
                fizzle = t.fizzle * (1.0 - load / t.fuel_medium);
            }
            if wet {
                fizzle += t.rain_douse;
            }
        }
        if self.chance(fizzle) {
            self.die_down(k);
            return;
        }
        if level < ceiling {
            if self.chance(grow) {
                self.set_level(k, level + 1);
            }
        } else if level > ceiling && self.chance(shrink) {
            self.set_level(k, level - 1);
        }
        self.spread(k, level, exposed, damp, &around, dousing);
    }

    fn consume(&mut self, k: u32, level: i32) -> (f32, bool) {
        let t = &self.tuning;
        let rates = [t.burn_dense, t.burn_light, t.burn_volatile, t.burn_greasy]
            .map(|rate| if rate > 0.0 { fixed(rate * level as f32).max(1) } else { 0 });
        let smoke = [t.smoke_dense, t.smoke_light, t.smoke_volatile, t.smoke_greasy];
        let clock = self.clock;
        let (p, i) = self.index(k);
        let turf = self.turf_quality(&self.planes[p][i]);
        let mut smokiness: f32 = 0.0;
        let mut ash = 0;

        let cell = &mut self.planes[p][i];
        if cell.fuel > 0 {
            let burned = rates[turf].min(cell.fuel as i32);
            cell.fuel -= burned as u16;
            ash += burned;
            smokiness = smoke[turf];
            if cell.fuel == 0 {
                self.burnt_queue.push_back(k);
                self.burnt_count += 1;
            }
        }
        let pile = self.piles.entry(k).or_default();
        pile.touched = clock;
        for q in 0..QUALITIES {
            if pile.objects[q] > 0 {
                let burned = rates[q].min(pile.objects[q]);
                pile.objects[q] -= burned;
                pile.eaten[q] += burned;
                smokiness = smokiness.max(smoke[q]);
                if q != VOLATILE {
                    ash += burned;
                }
            }
        }
        let slick = pile.slick > 0;
        if slick {
            pile.slick = (pile.slick - rates[VOLATILE]).max(0);
            smokiness = smokiness.max(smoke[VOLATILE]);
        }
        pile.ash += ash;
        (smokiness, slick)
    }

    fn die_down(&mut self, k: u32) {
        let (rate, most) = (self.tuning.ember_rate, self.tuning.ember_max);
        let left = self.total_fuel(k);
        let pile = self.pile(k);
        let embers = (pile.ash as f32 / UNIT * rate).min(most) as i32;
        pile.embers = embers;
        pile.ember_fuel = left;
        self.mark_objects(k);
        self.set_level(k, if embers > 0 { EMBERS } else { 0 });
    }

    fn smoulder(&mut self, k: u32, wet: bool) {
        let left = self.total_fuel(k);
        let pile = self.pile(k);
        pile.embers -= if wet { 3 } else { 1 };
        let spent = pile.embers <= 0;
        let refuelled = left >= pile.ember_fuel + UNIT as i32;
        self.emit_smoke(k, self.tuning.smoke_ember);
        if refuelled && !wet && self.chance(self.tuning.ember_rekindle) {
            self.set_level(k, 1);
        } else if spent {
            self.set_level(k, 0);
        }
    }

    fn try_spread(&mut self, to: u32, reach: f32, dousing: &impl Fn(i32, i32, i32) -> i32) {
        let cell = self.at(to);
        if cell.level > 0 || (cell.fuel == 0 && cell.flags & HAS_OBJECTS == 0) {
            return;
        }
        let fullness = (self.load(to).0 / self.tuning.fuel_medium).clamp(0.25, 1.0);
        if self.chance(self.ease(to) / 100.0 * fullness * reach)
            && (dousing(key_x(to), key_y(to), key_z(to)) as f32) < self.tuning.douse_threshold
        {
            self.set_level(to, 1);
        }
    }

    fn spread(
        &mut self,
        k: u32,
        level: i32,
        exposed: bool,
        damp: f32,
        around: &[Option<u32>; 8],
        dousing: &impl Fn(i32, i32, i32) -> i32,
    ) {
        let t = &self.tuning;
        let reach = damp * [t.spread_weak, t.spread_medium, t.spread_raging][level as usize - 1];
        for (n, (dx, dy)) in around.iter().zip(AROUND) {
            let Some(n) = *n else { continue };
            if self.corner_closed(k, dx, dy) {
                continue;
            }
            let gust = if exposed { self.gust(dx, dy) } else { 1.0 };
            self.try_spread(n, reach * gust, dousing);
        }
        if level == MAX_LEVEL {
            let reach = reach * self.tuning.spread_up;
            for n in self.over(k).into_iter().flatten() {
                self.try_spread(n, reach, dousing);
            }
        }
    }

    fn over(&self, k: u32) -> [Option<u32>; 8] {
        match self.above(k) {
            None => [None; 8],
            Some(up) if self.open(up) => AROUND.map(|(dx, dy)| self.beside(up, dx, dy)),
            up => {
                let mut only = [None; 8];
                only[0] = up;
                only
            }
        }
    }

    fn gust(&self, dx: i32, dy: i32) -> f32 {
        let t = &self.tuning;
        let length = ((dx * dx + dy * dy) as f32).sqrt();
        let along = (dx as f32 * t.wind_x + dy as f32 * t.wind_y) / length;
        (1.0 + along * t.wind_spread).clamp(0.1, 3.0)
    }

    fn report_levels(&mut self, cap: usize, out: &mut Vec<f32>) {
        let head = out.len();
        out.push(0.0);
        while (out[head] as usize) < cap {
            let Some(k) = self.level_queue.pop_front() else { break };
            let cell = self.at_mut(k);
            cell.flags &= !LEVEL_QUEUED;
            let level = cell.level;
            if cell.sent_level != level {
                cell.sent_level = level;
                out.extend_from_slice(&[key_x(k) as f32, key_y(k) as f32, key_z(k) as f32, level as f32]);
                out[head] += 1.0;
            }
        }
    }

    fn report_burnt(&mut self, cap: usize, out: &mut Vec<f32>) {
        let count = self.burnt_queue.len().min(cap);
        out.push(count as f32);
        for k in self.burnt_queue.drain(..count) {
            out.extend_from_slice(&[key_x(k) as f32, key_y(k) as f32, key_z(k) as f32]);
        }
    }

    fn report_surveys(&mut self, cap: usize, out: &mut Vec<f32>) {
        let count = self.survey_queue.len().min(cap);
        out.push(count as f32);
        for k in self.survey_queue.drain(..count) {
            out.extend_from_slice(&[key_x(k) as f32, key_y(k) as f32, key_z(k) as f32]);
            let pile = self.piles.entry(k).or_default();
            pile.queued = false;
            pile.surveyed = Some(self.clock);
            out.extend(pile.eaten.iter().map(|e| *e as f32 / UNIT));
            pile.eaten = [0; QUALITIES];
        }
    }

    pub fn report(&mut self, out: &mut Vec<f32>) {
        let t = &self.tuning;
        let [levels, burnt, smoke, surveys] =
            [t.cap_levels, t.cap_burnt, t.cap_smoke, t.cap_surveys].map(|cap| (cap as usize).max(1));
        self.report_levels(levels, out);
        self.report_burnt(burnt, out);
        self.report_smoke(smoke, out);
        self.report_surveys(surveys, out);
        out.extend_from_slice(&[self.burning as f32, self.smoky.len() as f32, self.backlog() as f32]);
    }

    pub fn backlog(&self) -> usize {
        self.level_queue.len() + self.burnt_queue.len() + self.smoke_queue.len() + self.survey_queue.len()
    }

    pub fn is_idle(&self) -> bool {
        self.active.is_empty() && self.smoky.is_empty() && self.backlog() == 0
    }

    pub fn publish(&mut self, mut store: impl FnMut(i32, i32, i32, CellView)) {
        let mut planes = std::mem::take(&mut self.touched_planes);
        for z in planes.drain(..) {
            for y in 1..=self.h {
                for x in 1..=self.w {
                    store(x, y, z, self.view(key(x, y, z)));
                }
            }
        }
        self.touched_planes = planes;
        let mut touched = std::mem::take(&mut self.touched);
        for k in touched.drain(..) {
            store(key_x(k), key_y(k), key_z(k), self.view(k));
        }
        self.touched = touched;
    }

    fn view(&self, k: u32) -> CellView {
        let cell = self.at(k);
        CellView {
            level: cell.level as i32,
            fuel: (self.total_fuel(k) as f32 / UNIT).ceil() as i32,
            band: cell.band as i32,
            smoke: cell.smoke as i32,
        }
    }

    pub fn view_at(&self, x: i32, y: i32, z: i32) -> Option<CellView> {
        self.in_bounds(x, y, z).then(|| self.view(key(x, y, z)))
    }

    pub fn props_at(&self, x: i32, y: i32, z: i32) -> [f32; 4] {
        let Some(view) = self.view_at(x, y, z) else { return [0.0; 4] };
        let cell = self.at(key(x, y, z));
        [view.level as f32, view.fuel as f32, cell.spread as f32, (cell.flags & TURF_FLAGS) as f32]
    }

    pub fn active_count(&self) -> usize {
        self.burning
    }

    pub fn smoky_count(&self) -> usize {
        self.smoky.len()
    }

    pub fn burnt_count(&self) -> i64 {
        self.burnt_count
    }

    pub fn raining(&self) -> bool {
        self.tuning.rain > 0.0
    }
}
