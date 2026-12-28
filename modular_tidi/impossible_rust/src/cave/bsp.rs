use super::rng::Rng;

const MAX_RATIO: f32 = 2.5;
const ROOM_PAD: i32 = 2;

#[derive(Clone, Copy, PartialEq, Eq)]
pub enum Cell {
    Dead,
    Alive,
    FixedAlive,
    FixedDead,
}

impl Cell {
    pub fn open(self) -> bool {
        matches!(self, Cell::Alive | Cell::FixedAlive)
    }
}

#[derive(Clone, Copy)]
struct Rect {
    x: i32,
    y: i32,
    w: i32,
    h: i32,
}

pub struct Shape {
    pub min_bsp: i32,
    pub room_fill: i32,
    pub corridor: i32,
    pub loops: i32,
    pub noise: i32,
    pub coherence: i32,
    pub steps: i32,
    pub birth: i32,
    pub survival: i32,
}

fn split(area: Rect, min: i32, rng: &mut Rng, leaves: &mut Vec<Rect>) {
    let mut across = area.w >= 2 * min;
    let mut down = area.h >= 2 * min;
    if area.w as f32 / area.h.max(1) as f32 > MAX_RATIO {
        down = false;
    } else if area.h as f32 / area.w.max(1) as f32 > MAX_RATIO {
        across = false;
    }
    if !across && !down {
        leaves.push(area);
        return;
    }
    let vertical_cut = if across && down { rng.chance(50) } else { across };
    let (first, second) = if vertical_cut {
        let at = rng.between(min, area.w - min);
        (Rect { w: at, ..area }, Rect { x: area.x + at, w: area.w - at, ..area })
    } else {
        let at = rng.between(min, area.h - min);
        (Rect { h: at, ..area }, Rect { y: area.y + at, h: area.h - at, ..area })
    };
    split(first, min, rng, leaves);
    split(second, min, rng, leaves);
}

fn root(parent: &mut [usize], mut a: usize) -> usize {
    while parent[a] != a {
        parent[a] = parent[parent[a]];
        a = parent[a];
    }
    a
}

struct Canvas<'a> {
    w: i32,
    h: i32,
    cells: &'a mut [Cell],
}

impl Canvas<'_> {
    fn set(&mut self, x: i32, y: i32, cell: Cell) {
        if x < 0 || y < 0 || x >= self.w || y >= self.h {
            return;
        }
        let slot = &mut self.cells[(y * self.w + x) as usize];
        if *slot != Cell::FixedDead && *slot != Cell::FixedAlive {
            *slot = cell;
        }
    }

    fn stamp(&mut self, x: i32, y: i32, radius: i32) {
        for dy in -radius..=radius {
            for dx in -radius..=radius {
                if dx * dx + dy * dy <= radius * radius {
                    self.set(x + dx, y + dy, Cell::FixedAlive);
                }
            }
        }
    }

    fn meander(&mut self, from: (i32, i32), to: (i32, i32), radius: i32, rng: &mut Rng) {
        let (mut x, mut y) = from;
        let budget = ((to.0 - x).abs() + (to.1 - y).abs()) * 6 + 64;
        self.stamp(x, y, radius);
        for _ in 0..budget {
            if (x, y) == to {
                break;
            }
            let (dx, dy) = (to.0 - x, to.1 - y);
            let (sx, sy) = (dx.signum(), dy.signum());
            let (adx, ady) = (dx.abs(), dy.abs());
            let roll = rng.below(100);
            if roll < 25 && sx != 0 && sy != 0 {
                x += sx;
                y += sy;
            } else if roll < 40 {
                if sx != 0 && sy != 0 {
                    if adx <= ady {
                        y += sy;
                    } else {
                        x += sx;
                    }
                } else if sy != 0 {
                    x += if rng.chance(50) { 1 } else { -1 };
                } else {
                    y += if rng.chance(50) { 1 } else { -1 };
                }
            } else if sx != 0 && (sy == 0 || (rng.below((adx + ady) as usize) as i32) < adx) {
                x += sx;
            } else {
                y += sy;
            }
            x = x.clamp(1, self.w - 2);
            y = y.clamp(1, self.h - 2);
            self.stamp(x, y, radius);
        }
        self.stamp(to.0, to.1, radius);
    }
}

