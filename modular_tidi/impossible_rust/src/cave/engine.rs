use super::bsp::{self, Shape};
use super::rng::Rng;
use std::collections::{HashMap, VecDeque};

const CARDINALS: [(i32, i32); 4] = [(0, 1), (0, -1), (1, 0), (-1, 0)];
const DIRS: [(u8, i32, i32); 4] = [(1, 0, 1), (2, 0, -1), (4, 1, 0), (8, -1, 0)];
const NOWHERE: usize = usize::MAX;
const PATCHED: u8 = 13;

pub struct Params {
    pub w: i32,
    pub h: i32,
    pub levels: usize,
    pub solid: usize,
    pub seed: u64,
    pub border: i32,
    pub rim: i32,
    pub keep_x: i32,
    pub keep_y: i32,
    pub keep_top: i32,
    pub keep_deep: i32,
    pub links: usize,
    pub mouths: usize,
    pub link_gap: i32,
    pub tunnel_max: usize,
    pub pocket_min: usize,
    pub island_min: usize,
    pub region: i32,
    pub pool_min: i32,
    pub pool_max: i32,
    pub room_clear: i32,
    pub room_min: usize,
    pub room_alcove: usize,
    pub pools: Vec<u8>,
    pub cover: Vec<i32>,
    pub patches: Vec<i32>,
    pub mix: Vec<Vec<i32>>,
    pub shape: Shape,
}

impl Params {
    pub fn parse(text: &str) -> Result<Self, String> {
        let fields: HashMap<&str, &str> = text.split(';').filter_map(|pair| pair.split_once('=')).collect();
        let num = |key: &str, fallback: i32| -> Result<i32, String> {
            fields.get(key).map_or(Ok(fallback), |v| v.trim().parse().map_err(|_| format!("args:{key} is not a whole number")))
        };
        let nums = |text: &str| -> Result<Vec<i32>, String> {
            text.split(',').map(|v| v.trim().parse().map_err(|_| format!("args:bad number {v}"))).collect()
        };
        let levels = num("levels", 1)?.max(1) as usize;
        let params = Params {
            w: num("w", 0)?,
            h: num("h", 0)?,
            levels,
            solid: (num("solid", 0)?.max(0) as usize).min(levels - 1),
            seed: num("seed", 1)?.max(1) as u64,
            border: num("border", 4)?.max(1),
            rim: num("rim", 2)?,
            keep_x: num("keep_x", -1)?,
            keep_y: num("keep_y", -1)?,
            keep_top: num("keep_top", 0)?,
            keep_deep: num("keep_deep", 0)?,
            links: num("links", 4)?.max(0) as usize,
            mouths: num("mouths", 0)?.max(0) as usize,
            link_gap: num("link_gap", 40)?,
            tunnel_max: num("tunnel_max", 24)?.max(1) as usize,
            pocket_min: num("pocket_min", 40)?.max(1) as usize,
            island_min: num("island_min", 400)?.max(1) as usize,
            region: num("region", 56)?.max(8),
            pool_min: num("pool_min", 10)?,
            pool_max: num("pool_max", 60)?,
            room_clear: num("room_clear", 3)?.max(2),
            room_min: num("room_min", 40)?.max(1) as usize,
            room_alcove: num("room_alcove", 24)?.max(0) as usize,
            pools: fields.get("pools").unwrap_or(&".").bytes().collect(),
            cover: nums(fields.get("cover").unwrap_or(&"0"))?,
            patches: fields.get("patches").map_or(Ok(Vec::new()), |text| nums(text))?,
            mix: (0..levels)
                .map(|level| nums(fields.get(format!("mix{level}").as_str()).unwrap_or(&"1")))
                .collect::<Result<_, _>>()?,
            shape: Shape {
                min_bsp: num("min_bsp", 26)?,
                room_fill: num("room_fill", 62)?,
                corridor: num("corridor", 1)?,
                loops: num("loops", 35)?,
                noise: num("noise", 38)?,
                coherence: num("coherence", 6)?,
                steps: num("steps", 5)?,
                birth: num("birth", 5)?,
                survival: num("survival", 4)?,
            },
        };
        let kinds = params.pools.len();
        if params.w < 32 || params.h < 32 || kinds == 0 || kinds > 10 || params.cover.len() != kinds {
            return Err("args:bad cave size or biome table".into());
        }
        if params.mix.iter().any(|mix| mix.len() != kinds || mix.iter().all(|weight| *weight <= 0)) {
            return Err("args:a level has no biomes".into());
        }
        Ok(params)
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Stair {
    pub level: usize,
    pub x: i32,
    pub y: i32,
    pub dir: u8,
}

pub struct Room {
    pub level: usize,
    pub x: i32,
    pub y: i32,
    pub size: usize,
    pub exits: usize,
    pub far: usize,
    pub kind: u8,
    pub clear: i32,
}

pub struct Level {
    pub open: Vec<bool>,
    pub allowed: Vec<bool>,
    pub reserved: Vec<bool>,
    pub hole: Vec<bool>,
    pub pool: Vec<bool>,
    pub bed: Vec<bool>,
    pub patch: Vec<bool>,
    pub biome: Vec<u8>,
    pub room: Vec<u16>,
}

pub struct Stack {
    pub w: i32,
    pub h: i32,
    pub levels: Vec<Level>,
    pub stairs: Vec<Stair>,
    pub rooms: Vec<Room>,
    pub solid: usize,
}

struct Grid {
    w: i32,
    h: i32,
}

impl Grid {
    fn at(&self, x: i32, y: i32) -> Option<usize> {
        (x >= 0 && y >= 0 && x < self.w && y < self.h).then(|| (y * self.w + x) as usize)
    }

    fn xy(&self, index: usize) -> (i32, i32) {
        (index as i32 % self.w, index as i32 / self.w)
    }

    fn beside(&self, index: usize) -> impl Iterator<Item = usize> + '_ {
        let (x, y) = self.xy(index);
        CARDINALS.iter().filter_map(move |(dx, dy)| self.at(x + dx, y + dy))
    }

    fn around(&self, index: usize, reach: i32) -> impl Iterator<Item = usize> + '_ {
        let (x, y) = self.xy(index);
        (-reach..=reach).flat_map(move |dy| (-reach..=reach).filter_map(move |dx| self.at(x + dx, y + dy)))
    }

