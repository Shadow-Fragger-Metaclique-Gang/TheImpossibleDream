pub const EDGE_MASK: u8 = 0x0F;
pub const BLOCKS: u8 = 0x10;
pub const OPENSPACE: u8 = 0x20;
pub const BREACHED: u8 = 0x40;
pub const TERRAIN_MASK: u8 = 0x7F;

pub const NORTH: u8 = 1;
pub const SOUTH: u8 = 2;
pub const EAST: u8 = 4;
pub const WEST: u8 = 8;
pub const CARDINALS: [u8; 4] = [NORTH, SOUTH, EAST, WEST];

pub fn step(dir: u8) -> (i32, i32) {
    let dx = if dir & EAST != 0 {
        1
    } else if dir & WEST != 0 {
        -1
    } else {
        0
    };
    let dy = if dir & NORTH != 0 {
        1
    } else if dir & SOUTH != 0 {
        -1
    } else {
        0
    };
    (dx, dy)
}

pub fn opposite(dir: u8) -> u8 {
    match dir {
        NORTH => SOUTH,
        SOUTH => NORTH,
        EAST => WEST,
        WEST => EAST,
        _ => 0,
    }
}

pub fn dir_between(fx: i32, fy: i32, tx: i32, ty: i32) -> u8 {
    let mut d = 0;
    if ty > fy {
        d |= NORTH;
    }
    if ty < fy {
        d |= SOUTH;
    }
    if tx > fx {
        d |= EAST;
    }
    if tx < fx {
        d |= WEST;
    }
    d
}

#[derive(Default)]
pub struct Grid {
    pub w: i32,
    pub h: i32,
    pub zn: i32,
    terrain: Vec<u8>,
    z_above: Vec<i32>,
    z_below: Vec<i32>,
}

impl Grid {
    pub fn new(w: i32, h: i32, zn: i32) -> Option<Grid> {
        if !(1..=4095).contains(&w) || !(1..=4095).contains(&h) || !(1..=127).contains(&zn) {
            return None;
        }
        Some(Grid {
            w,
            h,
            zn,
            terrain: vec![0; (w * h * zn) as usize],
            z_above: vec![0; zn as usize + 1],
            z_below: vec![0; zn as usize + 1],
        })
    }

    pub fn grow_z(&mut self, zn: i32) -> bool {
        if zn < self.zn || zn > 127 {
            return false;
        }
        self.terrain.resize((self.w * self.h * zn) as usize, 0);
        self.z_above.resize(zn as usize + 1, 0);
        self.z_below.resize(zn as usize + 1, 0);
        self.zn = zn;
        true
    }

    pub fn in_bounds(&self, x: i32, y: i32, z: i32) -> bool {
        x >= 1 && x <= self.w && y >= 1 && y <= self.h && z >= 1 && z <= self.zn
    }

    fn index(&self, x: i32, y: i32, z: i32) -> usize {
        (((z - 1) * self.h + (y - 1)) * self.w + (x - 1)) as usize
    }

    pub fn terrain(&self, x: i32, y: i32, z: i32) -> u8 {
        if self.in_bounds(x, y, z) {
            self.terrain[self.index(x, y, z)]
        } else {
            0
        }
    }

    pub fn set_terrain(&mut self, x: i32, y: i32, z: i32, value: u8) -> bool {
        if !self.in_bounds(x, y, z) {
            return false;
        }
        let i = self.index(x, y, z);
        self.terrain[i] = value & TERRAIN_MASK;
        true
    }

    pub fn load_plane(&mut self, z: i32, values: &[f32]) -> Result<(), String> {
        if z < 1 || z > self.zn {
            return Err(format!("z {z} out of bounds"));
        }
        let size = (self.w * self.h) as usize;
        if values.len() != size {
            return Err(format!("plane has {} values, expected {size}", values.len()));
        }
        let start = self.index(1, 1, z);
        for (slot, v) in self.terrain[start..start + size].iter_mut().zip(values) {
            *slot = (*v as i32 as u8) & TERRAIN_MASK;
        }
        Ok(())
    }

    pub fn set_z_link(&mut self, z: i32, above: i32, below: i32) -> bool {
        if z < 1 || z > self.zn || !(0..=self.zn).contains(&above) || !(0..=self.zn).contains(&below) {
            return false;
        }
        self.z_above[z as usize] = above;
        self.z_below[z as usize] = below;
        true
    }

    pub fn z_above(&self, z: i32) -> i32 {
        if z >= 1 && z <= self.zn {
            self.z_above[z as usize]
        } else {
            0
        }
    }

    pub fn z_below(&self, z: i32) -> i32 {
        if z >= 1 && z <= self.zn {
            self.z_below[z as usize]
        } else {
            0
        }
    }

    pub fn blocks_flow(&self, x: i32, y: i32, z: i32) -> bool {
        self.terrain(x, y, z) & BLOCKS != 0
    }

    pub fn is_openspace(&self, x: i32, y: i32, z: i32) -> bool {
        self.terrain(x, y, z) & OPENSPACE != 0
    }

    pub fn is_breached(&self, x: i32, y: i32, z: i32) -> bool {
        self.terrain(x, y, z) & BREACHED != 0
    }

    pub fn edge_blocked(&self, fx: i32, fy: i32, fz: i32, tx: i32, ty: i32, tz: i32) -> bool {
        let dir = dir_between(fx, fy, tx, ty);
        if dir == 0 {
            return false;
        }
        if self.terrain(fx, fy, fz) & EDGE_MASK & dir != 0 {
            return true;
        }
        self.terrain(tx, ty, tz) & EDGE_MASK & opposite(dir) != 0
    }
}
