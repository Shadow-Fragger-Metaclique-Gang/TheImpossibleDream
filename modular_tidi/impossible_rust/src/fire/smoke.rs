use super::engine::{FireEngine, BLOCKS, EXPOSED, IN_SMOKE, OPENSPACE, SMOKE_QUEUED};
use crate::liquid::engine::{key_x, key_y, key_z};

pub const MAX_SMOKE: i32 = 1000;
const CARDINAL: [(i32, i32); 4] = [(0, 1), (0, -1), (1, 0), (-1, 0)];

impl FireEngine {
    fn add_smoke(&mut self, k: u32, amount: i32) {
        let t = &self.tuning;
        let rising = [t.smoke_thin, t.smoke_medium, t.smoke_thick];
        let hold = t.smoke_hold.min(1.0);
        let (p, i) = self.index(k);
        let cell = &mut self.planes[p][i];
        let smoke = (cell.smoke as i32 + amount).clamp(0, MAX_SMOKE);
        cell.smoke = smoke as u16;
        let density = smoke as f32;
        while (cell.band as usize) < rising.len() && density >= rising[cell.band as usize] {
            cell.band += 1;
        }
        while cell.band > 0 && density < rising[cell.band as usize - 1] * hold {
            cell.band -= 1;
        }
        if smoke > 0 && cell.flags & IN_SMOKE == 0 {
            cell.flags |= IN_SMOKE;
            self.smoky.push(k);
        }
        if cell.band != cell.sent_band && cell.flags & SMOKE_QUEUED == 0 {
            cell.flags |= SMOKE_QUEUED;
            self.smoke_queue.push_back(k);
        }
        self.touched.push(k);
    }

    pub(super) fn emit_smoke(&mut self, k: u32, amount: f32) {
        let amount = amount.round() as i32;
        if amount <= 0 {
            return;
        }
        if !self.blocked(k) {
            self.add_smoke(k, amount);
            return;
        }
        let outlets = CARDINAL.map(|(dx, dy)| self.beside(k, dx, dy).filter(|n| !self.blocked(*n)));
        let count = outlets.iter().flatten().count() as i32;
        for n in outlets.into_iter().flatten() {
            self.add_smoke(n, amount / count);
        }
    }

    pub(super) fn drift_smoke(&mut self) {
        let t = &self.tuning;
        let flow = t.smoke_flow.min(0.24);
        let (rise, vent, settle) = (t.smoke_rise.min(1.0), t.smoke_vent.min(1.0), t.smoke_settle.min(1.0));
        let wind = [t.wind_y, -t.wind_y, t.wind_x, -t.wind_x].map(|along| along.max(0.0) * t.wind_smoke);
        let mut flows = std::mem::take(&mut self.flows);
        for &k in &self.smoky {
            let cell = self.at(k);
            let smoke = cell.smoke as i32;
            let exposed = cell.flags & EXPOSED != 0;
            let mut left = smoke;
            if let Some(up) = self.above(k) {
                let over = self.at(up);
                if over.flags & (OPENSPACE | BLOCKS) == OPENSPACE {
                    let moved = ((smoke as f32 * rise) as i32).min(MAX_SMOKE - over.smoke as i32);
                    if moved > 0 {
                        flows.push((up, moved));
                        left -= moved;
                    }
                }
            }
            let base = left;
            for (side, (dx, dy)) in CARDINAL.into_iter().enumerate() {
                let Some(n) = self.beside(k, dx, dy) else { continue };
                let next = self.at(n);
                if next.flags & BLOCKS != 0 {
                    continue;
                }
                let mut moved = ((base - next.smoke as i32).max(0) as f32 * flow) as i32;
                if exposed {
                    moved += (base as f32 * wind[side]) as i32;
                }
                let moved = moved.min(left);
                if moved > 0 {
                    flows.push((n, moved));
                    left -= moved;
                }
            }
            let fade = if exposed { vent } else { settle };
            left -= ((left as f32 * fade) as i32).max(1).min(left);
            flows.push((k, left - smoke));
        }
        for &(k, amount) in flows.iter().filter(|flow| flow.1 > 0) {
            self.at_mut(k).smoke += amount as u16;
        }
        for &(k, amount) in flows.iter().filter(|flow| flow.1 <= 0) {
            self.add_smoke(k, amount);
        }
        for &(k, _) in flows.iter().filter(|flow| flow.1 > 0) {
            self.add_smoke(k, 0);
        }
        flows.clear();
        self.flows = flows;
        let mut smoky = std::mem::take(&mut self.smoky);
        smoky.retain(|&k| {
            let cell = self.at_mut(k);
            if cell.smoke == 0 {
                cell.flags &= !IN_SMOKE;
            }
            cell.smoke > 0
        });
        self.smoky = smoky;
    }

    pub(super) fn report_smoke(&mut self, cap: usize, out: &mut Vec<f32>) {
        let head = out.len();
        out.push(0.0);
        while (out[head] as usize) < cap {
            let Some(k) = self.smoke_queue.pop_front() else { break };
            let cell = self.at_mut(k);
            cell.flags &= !SMOKE_QUEUED;
            if cell.sent_band == cell.band {
                continue;
            }
            cell.sent_band = cell.band;
            let band = cell.band as f32;
            out.extend_from_slice(&[key_x(k) as f32, key_y(k) as f32, key_z(k) as f32, band]);
            out[head] += 1.0;
        }
    }
}