    fn labels(&self, open: &[bool]) -> (Vec<usize>, usize) {
        let pieces = self.pieces(open);
        let mut labels = vec![0usize; open.len()];
        for (number, piece) in pieces.iter().enumerate() {
            piece.iter().for_each(|index| labels[*index] = number + 1);
        }
        (labels, pieces.len())
    }

    fn pieces(&self, open: &[bool]) -> Vec<Vec<usize>> {
        let mut seen = vec![false; open.len()];
        let mut pieces = Vec::new();
        for start in 0..open.len() {
            if !open[start] || seen[start] {
                continue;
            }
            seen[start] = true;
            let mut piece = vec![start];
            let mut cursor = 0;
            while cursor < piece.len() {
                let index = piece[cursor];
                cursor += 1;
                for next in self.beside(index) {
                    if open[next] && !seen[next] {
                        seen[next] = true;
                        piece.push(next);
                    }
                }
            }
            pieces.push(piece);
        }
        pieces
    }

    fn tunnel(&self, from: &[usize], goal: impl Fn(usize) -> bool, passable: impl Fn(usize) -> bool, limit: usize) -> Option<Vec<usize>> {
        let mut came = vec![NOWHERE; (self.w * self.h) as usize];
        let mut queue: VecDeque<(usize, usize)> = from.iter().map(|index| (*index, 0)).collect();
        for index in from {
            came[*index] = *index;
        }
        while let Some((index, steps)) = queue.pop_front() {
            if goal(index) {
                let mut path = vec![index];
                let mut at = index;
                while came[at] != at {
                    at = came[at];
                    path.push(at);
                }
                return Some(path);
            }
            if steps >= limit {
                continue;
            }
            for next in self.beside(index) {
                if came[next] == NOWHERE && passable(next) {
                    came[next] = index;
                    queue.push_back((next, steps + 1));
                }
            }
        }
        None
    }
}

