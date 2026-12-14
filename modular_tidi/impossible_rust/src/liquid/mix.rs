#[derive(Clone, Default)]
pub struct Mix(Vec<(u16, i16, i16)>);

impl Mix {
    fn find(&self, m: usize) -> Result<usize, usize> {
        self.0.binary_search_by_key(&(m as u16), |e| e.0)
    }

    fn slot(&mut self, m: usize) -> usize {
        match self.find(m) {
            Ok(i) => i,
            Err(i) => {
                self.0.insert(i, (m as u16, 0, 0));
                i
            }
        }
    }

    fn prune(&mut self, i: usize) {
        if self.0[i].1 == 0 && self.0[i].2 == 0 {
            self.0.remove(i);
        }
    }

    pub fn vol(&self, m: usize) -> i16 {
        self.find(m).map_or(0, |i| self.0[i].1)
    }

    pub fn buf(&self, m: usize) -> i16 {
        self.find(m).map_or(0, |i| self.0[i].2)
    }

    pub fn add_vol(&mut self, m: usize, d: i32) {
        if d == 0 {
            return;
        }
        let i = self.slot(m);
        self.0[i].1 = (self.0[i].1 as i32 + d) as i16;
        self.prune(i);
    }

    pub fn add_buf(&mut self, m: usize, d: i32) {
        if d == 0 {
            return;
        }
        let i = self.slot(m);
        self.0[i].2 = (self.0[i].2 as i32 + d) as i16;
        self.prune(i);
    }

    pub fn set_vol(&mut self, m: usize, v: i32) {
        if v == 0 && self.find(m).is_err() {
            return;
        }
        let i = self.slot(m);
        self.0[i].1 = v as i16;
        self.prune(i);
    }

    pub fn clear_vol(&mut self) {
        for e in &mut self.0 {
            e.1 = -e.2.min(0);
        }
        self.0.retain(|e| e.2 != 0);
    }

    pub fn available(&self, m: usize) -> i32 {
        self.find(m).map_or(0, |i| self.0[i].1 as i32 + (self.0[i].2 as i32).min(0))
    }

    pub fn reduce(&mut self, m: usize, amount: i32) -> i32 {
        let taken = amount.clamp(0, self.available(m).max(0));
        self.add_vol(m, -taken);
        taken
    }

    pub fn set_clamped(&mut self, m: usize, v: i32) {
        let buf = self.buf(m) as i32;
        let low = (-buf).clamp(0, i16::MAX as i32);
        let high = (i16::MAX as i32 - buf.max(0)).max(low);
        self.set_vol(m, v.clamp(low, high));
    }

    pub fn put(&mut self, m: usize, amount: i32) {
        let room = i16::MAX as i32 - self.vol(m) as i32 - (self.buf(m) as i32).max(0);
        self.add_vol(m, amount.clamp(0, room.max(0)));
    }

    pub fn commit(&mut self) {
        for e in &mut self.0 {
            e.1 = (e.1 as i32 + e.2 as i32) as i16;
            e.2 = 0;
        }
        self.0.retain(|e| e.1 != 0);
    }

    pub fn vol_sum(&self) -> i32 {
        self.0.iter().map(|e| e.1 as i32).sum()
    }

    pub fn mass(&self) -> i64 {
        self.0.iter().map(|e| e.1 as i64 + e.2 as i64).sum()
    }

    pub fn next_with_vol(&self, after: usize) -> Option<usize> {
        let start = match self.find(after) {
            Ok(i) => i + 1,
            Err(i) => i,
        };
        self.0[start..].iter().find(|e| e.1 > 0).map(|e| e.0 as usize)
    }

    pub fn next_with_mass(&self, after: usize) -> Option<usize> {
        let start = match self.find(after) {
            Ok(i) => i + 1,
            Err(i) => i,
        };
        self.0[start..]
            .iter()
            .find(|e| e.1 as i32 + e.2 as i32 > 0)
            .map(|e| e.0 as usize)
    }

    pub fn entries(&self) -> impl Iterator<Item = (usize, i16, i16)> + '_ {
        self.0.iter().map(|e| (e.0 as usize, e.1, e.2))
    }

    #[cfg(feature = "parity")]
    pub fn is_empty(&self) -> bool {
        self.0.is_empty()
    }
}
