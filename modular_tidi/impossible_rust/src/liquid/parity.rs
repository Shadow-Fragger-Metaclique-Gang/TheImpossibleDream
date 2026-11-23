use std::fmt::Write;

use super::{key, Engine, MATS};

impl Engine {
    pub fn parity_dump(&self) -> String {
        let mut s = String::new();
        for z in 1..=self.grid.zn {
            for y in 1..=self.grid.h {
                for x in 1..=self.grid.w {
                    let c = self.cell(key(x, y, z));
                    let any = c.fluidsum != 0
                        || c.buf_sum != 0
                        || c.moved
                        || c.is_source
                        || c.is_sink
                        || c.flow_dir != 0
                        || c.pressure_mask != 0
                        || c.vis_band != 0
                        || c.vis_mat != 0
                        || c.production != 0
                        || c.absorption != 0
                        || (1..MATS).any(|m| c.vol[m] != 0 || c.buf[m] != 0);
                    if !any {
                        continue;
                    }
                    let _ = write!(
                        s,
                        "C {x} {y} {z} {} {} {} {} {} {} {} {} {} {} {} {} |",
                        c.fluidsum,
                        c.buf_sum,
                        c.moved as i32,
                        c.is_source as i32,
                        c.source_mat,
                        c.production,
                        c.is_sink as i32,
                        c.absorption,
                        c.flow_dir,
                        c.pressure_mask,
                        c.vis_band,
                        c.vis_mat
                    );
                    for m in 1..MATS {
                        if c.vol[m] != 0 || c.buf[m] != 0 {
                            let _ = write!(s, " {m}:{}:{}", c.vol[m], c.buf[m]);
                        }
                    }
                    s.push('\n');
                }
            }
        }
        let keys = |tag: char, items: Vec<u32>| {
            let mut line = tag.to_string();
            for k in items {
                let _ = write!(line, " {k}");
            }
            line.push('\n');
            line
        };
        s += &keys('A', self.active.iter().copied().collect());
        s += &keys('Z', self.sleeping.iter().copied().collect());
        s += &keys('W', self.wet.iter().copied().collect());
        s += &keys('Q', self.report_queue.iter().copied().collect());
        let mut reported: Vec<(u32, i32)> = self.last_reported.iter().map(|(k, v)| (*k, *v)).collect();
        reported.sort();
        s.push('L');
        for (k, v) in reported {
            let _ = write!(s, " {k}:{v}");
        }
        s.push('\n');
        s.push('B');
        for (k, v) in &self.band_pending {
            let _ = write!(s, " {k}:{v}");
        }
        s.push('\n');
        let _ = writeln!(s, "S {} {} {}", self.drained_mass, self.total_mass(), self.tick_count);
        s
    }
}