impl Stack {
    pub fn generate(params: &Params, blocked: &[u8]) -> Result<Self, String> {
        let size = (params.w * params.h) as usize;
        let planes = params.levels + usize::from(params.mouths > 0);
        if blocked.len() != size * planes {
            return Err(format!("args:expected {} blocked cells, got {}", size * planes, blocked.len()));
        }
        let grid = Grid { w: params.w, h: params.h };
        let mut rng = Rng::new(params.seed);
        let taken = |plane: usize, index: usize| blocked[plane * size + index] != b'0';
        let mut levels: Vec<Level> = Vec::new();
        for level in 0..params.levels {
            let keep = if level + 1 == params.levels { params.keep_top } else { params.keep_deep };
            let mut allowed: Vec<bool> = (0..size)
                .map(|index| {
                    let (x, y) = grid.xy(index);
                    let edge = x.min(y).min(params.w - 1 - x).min(params.h - 1 - y);
                    edge >= params.border && (params.keep_x < 0 || (x - params.keep_x).abs().max((y - params.keep_y).abs()) > keep)
                })
                .collect();
            for index in 0..size {
                if taken(level, index) {
                    grid.around(index, params.rim).for_each(|near| allowed[near] = false);
                }
                if level + 1 < params.levels && taken(level + 1, index) {
                    grid.around(index, 1).for_each(|near| allowed[near] = false);
                }
            }
            let below = levels.last().map(|lower| lower.open.as_slice());
            let mut open = if level < params.solid { vec![false; size] } else { bsp::carve(params.w, params.h, &allowed, below, &params.shape, &mut rng) };
            join(&grid, &mut open, &allowed, params.pocket_min, params.island_min);
            let biome = biomes(&grid, &params.mix[level], params.region, &mut rng);
            levels.push(Level {
                patch: patches(&grid, &biome, &params.patches, &mut rng),
                biome,
                open,
                allowed,
                reserved: vec![false; size],
                hole: vec![false; size],
                pool: vec![false; size],
                bed: vec![false; size],
                room: vec![0; size],
            });
        }
        let mut stack = Stack { w: params.w, h: params.h, levels, stairs: Vec::new(), rooms: Vec::new(), solid: params.solid };
        for lower in params.solid..params.levels - 1 {
            stack.link(&grid, params, lower, None, &mut rng);
            stack.bridge(&grid, params, lower, &mut rng);
        }
        if params.mouths > 0 {
            let surface: Vec<bool> = (0..size).map(|index| !taken(params.levels, index)).collect();
            stack.link(&grid, params, params.levels - 1, Some(&surface), &mut rng);
        }
        for level in 0..params.levels {
            stack.flood(&grid, params, level, &mut rng);
        }
        for level in 0..params.levels {
            stack.chambers(&grid, params, level);
        }
        Ok(stack)
    }

