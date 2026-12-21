use std::collections::{HashMap, HashSet};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{channel, Sender};
use std::sync::{LazyLock, Mutex, MutexGuard, TryLockError};

use super::engine::{self, key, Engine, MAX, OP_PUT, OP_TAKE};
use super::grid::Grid;
use crate::minimap::{self, tint};

pub const BUSY: &str = "busy:liquid tick running";
const POISONED: &str = "state:engine failed during a tick, call liquid_init again";
const UNINITIALIZED: &str = "state:liquids not initialized";

#[derive(Default)]
struct Staged {
    edits: Vec<f32>,
    escrow: HashMap<(u32, u16), i32>,
}

type CellTypes = (i32, Vec<(u16, i16)>);

#[derive(Default)]
struct Snapshot {
    cells: HashMap<u32, CellTypes>,
    size: (i32, i32, i32),
    mats: usize,
    non_dousing: HashSet<u16>,
    tints: HashMap<u16, u8>,
}

impl Snapshot {
    fn shape(&mut self, engine: &Engine) {
        self.size = (engine.grid.w, engine.grid.h, engine.grid.zn);
        self.mats = engine.mat_count();
    }

    fn in_bounds(&self, x: i32, y: i32, z: i32) -> bool {
        (1..=self.size.0).contains(&x) && (1..=self.size.1).contains(&y) && (1..=self.size.2).contains(&z)
    }

    fn has_mat(&self, mat: i32) -> bool {
        mat >= 1 && mat as usize <= self.mats
    }

    fn tint_of(&self, types: &[(u16, i16)]) -> u8 {
        types
            .iter()
            .max_by_key(|(_, amount)| *amount)
            .and_then(|(mat, _)| self.tints.get(mat))
            .copied()
            .unwrap_or(tint::WATER)
    }

    fn accepts(&self, chunk: &[f32; 6]) -> bool {
        self.in_bounds(chunk[1] as i32, chunk[2] as i32, chunk[3] as i32)
            && engine::accepts_edit(chunk[0] as i32, self.has_mat(chunk[4] as i32), chunk[5] as i32)
    }
}

struct Shared {
    engine: Mutex<Option<Engine>>,
    staged: Mutex<Staged>,
    snapshot: Mutex<Snapshot>,
    result: Mutex<Option<Result<Vec<f32>, String>>>,
    busy: AtomicBool,
    worker: Mutex<Option<Sender<()>>>,
}

static SHARED: LazyLock<Shared> = LazyLock::new(|| Shared {
    engine: Mutex::new(None),
    staged: Mutex::new(Staged::default()),
    snapshot: Mutex::new(Snapshot::default()),
    result: Mutex::new(None),
    busy: AtomicBool::new(false),
    worker: Mutex::new(None),
});

fn relock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

fn publish(engine: &mut Engine) {
    let updates: Vec<(u32, CellTypes)> = engine
        .take_dirty()
        .into_iter()
        .map(|k| (k, engine.cell_snapshot(k)))
        .collect();
    let mut snapshot = relock(&SHARED.snapshot);
    snapshot.shape(engine);
    let soaked: Vec<(u32, i32, u8)> = updates.iter().map(|(k, entry)| (*k, entry.0, snapshot.tint_of(&entry.1))).collect();
    for (k, entry) in updates {
        if entry.0 == 0 && entry.1.is_empty() {
            snapshot.cells.remove(&k);
        } else {
            snapshot.cells.insert(k, entry);
        }
    }
    drop(snapshot);
    if !soaked.is_empty() {
        minimap::soak(&soaked);
    }
}

pub fn wet_cells() -> Vec<(u32, i32, u8)> {
    let snapshot = relock(&SHARED.snapshot);
    snapshot.cells.iter().map(|(k, entry)| (*k, entry.0, snapshot.tint_of(&entry.1))).collect()
}

fn drain_staged(engine: &mut Engine) {
    let mut staged = relock(&SHARED.staged);
    if !staged.edits.is_empty() {
        let edits = std::mem::take(&mut staged.edits);
        engine.apply_edits(&edits);
    }
    publish(engine);
    staged.escrow.clear();
}

fn idle_engine() -> Result<MutexGuard<'static, Option<Engine>>, String> {
    match SHARED.engine.try_lock() {
        Ok(guard) => Ok(guard),
        Err(TryLockError::WouldBlock) => Err(BUSY.into()),
        Err(TryLockError::Poisoned(_)) => Err(POISONED.into()),
    }
}

pub fn with_idle_engine<T>(body: impl FnOnce(&mut Engine) -> Result<T, String>) -> Result<T, String> {
    let mut guard = idle_engine()?;
    let engine = guard.as_mut().ok_or(UNINITIALIZED)?;
    drain_staged(engine);
    let out = body(engine);
    publish(engine);
    out
}

