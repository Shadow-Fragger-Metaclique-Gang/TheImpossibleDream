use std::sync::atomic::{AtomicBool, AtomicU32, Ordering};
use std::sync::mpsc::{channel, Sender};
use std::sync::{Arc, LazyLock, Mutex, MutexGuard, TryLockError};

use super::engine::{CellView, FireEngine, EMBERS, SURVEY_ROW};
use crate::liquid::service as liquid;

pub const BUSY: &str = "busy:fire tick running";
const POISONED: &str = "state:fire engine failed during a tick, call fire_init again";
const UNINITIALIZED: &str = "state:fire not initialized";

const FUEL_BITS: u32 = 0xFFF;
const SMOKE_SHIFT: u32 = 12;
const SMOKE_BITS: u32 = 0x3FF;
const BAND_SHIFT: u32 = 22;
const LEVEL_SHIFT: u32 = 24;
const STORED_EMBERS: u32 = 7;

enum Staged {
    Edits(Vec<f32>),
    Surveys(Vec<f32>),
    Config(String, f32),
}

impl Staged {
    fn apply(self, engine: &mut FireEngine) -> usize {
        match self {
            Staged::Edits(flat) => engine.apply_edits(&flat),
            Staged::Surveys(flat) => engine.apply_surveys(&flat),
            Staged::Config(name, value) => engine.set_config(&name, value) as usize,
        }
    }
}

#[derive(Default)]
struct Published {
    size: (i32, i32, i32),
    cells: Vec<AtomicU32>,
}

impl Published {
    fn resized(&self, size: (i32, i32, i32)) -> Published {
        let mut cells: Vec<AtomicU32> = Vec::new();
        cells.resize_with((size.0 * size.1 * size.2) as usize, AtomicU32::default);
        if (self.size.0, self.size.1) == (size.0, size.1) {
            for (new, old) in cells.iter().zip(&self.cells) {
                new.store(old.load(Ordering::Relaxed), Ordering::Relaxed);
            }
        }
        Published { size, cells }
    }

    fn slot(&self, x: i32, y: i32, z: i32) -> Option<&AtomicU32> {
        let (w, h, zn) = self.size;
        let inside = (1..=w).contains(&x) && (1..=h).contains(&y) && (1..=zn).contains(&z);
        inside.then(|| &self.cells[(((z - 1) * h + (y - 1)) * w + (x - 1)) as usize])
    }
}

fn pack(view: CellView) -> u32 {
    (view.fuel as u32).min(FUEL_BITS)
        | (view.smoke as u32).min(SMOKE_BITS) << SMOKE_SHIFT
        | (view.band as u32) << BAND_SHIFT
        | (if view.level == EMBERS { STORED_EMBERS } else { view.level as u32 }) << LEVEL_SHIFT
}

struct Shared {
    engine: Mutex<Option<FireEngine>>,
    staged: Mutex<Vec<Staged>>,
    published: Mutex<Arc<Published>>,
    result: Mutex<Option<Result<(Vec<f32>, bool), String>>>,
    busy: AtomicBool,
    worker: Mutex<Option<Sender<()>>>,
}

static SHARED: LazyLock<Shared> = LazyLock::new(|| Shared {
    engine: Mutex::new(None),
    staged: Mutex::new(Vec::new()),
    published: Mutex::new(Arc::default()),
    result: Mutex::new(None),
    busy: AtomicBool::new(false),
    worker: Mutex::new(None),
});

fn relock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

fn published() -> Arc<Published> {
    relock(&SHARED.published).clone()
}

fn publish(engine: &mut FireEngine) {
    let mut board = published();
    if board.size != engine.size() {
        board = Arc::new(board.resized(engine.size()));
        *relock(&SHARED.published) = board.clone();
    }
    engine.publish(|x, y, z, view| {
        if let Some(slot) = board.slot(x, y, z) {
            slot.store(pack(view), Ordering::Relaxed);
        }
    });
}

fn drain_staged(engine: &mut FireEngine) {
    let staged = std::mem::take(&mut *relock(&SHARED.staged));
    for change in staged {
        change.apply(engine);
    }
}

fn idle_engine() -> Result<MutexGuard<'static, Option<FireEngine>>, String> {
    match SHARED.engine.try_lock() {
        Ok(guard) => Ok(guard),
        Err(TryLockError::WouldBlock) => Err(BUSY.into()),
        Err(TryLockError::Poisoned(_)) => Err(POISONED.into()),
    }
}

pub fn with_idle_engine<T>(body: impl FnOnce(&mut FireEngine) -> Result<T, String>) -> Result<T, String> {
    let mut guard = idle_engine()?;
    let engine = guard.as_mut().ok_or(UNINITIALIZED)?;
    drain_staged(engine);
    let out = body(engine);
    publish(engine);
    out
}