    fn chambers(&mut self, grid: &Grid, params: &Params, level: usize) {
        let here = &self.levels[level];
        let size = here.open.len();
        let dry: Vec<bool> = (0..size).map(|index| here.open[index] && !here.pool[index]).collect();
        let floor: Vec<bool> = (0..size).map(|index| dry[index] && !here.reserved[index]).collect();
        let mut clear = vec![-1i32; size];
        let mut queue: VecDeque<usize> = (0..size).filter(|index| !floor[*index]).collect();
        queue.iter().for_each(|index| clear[*index] = 0);
        while let Some(index) = queue.pop_front() {
            for near in grid.around(index, 1) {
                if clear[near] < 0 {
                    clear[near] = clear[index] + 1;
                    queue.push_back(near);
                }
            }
        }
        let mut far = vec![NOWHERE; size];
        for stair in &self.stairs {
            let foot = if stair.level == level {
                grid.at(stair.x, stair.y)
            } else if stair.level + 1 == level {
                DIRS.iter().find(|(dir, _, _)| *dir == stair.dir).and_then(|(_, dx, dy)| grid.at(stair.x + dx, stair.y + dy))
            } else {
                None
            };
            if let Some(index) = foot.filter(|index| far[*index] == NOWHERE) {
                far[index] = 0;
                queue.push_back(index);
            }
        }
        while let Some(index) = queue.pop_front() {
            for next in grid.beside(index) {
                if dry[next] && far[next] == NOWHERE {
                    far[next] = far[index] + 1;
                    queue.push_back(next);
                }
            }
        }
        let core: Vec<bool> = clear.iter().map(|steps| *steps >= params.room_clear).collect();
        let pieces = grid.pieces(&core);
        let mut owner = vec![0usize; size];
        let mut members: Vec<Vec<usize>> = pieces.clone();
        let mut spread: VecDeque<(usize, i32)> = VecDeque::new();
        for (number, piece) in pieces.iter().enumerate() {
            for index in piece {
                owner[*index] = number + 1;
                spread.push_back((*index, 1));
            }
        }
        while let Some((index, steps)) = spread.pop_front() {
            if steps >= params.room_clear {
                continue;
            }
            for near in grid.around(index, 1) {
                if floor[near] && owner[near] == 0 {
                    owner[near] = owner[index];
                    members[owner[index] - 1].push(near);
                    spread.push_back((near, steps + 1));
                }
            }
        }
        let mut door = vec![0usize; size];
        let mut seen = vec![0usize; size];
        let mut stamp = 0;
        let mut exits = vec![0usize; pieces.len()];
        for number in 0..pieces.len() {
            let id = number + 1;
            let doors: Vec<usize> = members[number].iter().flat_map(|index| grid.beside(*index)).filter(|next| dry[*next] && owner[*next] != id).collect();
            doors.iter().for_each(|index| door[*index] = id);
            for start in doors {
                if door[start] != id {
                    continue;
                }
                door[start] = 0;
                let mut cluster = vec![start];
                let mut cursor = 0;
                while cursor < cluster.len() {
                    for near in grid.around(cluster[cursor], 1) {
                        if door[near] == id {
                            door[near] = 0;
                            cluster.push(near);
                        }
                    }
                    cursor += 1;
                }
                stamp += 1;
                cluster.iter().for_each(|index| seen[*index] = stamp);
                let mut beyond = cluster;
                let mut cursor = 0;
                let mut leads_on = false;
                while cursor < beyond.len() && !leads_on {
                    let index = beyond[cursor];
                    cursor += 1;
                    leads_on = owner[index] != 0 || here.reserved[index] || beyond.len() > params.room_alcove;
                    for next in grid.beside(index) {
                        if dry[next] && owner[next] != id && seen[next] != stamp {
                            seen[next] = stamp;
                            beyond.push(next);
                        }
                    }
                }
                if leads_on {
                    exits[number] += 1;
                } else {
                    for index in beyond {
                        owner[index] = id;
                        members[number].push(index);
                    }
                }
            }
        }
        let mut ids = vec![0u16; size];
        let mut found = Vec::new();
        for (number, piece) in pieces.iter().enumerate() {
            if members[number].len() < params.room_min || self.rooms.len() + found.len() >= 5600 {
                continue;
            }
            let (sum_x, sum_y) = piece.iter().fold((0, 0), |sum, index| (sum.0 + grid.xy(*index).0, sum.1 + grid.xy(*index).1));
            let (mid_x, mid_y) = (sum_x / piece.len() as i32, sum_y / piece.len() as i32);
            let Some(center) = piece.iter().copied().min_by_key(|index| {
                let (x, y) = grid.xy(*index);
                (-clear[*index], (x - mid_x).pow(2) + (y - mid_y).pow(2))
            }) else {
                continue;
            };
            let mut tally = [0usize; 16];
            members[number].iter().for_each(|index| tally[here.biome[*index] as usize & 15] += 1);
            let kind = (0..16).max_by_key(|kind| (tally[*kind], std::cmp::Reverse(*kind))).unwrap_or(0) as u8;
            found.push(Room { level, x: grid.xy(center).0, y: grid.xy(center).1, size: members[number].len(), exits: exits[number], far: far[center], kind, clear: clear[center] });
            let id = (self.rooms.len() + found.len()) as u16;
            members[number].iter().for_each(|index| ids[*index] = id);
        }
        self.levels[level].room = ids;
        self.rooms.extend(found);
    }

    fn link(&mut self, grid: &Grid, params: &Params, lower: usize, surface: Option<&[bool]>, rng: &mut Rng) {
        let wanted = if surface.is_some() { params.mouths } else { params.links };
        let mut sites: Vec<(usize, u8, i32, i32)> = (0..(self.w * self.h) as usize)
            .filter(|index| !self.levels[lower].open[*index])
            .flat_map(|index| DIRS.iter().map(move |(dir, dx, dy)| (index, *dir, *dx, *dy)))
            .collect();
        rng.shuffle(&mut sites);
        let clear = params.keep_top + 8;
        let mut made: Vec<(i32, i32)> = Vec::new();
        let (labels, count) = grid.labels(&self.levels[lower].open);
        let mut served = vec![surface.is_none(); count + 1];
        for (gap, room, spread) in [(params.link_gap, 3, true), (params.link_gap, 2, true), (params.link_gap / 2, 2, true), (params.link_gap / 4, 2, true), (params.link_gap, 3, false), (params.link_gap, 2, false), (params.link_gap / 2, 2, false), (params.link_gap / 4, 2, false)] {
            if spread && surface.is_none() {
                continue;
            }
            for (stair, dir, dx, dy) in &sites {
                if made.len() >= wanted {
                    return;
                }
                let (x, y) = grid.xy(*stair);
                if params.keep_x >= 0 && (x - params.keep_x).abs().max((y - params.keep_y).abs()) <= clear {
                    continue;
                }
                let island = grid.at(x - dx, y - dy).map_or(0, |back| labels[back]);
                if spread && served[island] {
                    continue;
                }
                if made.iter().any(|(mx, my)| (mx - x).abs().max((my - y).abs()) < gap) {
                    continue;
                }
                if self.place_stair(grid, params, lower, surface.map(|ground| (ground, room)), (x, y), (*dx, *dy), None) {
                    self.stairs.push(Stair { level: lower, x, y, dir: *dir });
                    made.push((x, y));
                    served[island] = true;
                }
            }
        }
    }