pub fn init(w: i32, h: i32, zn: i32, links: &[f32]) -> Result<(), String> {
    let mut grid = Grid::new(w, h, zn).ok_or_else(|| format!("args:bad world size {w}x{h}x{zn}"))?;
    for link in links.as_chunks::<3>().0 {
        if !grid.set_z_link(link[0] as i32, link[1] as i32, link[2] as i32) {
            return Err(format!("args:bad z link {} {} {}", link[0], link[1], link[2]));
        }
    }
    let engine = Engine::new(grid);
    let mut shaped = Snapshot::default();
    shaped.shape(&engine);
    let mut guard = match SHARED.engine.try_lock() {
        Ok(guard) => guard,
        Err(TryLockError::Poisoned(poisoned)) => {
            SHARED.engine.clear_poison();
            poisoned.into_inner()
        }
        Err(TryLockError::WouldBlock) => return Err(BUSY.into()),
    };
    *guard = Some(engine);
    *relock(&SHARED.staged) = Staged::default();
    *relock(&SHARED.snapshot) = shaped;
    *relock(&SHARED.result) = None;
    Ok(())
}

pub fn edit(flat: &[f32]) -> Result<usize, String> {
    if !flat.len().is_multiple_of(6) {
        return Err("args:list length not a multiple of 6".into());
    }
    match with_idle_engine(|engine| Ok(engine.apply_edits(flat))) {
        Err(e) if e == BUSY => {
            let mut staged = relock(&SHARED.staged);
            let snapshot = relock(&SHARED.snapshot);
            let accepted = flat.as_chunks::<6>().0.iter().filter(|chunk| snapshot.accepts(chunk)).count();
            drop(snapshot);
            staged.edits.extend_from_slice(flat);
            Ok(accepted)
        }
        other => other,
    }
}

fn adjusted_amount(staged: &Staged, snapshot: &Snapshot, k: u32, mat: u16) -> (i32, i32) {
    let (total, types) = snapshot
        .cells
        .get(&k)
        .map(|(t, v)| (*t, v.as_slice()))
        .unwrap_or((0, &[]));
    let base = types.iter().find(|(m, _)| *m == mat).map_or(0, |(_, a)| *a as i32);
    let pending: i32 = staged
        .escrow
        .iter()
        .filter(|((ek, _), _)| *ek == k)
        .map(|(_, d)| *d)
        .sum();
    let mine = staged.escrow.get(&(k, mat)).copied().unwrap_or(0);
    (base + mine, total + pending)
}

pub fn change(op: i32, x: i32, y: i32, z: i32, mat: i32, amount: i32) -> Result<i32, String> {
    if op != OP_TAKE && op != OP_PUT {
        return Err("args:liquid_change takes the take or put op".into());
    }
    if amount <= 0 || !(1..engine::MATS as i32).contains(&mat) {
        return Ok(0);
    }
    let idle = with_idle_engine(|engine| {
        if !engine.ready() || !engine.grid.in_bounds(x, y, z) || !engine.has_mat(mat) {
            return Ok(0);
        }
        let moved = if op == OP_TAKE {
            amount.min(engine.amount(x, y, z, mat as usize))
        } else {
            amount.min(MAX - engine.total(x, y, z))
        };
        if moved > 0 {
            engine.apply_edits(&[op as f32, x as f32, y as f32, z as f32, mat as f32, moved as f32]);
        }
        Ok(moved.max(0))
    });
    match idle {
        Err(e) if e == BUSY => {}
        other => return other,
    }
    let k = key(x, y, z);
    let mut staged = relock(&SHARED.staged);
    let snapshot = relock(&SHARED.snapshot);
    if !snapshot.in_bounds(x, y, z) || !snapshot.has_mat(mat) {
        return Ok(0);
    }
    let (have, total) = adjusted_amount(&staged, &snapshot, k, mat as u16);
    drop(snapshot);
    let moved = if op == OP_TAKE {
        amount.min(have)
    } else {
        amount.min(MAX - total)
    }
    .max(0);
    if moved > 0 {
        staged
            .edits
            .extend_from_slice(&[op as f32, x as f32, y as f32, z as f32, mat as f32, moved as f32]);
        *staged.escrow.entry((k, mat as u16)).or_insert(0) += if op == OP_TAKE { -moved } else { moved };
    }
    Ok(moved)
}