pub fn set_links(engine: &mut FireEngine, links: &[f32]) -> Result<(), String> {
    for link in links.as_chunks::<3>().0 {
        if !engine.set_z_link(link[0] as i32, link[1] as i32, link[2] as i32) {
            return Err(format!("args:bad z link {} {} {}", link[0], link[1], link[2]));
        }
    }
    Ok(())
}

pub fn init(w: i32, h: i32, zn: i32, links: &[f32]) -> Result<(), String> {
    let mut engine = FireEngine::new(w, h, zn).ok_or_else(|| format!("args:bad world size {w}x{h}x{zn}"))?;
    set_links(&mut engine, links)?;
    let mut guard = match SHARED.engine.try_lock() {
        Ok(guard) => guard,
        Err(TryLockError::Poisoned(poisoned)) => {
            SHARED.engine.clear_poison();
            poisoned.into_inner()
        }
        Err(TryLockError::WouldBlock) => return Err(BUSY.into()),
    };
    relock(&SHARED.staged).clear();
    *relock(&SHARED.published) = Arc::new(Published::default().resized(engine.size()));
    *relock(&SHARED.result) = None;
    *guard = Some(engine);
    Ok(())
}

fn change(staged: Staged, count: usize) -> Result<usize, String> {
    let mut guard = match idle_engine() {
        Err(e) if e == BUSY => {
            relock(&SHARED.staged).push(staged);
            return Ok(count);
        }
        other => other?,
    };
    let engine = guard.as_mut().ok_or(UNINITIALIZED)?;
    drain_staged(engine);
    let applied = staged.apply(engine);
    publish(engine);
    Ok(applied)
}

pub fn edit(flat: Vec<f32>) -> Result<usize, String> {
    if !flat.len().is_multiple_of(5) {
        return Err("args:list length not a multiple of 5".into());
    }
    let count = flat.len() / 5;
    change(Staged::Edits(flat), count)
}

pub fn survey(flat: Vec<f32>) -> Result<usize, String> {
    if !flat.len().is_multiple_of(SURVEY_ROW) {
        return Err(format!("args:list length not a multiple of {SURVEY_ROW}"));
    }
    let count = flat.len() / SURVEY_ROW;
    change(Staged::Surveys(flat), count)
}

pub fn config(name: String, value: f32) -> Result<(), String> {
    if !FireEngine::accepts_config(&name, value) {
        return Err(format!("args:bad config \"{name}\" = {value}"));
    }
    change(Staged::Config(name, value), 1).map(|_| ())
}

pub fn at(x: i32, y: i32, z: i32) -> [f32; 4] {
    let packed = match published().slot(x, y, z) {
        Some(slot) => slot.load(Ordering::Relaxed),
        None => return [0.0; 4],
    };
    let level = match packed >> LEVEL_SHIFT {
        STORED_EMBERS => EMBERS,
        stored => stored as i32,
    };
    [
        level as f32,
        (packed & FUEL_BITS) as f32,
        (packed >> BAND_SHIFT & 3) as f32,
        (packed >> SMOKE_SHIFT & SMOKE_BITS) as f32,
    ]
}

fn run_tick() {
    let outcome = std::panic::catch_unwind(|| -> Result<(Vec<f32>, bool), String> {
        let mut guard = SHARED.engine.lock().map_err(|_| POISONED.to_string())?;
        let engine = guard.as_mut().ok_or(UNINITIALIZED)?;
        drain_staged(engine);
        engine.step(liquid::dousing);
        let mut out = Vec::new();
        engine.report(&mut out);
        publish(engine);
        Ok((out, engine.is_idle()))
    });
    let result = outcome.unwrap_or_else(|_| Err("panic:fire tick panicked".into()));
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
        .name("fire-sim".into())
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
    if SHARED.busy.load(Ordering::Acquire) || relock(&SHARED.result).is_some() {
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
        return Err("thread:fire worker stopped".into());
    }
    Ok("ok")
}

pub fn tick_collect() -> Option<Result<Vec<f32>, String>> {
    let result = relock(&SHARED.result).take()?;
    Some(result.map(|(mut out, idle)| {
        let settled = idle && relock(&SHARED.staged).is_empty();
        out.push(if settled { 1.0 } else { 0.0 });
        out
    }))
}

#[cfg(feature = "parity")]
pub fn wait_idle_for_tests() {
    while SHARED.busy.load(Ordering::Acquire) {
        std::thread::yield_now();
    }
}

#[cfg(feature = "parity")]
pub fn hold_engine_for_tests() -> MutexGuard<'static, Option<FireEngine>> {
    relock(&SHARED.engine)
}