    fn bridge(&mut self, grid: &Grid, params: &Params, lower: usize, rng: &mut Rng) {
        let upper = lower + 1;
        let pieces = grid.pieces(&self.levels[upper].open);
        if pieces.len() < 2 {
            return;
        }
        let (labels, count) = grid.labels(&self.levels[upper].open);
        let mut served = vec![false; count + 1];
        for stair in self.stairs.iter().filter(|stair| stair.level == lower) {
            let landing = DIRS.iter().find(|(dir, _, _)| *dir == stair.dir).and_then(|(_, dx, dy)| grid.at(stair.x + dx, stair.y + dy));
            if let Some(landing) = landing {
                served[labels[landing]] = true;
            }
        }
        let clear = params.keep_top + 8;
        for piece in &pieces {
            let island = labels[piece[0]];
            if served[island] {
                continue;
            }
            let mut near = vec![false; labels.len()];
            let mut ring: VecDeque<(usize, usize)> = piece.iter().map(|index| (*index, 0)).collect();
            piece.iter().for_each(|index| near[*index] = true);
            while let Some((index, steps)) = ring.pop_front() {
                if steps >= params.tunnel_max / 3 {
                    continue;
                }
                for next in grid.beside(index) {
                    if !near[next] {
                        near[next] = true;
                        ring.push_back((next, steps + 1));
                    }
                }
            }
            let mut sites: Vec<(usize, u8, i32, i32)> = (0..labels.len())
                .filter(|index| near[*index] && !self.levels[lower].open[*index])
                .flat_map(|index| DIRS.iter().map(move |(dir, dx, dy)| (index, *dir, *dx, *dy)))
                .collect();
            rng.shuffle(&mut sites);
            let mut joined = false;
            for (stair, dir, dx, dy) in sites {
                let (x, y) = grid.xy(stair);
                if params.keep_x >= 0 && (x - params.keep_x).abs().max((y - params.keep_y).abs()) <= clear {
                    continue;
                }
                if self.place_stair(grid, params, lower, None, (x, y), (dx, dy), Some((&labels, island))) {
                    self.stairs.push(Stair { level: lower, x, y, dir });
                    joined = true;
                    break;
                }
            }
            if !joined {
                piece.iter().for_each(|index| self.levels[upper].open[*index] = false);
            }
        }
    }

    fn place_stair(&mut self, grid: &Grid, params: &Params, lower: usize, surface: Option<(&[bool], i32)>, at: (i32, i32), ahead: (i32, i32), island: Option<(&[usize], usize)>) -> bool {
        let side = (ahead.1, ahead.0);
        let spot = |forward: i32, across: i32| grid.at(at.0 + ahead.0 * forward + side.0 * across, at.1 + ahead.1 * forward + side.1 * across);
        let (Some(stair), Some(back), Some(landing)) = (spot(0, 0), spot(-1, 0), spot(1, 0)) else {
            return false;
        };
        let below = &self.levels[lower];
        if !below.open[back] || below.reserved[back] {
            return false;
        }
        let niche: Vec<usize> = [(0, 0), (0, 1), (0, -1), (1, 0), (1, 1), (1, -1)].iter().filter_map(|(f, a)| spot(*f, *a)).collect();
        if niche.len() != 6 || niche.iter().any(|cell| below.open[*cell] || !below.allowed[*cell] || below.reserved[*cell]) {
            return false;
        }
        let shaft: Vec<usize> = [(0, 0), (0, 1), (0, -1), (-1, 0), (-1, 1), (-1, -1)].iter().filter_map(|(f, a)| spot(*f, *a)).collect();
        if shaft.len() != 6 {
            return false;
        }
        if let Some((ground, room)) = surface {
            if grid.around(stair, room).any(|cell| !ground[cell]) {
                return false;
            }
        } else {
            let above = &self.levels[lower + 1];
            let solid = |cell: &usize| !above.open[*cell] && above.allowed[*cell] && !above.reserved[*cell];
            if !shaft.iter().all(solid) || !above.allowed[landing] || above.reserved[landing] {
                return false;
            }
            let passable = |cell: usize| above.allowed[cell] && !above.reserved[cell] && !shaft.contains(&cell);
            let Some(path) = grid.tunnel(&[landing], |cell| above.open[cell] && island.map_or(true, |(labels, wanted)| labels[cell] == wanted), passable, params.tunnel_max) else {
                return false;
            };
            let above = &mut self.levels[lower + 1];
            path.iter().for_each(|cell| above.open[*cell] = true);
            shaft.iter().for_each(|cell| above.reserved[*cell] = true);
            above.reserved[landing] = true;
            above.hole[stair] = true;
        }
        let below = &mut self.levels[lower];
        below.open[stair] = true;
        niche.iter().for_each(|cell| below.reserved[*cell] = true);
        below.reserved[back] = true;
        true
    }