pub fn types_at(x: i32, y: i32, z: i32) -> Vec<f32> {
    let k = key(x, y, z);
    let staged = relock(&SHARED.staged);
    let snapshot = relock(&SHARED.snapshot);
    let mut amounts: Vec<(u16, i32)> = snapshot
        .cells
        .get(&k)
        .map(|(_, types)| types.iter().map(|(m, a)| (*m, *a as i32)).collect())
        .unwrap_or_default();
    for ((ek, m), delta) in staged.escrow.iter() {
        if *ek != k {
            continue;
        }
        match amounts.iter_mut().find(|(am, _)| am == m) {
            Some(entry) => entry.1 += delta,
            None => amounts.push((*m, *delta)),
        }
    }
    amounts.sort();
    amounts
        .into_iter()
        .filter(|(_, a)| *a > 0)
        .flat_map(|(m, a)| [m as f32, a as f32])
        .collect()
}

pub fn total(x: i32, y: i32, z: i32) -> i32 {
    let k = key(x, y, z);
    let staged = relock(&SHARED.staged);
    let snapshot = relock(&SHARED.snapshot);
    adjusted_amount(&staged, &snapshot, k, 0).1
}

pub fn set_mat_douses(mat: i32, douses: bool) -> bool {
    let mut snapshot = relock(&SHARED.snapshot);
    if !snapshot.has_mat(mat) {
        return false;
    }
    if douses {
        snapshot.non_dousing.remove(&(mat as u16));
    } else {
        snapshot.non_dousing.insert(mat as u16);
    }
    true
}

pub fn set_mat_tint(mat: i32, tint: u8) -> bool {
    let mut snapshot = relock(&SHARED.snapshot);
    if !snapshot.has_mat(mat) {
        return false;
    }
    snapshot.tints.insert(mat as u16, tint);
    true
}

pub fn dousing(x: i32, y: i32, z: i32) -> i32 {
    let k = key(x, y, z);
    let staged = relock(&SHARED.staged);
    let snapshot = relock(&SHARED.snapshot);
    let douses = |mat: &u16| !snapshot.non_dousing.contains(mat);
    let settled: i32 = snapshot.cells.get(&k).map_or(0, |(_, types)| {
        types.iter().filter(|(m, _)| douses(m)).map(|(_, a)| *a as i32).sum()
    });
    let pending: i32 = staged
        .escrow
        .iter()
        .filter(|((ek, m), _)| *ek == k && douses(m))
        .map(|(_, d)| *d)
        .sum();
    settled + pending
}

fn run_tick() {
    let outcome = std::panic::catch_unwind(|| -> Result<Vec<f32>, String> {
        let mut guard = SHARED.engine.lock().map_err(|_| POISONED.to_string())?;
        let engine = guard.as_mut().ok_or(UNINITIALIZED)?;
        drain_staged(engine);
        let mut out = Vec::new();
        engine.tick(&mut out);
        publish(engine);
        out.push(if engine.is_idle() { 1.0 } else { 0.0 });
        Ok(out)
    });
    let result = outcome.unwrap_or_else(|_| Err("panic:liquid tick panicked".into()));
    *relock(&SHARED.result) = Some(result);
    SHARED.busy.store(false, Ordering::Release);
}

fn worker() -> Result<Sender<()>, String> {
    let mut slot = relock(&SHARED.worker);
    if let Some(sender) = slot.as_ref() {
        return Ok(sender.clone());
    }
    let (sender, receiver) = channel::<()>();
    std::thread::Builder::new()
        .name("liquid-sim".into())
        .spawn(move || {
            while receiver.recv().is_ok() {
                run_tick();
            }
        })
        .map_err(|e| format!("thread:{e}"))?;
    *slot = Some(sender.clone());
    Ok(sender)
}

pub fn tick_begin() -> Result<&'static str, String> {
    if SHARED.busy.load(Ordering::Acquire) {
        return Ok("pending");
    }
    match idle_engine() {
        Ok(guard) if guard.is_none() => return Err(UNINITIALIZED.into()),
        Ok(_) => {}
        Err(e) if e == BUSY => return Ok("pending"),
        Err(e) => return Err(e),
    }
    let sender = worker()?;
    SHARED.busy.store(true, Ordering::Release);
    if sender.send(()).is_err() {
        SHARED.busy.store(false, Ordering::Release);
        *relock(&SHARED.worker) = None;
        return Err("thread:liquid worker stopped".into());
    }
    Ok("ok")
}

pub fn tick_collect() -> Option<Result<Vec<f32>, String>> {
    relock(&SHARED.result).take()
}

#[cfg(feature = "parity")]
pub fn wait_idle_for_tests() {
    while SHARED.busy.load(Ordering::Acquire) {
        std::thread::yield_now();
    }
}

#[cfg(feature = "parity")]
pub fn hold_engine_for_tests() -> MutexGuard<'static, Option<Engine>> {
    relock(&SHARED.engine)
}