pub fn carve(w: i32, h: i32, allowed: &[bool], below: Option<&[bool]>, shape: &Shape, rng: &mut Rng) -> Vec<bool> {
    let mut cells: Vec<Cell> = allowed.iter().map(|ok| if *ok { Cell::Dead } else { Cell::FixedDead }).collect();
    let mut leaves = Vec::new();
    split(Rect { x: 0, y: 0, w, h }, shape.min_bsp.max(4), rng, &mut leaves);

    let mut canvas = Canvas { w, h, cells: &mut cells };
    let fill = shape.room_fill.clamp(10, 100) as f32 / 100.0;
    let mut centers = Vec::new();
    for leaf in &leaves {
        let (avail_w, avail_h) = ((leaf.w - 2 * ROOM_PAD).max(2), (leaf.h - 2 * ROOM_PAD).max(2));
        let room_w = ((avail_w as f32 * fill * (0.6 + 0.4 * rng.unit())) as i32).clamp(2, avail_w);
        let room_h = ((avail_h as f32 * fill * (0.6 + 0.4 * rng.unit())) as i32).clamp(2, avail_h);
        let x = leaf.x + ROOM_PAD + rng.between(0, avail_w - room_w);
        let y = leaf.y + ROOM_PAD + rng.between(0, avail_h - room_h);
        let (margin_x, margin_y) = ((room_w / 5).max(1), (room_h / 5).max(1));
        for dy in 0..room_h {
            for dx in 0..room_w {
                let inner = dx >= margin_x && dx < room_w - margin_x && dy >= margin_y && dy < room_h - margin_y;
                let rough = !inner && rng.chance(45);
                canvas.set(x + dx, y + dy, if inner { Cell::FixedAlive } else if rough { Cell::Dead } else { Cell::Alive });
            }
        }
        centers.push((x + room_w / 2, y + room_h / 2));
    }

    let mut edges = Vec::new();
    for i in 0..centers.len() {
        for j in i + 1..centers.len() {
            let (dx, dy) = (centers[i].0 - centers[j].0, centers[i].1 - centers[j].1);
            edges.push((dx * dx + dy * dy, i, j));
        }
    }
    edges.sort_unstable();
    let mut parent: Vec<usize> = (0..centers.len()).collect();
    let mut spare = Vec::new();
    for (_, i, j) in edges {
        let (a, b) = (root(&mut parent, i), root(&mut parent, j));
        if a == b {
            spare.push((i, j));
            continue;
        }
        parent[a] = b;
        canvas.meander(centers[i], centers[j], shape.corridor, rng);
    }
    let extras = centers.len() * shape.loops.max(0) as usize / 100;
    let near = (centers.len() * 2).min(spare.len());
    for _ in 0..extras {
        if near == 0 {
            break;
        }
        let (i, j) = spare[rng.below(near)];
        canvas.meander(centers[i], centers[j], shape.corridor, rng);
    }

    for (index, cell) in cells.iter_mut().enumerate() {
        if *cell != Cell::Dead {
            continue;
        }
        let lean = match below {
            Some(mask) if mask[index] => shape.coherence,
            Some(_) => -shape.coherence / 2,
            None => 0,
        };
        if rng.chance(shape.noise + lean) {
            *cell = Cell::Alive;
        }
    }
    for _ in 0..shape.steps.max(0) {
        cells = smooth(w, h, &cells, shape);
    }
    cells.iter().map(|cell| cell.open()).collect()
}

fn smooth(w: i32, h: i32, cells: &[Cell], shape: &Shape) -> Vec<Cell> {
    let mut next = cells.to_vec();
    for y in 0..h {
        for x in 0..w {
            let index = (y * w + x) as usize;
            let cell = cells[index];
            if matches!(cell, Cell::FixedAlive | Cell::FixedDead) {
                continue;
            }
            let mut alive = 0;
            for dy in -1..=1 {
                for dx in -1..=1 {
                    let (nx, ny) = (x + dx, y + dy);
                    if (dx, dy) == (0, 0) || nx < 0 || ny < 0 || nx >= w || ny >= h {
                        continue;
                    }
                    alive += cells[(ny * w + nx) as usize].open() as i32;
                }
            }
            let limit = if cell == Cell::Alive { shape.survival } else { shape.birth };
            next[index] = if alive >= limit { Cell::Alive } else { Cell::Dead };
        }
    }
    next
}