    fn flood(&mut self, grid: &Grid, params: &Params, level: usize, rng: &mut Rng) {
        for (kind, pool) in params.pools.iter().enumerate() {
            if *pool == b'.' || params.cover[kind] <= 0 || (*pool == b'w' && level == 0) {
                continue;
            }
            let ground = |stack: &Stack| -> Vec<usize> {
                (0..stack.levels[level].open.len()).filter(|index| stack.levels[level].open[*index] && stack.levels[level].biome[*index] as usize == kind).collect()
            };
            let mut seeds = ground(self);
            let mut budget = seeds.len() as i32 * params.cover[kind] / 100;
            rng.shuffle(&mut seeds);
            for seed in seeds.into_iter().take(400) {
                if budget < params.pool_min {
                    break;
                }
                let wanted = rng.between(params.pool_min, params.pool_max.min(budget));
                let blob = self.blob(grid, level, seed, level > 0, wanted, rng);
                if (blob.len() as i32) < params.pool_min || !self.sink(grid, level, &blob, level > 0) {
                    continue;
                }
                budget -= blob.len() as i32;
            }
        }
    }

    fn holds_pool(&self, grid: &Grid, level: usize, index: usize, kind: u8, deep: bool) -> bool {
        let here = &self.levels[level];
        if here.biome[index] != kind || grid.around(index, 1).any(|near| !here.open[near] || here.reserved[near]) {
            return false;
        }
        if !deep {
            return true;
        }
        if level > 1 && grid.around(index, 1).any(|near| self.levels[level - 2].open[near]) {
            return false;
        }
        let below = &self.levels[level - 1];
        below.allowed[index] && grid.around(index, 1).all(|near| !below.open[near] && !below.reserved[near] && !below.hole[near])
    }

    fn blob(&self, grid: &Grid, level: usize, seed: usize, deep: bool, wanted: i32, rng: &mut Rng) -> Vec<usize> {
        let kind = self.levels[level].biome[seed];
        let mut blob = Vec::new();
        let mut frontier = vec![seed];
        let mut seen = vec![false; self.levels[level].open.len()];
        seen[seed] = true;
        while (blob.len() as i32) < wanted && !frontier.is_empty() {
            let index = frontier.swap_remove(rng.below(frontier.len()));
            if self.levels[level].pool[index] || !self.holds_pool(grid, level, index, kind, deep) {
                continue;
            }
            blob.push(index);
            for next in grid.beside(index) {
                if !seen[next] {
                    seen[next] = true;
                    frontier.push(next);
                }
            }
        }
        blob
    }

    fn sink(&mut self, grid: &Grid, level: usize, blob: &[usize], deep: bool) -> bool {
        let here = &mut self.levels[level];
        blob.iter().for_each(|index| here.pool[*index] = true);
        let dry: Vec<bool> = here.open.iter().zip(&here.pool).map(|(open, pool)| *open && !*pool).collect();
        if grid.pieces(&dry).len() > 1 {
            blob.iter().for_each(|index| here.pool[*index] = false);
            return false;
        }
        if deep {
            let below = &mut self.levels[level - 1];
            for index in blob {
                below.bed[*index] = true;
                grid.around(*index, 1).for_each(|near| below.reserved[near] = true);
            }
        }
        true
    }

    pub fn encode(&self) -> String {
        let grid = Grid { w: self.w, h: self.h };
        let mut text = String::with_capacity((self.w * self.h + 1) as usize * self.levels.len() * 3 + 256 + self.rooms.len() * 40);
        for level in &self.levels {
            for index in 0..level.open.len() {
                let kind = level.biome[index] + if level.patch[index] { PATCHED } else { 0 };
                text.push(if level.hole[index] {
                    '*'
                } else if !level.open[index] {
                    '.'
                } else if level.pool[index] {
                    (b'0' + level.biome[index]) as char
                } else if level.reserved[index] || grid.around(index, 1).any(|near| !level.open[near] || level.pool[near]) {
                    (b'a' + kind) as char
                } else {
                    (b'A' + kind) as char
                });
                if (index + 1) % self.w as usize == 0 {
                    text.push('\n');
                }
            }
        }
        for stair in &self.stairs {
            text.push_str(&format!("{},{},{},{};", stair.level, stair.x, stair.y, stair.dir));
        }
        text.push('\n');
        for level in &self.levels {
            for index in 0..level.room.len() {
                text.push((b'0' + (level.room[index] / 75) as u8) as char);
                text.push((b'0' + (level.room[index] % 75) as u8) as char);
                if (index + 1) % self.w as usize == 0 {
                    text.push('\n');
                }
            }
        }
        for (number, room) in self.rooms.iter().enumerate() {
            text.push_str(&format!("{},{},{},{},{},{},{},{},{};", number + 1, room.level, room.x, room.y, room.size, room.exits, room.far.min(9999), room.kind, room.clear));
        }
        text
    }

    pub fn linked(&self, mouths: bool) -> bool {
        let top = self.levels.len() - 1;
        (self.solid..top + usize::from(mouths)).all(|lower| self.stairs.iter().any(|stair| stair.level == lower))
    }

    pub fn reachable(&self) -> (usize, usize) {
        let grid = Grid { w: self.w, h: self.h };
        let top = self.levels.len() - 1;
        let total = self.levels.iter().map(|level| level.open.iter().filter(|open| **open).count()).sum();
        let mut seen: Vec<Vec<bool>> = self.levels.iter().map(|level| vec![false; level.open.len()]).collect();
        let mut queue = VecDeque::new();
        for stair in self.stairs.iter().filter(|stair| stair.level == top) {
            let index = grid.at(stair.x, stair.y).unwrap_or(0);
            if !seen[top][index] {
                seen[top][index] = true;
                queue.push_back((top, index));
            }
        }
        let mut count = 0;
        while let Some((level, index)) = queue.pop_front() {
            count += 1;
            let mut visit = |level: usize, index: usize| {
                if self.levels[level].open[index] && !self.levels[level].pool[index] && !seen[level][index] {
                    seen[level][index] = true;
                    queue.push_back((level, index));
                }
            };
            grid.beside(index).for_each(|next| visit(level, next));
            let (x, y) = grid.xy(index);
            for stair in &self.stairs {
                let Some((_, dx, dy)) = DIRS.iter().find(|(dir, _, _)| *dir == stair.dir) else {
                    continue;
                };
                let landing = (stair.x + dx, stair.y + dy);
                if level == stair.level + 1 && landing == (x, y) {
                    visit(stair.level, grid.at(stair.x, stair.y).unwrap_or(0));
                } else if level == stair.level && level < top && (stair.x, stair.y) == (x, y) {
                    visit(stair.level + 1, grid.at(landing.0, landing.1).unwrap_or(0));
                }
            }
        }
        let pools: usize = self.levels.iter().map(|level| level.pool.iter().filter(|pool| **pool).count()).sum();
        (count + pools, total)
    }
}

fn join(grid: &Grid, open: &mut [bool], allowed: &[bool], pocket_min: usize, island_min: usize) {
    let mut pieces = grid.pieces(open);
    pieces.sort_by_key(|piece| std::cmp::Reverse(piece.len()));
    if pieces.is_empty() {
        return;
    }
    let mut main = vec![false; open.len()];
    pieces[0].iter().for_each(|index| main[*index] = true);
    let joinable = 1 + pieces[1..].iter().take_while(|piece| piece.len() >= pocket_min).count();
    for pocket in &pieces[joinable..] {
        pocket.iter().for_each(|index| open[*index] = false);
    }
    for piece in &pieces[1..joinable] {
        match grid.tunnel(piece, |index| main[index], |index| allowed[index], open.len()) {
            None if piece.len() >= island_min => piece.iter().for_each(|index| main[*index] = true),
            None => piece.iter().for_each(|index| open[*index] = false),
            Some(path) => {
                for index in path {
                    for wide in std::iter::once(index).chain(grid.beside(index)) {
                        if allowed[wide] {
                            open[wide] = true;
                            main[wide] = true;
                        }
                    }
                }
                piece.iter().for_each(|index| main[*index] = true);
            }
        }
    }
    let stray: Vec<Vec<usize>> = grid.pieces(open);
    if let Some(largest) = stray.iter().map(Vec::len).max() {
        for piece in stray.iter().filter(|piece| piece.len() < largest.min(island_min)) {
            piece.iter().for_each(|index| open[*index] = false);
        }
    }
}

fn patches(grid: &Grid, biome: &[u8], cover: &[i32], rng: &mut Rng) -> Vec<bool> {
    let step = 7;
    let (wide, tall) = (grid.w / step + 2, grid.h / step + 2);
    let nodes: Vec<f32> = (0..wide * tall).map(|_| rng.unit()).collect();
    let height: Vec<f32> = (0..(grid.w * grid.h) as usize)
        .map(|index| {
            let (x, y) = grid.xy(index);
            let (cx, cy) = (x / step, y / step);
            let (fx, fy) = ((x % step) as f32 / step as f32, (y % step) as f32 / step as f32);
            let node = |col: i32, row: i32| nodes[(row * wide + col) as usize];
            let blend = |a: f32, b: f32, t: f32| a + (b - a) * t * t * (3.0 - 2.0 * t);
            blend(blend(node(cx, cy), node(cx + 1, cy), fx), blend(node(cx, cy + 1), node(cx + 1, cy + 1), fx), fy) + rng.unit() * 0.12
        })
        .collect();
    let mut sorted = height.clone();
    sorted.sort_unstable_by(f32::total_cmp);
    let limits: Vec<f32> = cover.iter().map(|percent| sorted[(sorted.len() - 1) * (*percent).clamp(0, 100) as usize / 100]).collect();
    height.iter().zip(biome).map(|(value, kind)| cover.get(*kind as usize).is_some_and(|percent| *percent > 0) && *value < limits[*kind as usize]).collect()
}

fn biomes(grid: &Grid, mix: &[i32], region: i32, rng: &mut Rng) -> Vec<u8> {
    let total: i32 = mix.iter().map(|weight| weight.max(&0)).sum();
    let (cols, rows) = (grid.w / region + 1, grid.h / region + 1);
    let mut seeds = Vec::new();
    for row in 0..rows {
        for col in 0..cols {
            let mut roll = rng.below(total as usize) as i32;
            let kind = mix
                .iter()
                .position(|weight| {
                    roll -= weight.max(&0);
                    roll < 0
                })
                .unwrap_or(0);
            seeds.push((col * region + rng.between(0, region - 1), row * region + rng.between(0, region - 1), kind as u8));
        }
    }
    let step = 12;
    let (wide, tall) = (grid.w / step + 2, grid.h / step + 2);
    let sway: Vec<(f32, f32)> = (0..wide * tall).map(|_| (rng.unit() * 24.0 - 12.0, rng.unit() * 24.0 - 12.0)).collect();
    let bend = |x: i32, y: i32| {
        let (cx, cy) = (x / step, y / step);
        let (fx, fy) = ((x % step) as f32 / step as f32, (y % step) as f32 / step as f32);
        let node = |col: i32, row: i32| sway[(row * wide + col) as usize];
        let blend = |a: f32, b: f32, t: f32| a + (b - a) * t * t * (3.0 - 2.0 * t);
        let (a, b, c, d) = (node(cx, cy), node(cx + 1, cy), node(cx, cy + 1), node(cx + 1, cy + 1));
        (blend(blend(a.0, b.0, fx), blend(c.0, d.0, fx), fy), blend(blend(a.1, b.1, fx), blend(c.1, d.1, fx), fy))
    };
    (0..(grid.w * grid.h) as usize)
        .map(|index| {
            let (x, y) = grid.xy(index);
            let (sx, sy) = bend(x, y);
            let (px, py) = (x as f32 + sx, y as f32 + sy);
            seeds
                .iter()
                .min_by(|a, b| {
                    let far = |seed: &(i32, i32, u8)| (seed.0 as f32 - px).powi(2) + (seed.1 as f32 - py).powi(2);
                    far(a).total_cmp(&far(b))
                })
                .map_or(0, |seed| seed.2)
        })
        .collect()
}
