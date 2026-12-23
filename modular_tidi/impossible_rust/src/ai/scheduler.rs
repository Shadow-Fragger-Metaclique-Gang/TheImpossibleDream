use std::collections::{HashMap, HashSet};
use std::sync::atomic::{AtomicU32, Ordering};
use std::sync::mpsc::{channel, Receiver, Sender};
use std::sync::{Mutex, MutexGuard};

use super::grid::GridMirror;
use super::nav::{key, ABILITY_MASK, ABILITY_SHIFT};
use super::service::{self, blockers_near, claims_snapshot, export, snapshot, start_noticing};
use crate::byond::{self, Args, Value};
use crate::workers;

struct Job {
    id: u32,
    start: (i32, i32, i32),
    goal: (i32, i32, i32),
    max_cost: f32,
    profile: u32,
    min_dist: i32,
    claimer: u32,
    avoid: HashSet<u32>,
    use_blockers: bool,
}

const MAX_REQUEST_ID: u32 = 16_777_215;

static NEXT_ID: AtomicU32 = AtomicU32::new(1);
static QUEUE: Mutex<Option<Sender<Job>>> = Mutex::new(None);
static RESULTS: Mutex<Option<HashMap<u32, Option<Vec<f32>>>>> = Mutex::new(None);
static CANCELLED: Mutex<Option<HashSet<u32>>> = Mutex::new(None);

fn results() -> MutexGuard<'static, Option<HashMap<u32, Option<Vec<f32>>>>> {
    RESULTS.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

fn cancelled() -> MutexGuard<'static, Option<HashSet<u32>>> {
    CANCELLED.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

fn take_cancelled(id: u32) -> bool {
    cancelled().get_or_insert_with(HashSet::new).remove(&id)
}

pub fn next_request_id(id: u32) -> u32 {
    if (1..MAX_REQUEST_ID).contains(&id) {
        id + 1
    } else {
        1
    }
}

fn search(grid: &Option<GridMirror>, job: &Job) -> Vec<f32> {
    let Some(mirror) = grid.as_ref() else {
        return Vec::new();
    };
    service::search(mirror, &claims_snapshot(), job.start, job.goal, job.max_cost, job.profile, &job.avoid, job.min_dist, job.claimer)
}

fn work(jobs: Receiver<Job>) {
    let mut grid: Option<GridMirror> = None;
    let mut seen = 0u64;
    while let Ok(job) = jobs.recv() {
        if take_cancelled(job.id) {
            continue;
        }
        snapshot(&mut grid, &mut seen);
        let mut job = job;
        if job.use_blockers {
            blockers_near(job.start, job.goal, &mut job.avoid);
        }
        let path = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| search(&grid, &job))).unwrap_or_default();
        let mut guard = results();
        match guard.get_or_insert_with(HashMap::new).get_mut(&job.id) {
            Some(slot) => *slot = Some(path),
            None => {
                take_cancelled(job.id);
            }
        }
    }
}

fn queue() -> MutexGuard<'static, Option<Sender<Job>>> {
    QUEUE.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

fn enqueue(job: Job) -> Result<(), String> {
    let mut slot = queue();
    if let Some(sender) = slot.as_ref() {
        return sender.send(job).map_err(|_| "state:nav worker stopped".to_string());
    }
    let (sender, receiver) = channel();
    workers::spawn("impossible_nav", move || work(receiver))?;
    let sent = sender.send(job).map_err(|_| "state:nav worker stopped".to_string());
    *slot = Some(sender);
    sent
}

pub fn stop() {
    queue().take();
    let mut guard = results();
    let unfinished = guard.take().unwrap_or_default().into_iter().filter(|(_, path)| path.is_none());
    cancelled().get_or_insert_with(HashSet::new).extend(unfinished.map(|(id, _)| id));
}

pub fn forget() {
    results().take();
    cancelled().take();
}

#[allow(clippy::too_many_arguments)]
pub fn submit(start: (i32, i32, i32), goal: (i32, i32, i32), max_cost: f32, profile: u32, avoid: &[f32], min_dist: i32, claimer: u32, use_blockers: bool) -> Result<u32, String> {
    let id = match NEXT_ID.try_update(Ordering::Relaxed, Ordering::Relaxed, |id| Some(next_request_id(id))) {
        Ok(id) | Err(id) => id,
    };
    results().get_or_insert_with(HashMap::new).insert(id, None);
    start_noticing(profile, claimer);
    let job = Job {
        id,
        start,
        goal,
        max_cost,
        profile,
        min_dist,
        claimer,
        avoid: avoid.as_chunks::<3>().0.iter().map(|p| key(p[0] as i32, p[1] as i32, p[2] as i32)).collect(),
        use_blockers,
    };
    if let Err(e) = enqueue(job) {
        results().get_or_insert_with(HashMap::new).remove(&id);
        return Err(e);
    }
    Ok(id)
}

pub enum Poll {
    Pending,
    Done(Vec<f32>),
    Unknown,
}

pub fn poll(id: u32) -> Poll {
    let mut guard = results();
    let table = guard.get_or_insert_with(HashMap::new);
    match table.get(&id) {
        None => Poll::Unknown,
        Some(None) => Poll::Pending,
        Some(Some(_)) => match table.remove(&id) {
            Some(Some(path)) => Poll::Done(path),
            _ => Poll::Unknown,
        },
    }
}

pub fn cancel(id: u32) {
    let mut guard = results();
    if let Some(None) = guard.get_or_insert_with(HashMap::new).remove(&id) {
        cancelled().get_or_insert_with(HashSet::new).insert(id);
    }
    drop(guard);
}

fn coords(args: &Args, first: usize) -> Result<(i32, i32, i32), String> {
    Ok((args.num(first)? as i32, args.num(first + 1)? as i32, args.num(first + 2)? as i32))
}

export!(nav_path_submit, |args| {
    let start = coords(&args, 0)?;
    let goal = coords(&args, 3)?;
    let max_cost = args.num(6)?;
    let avoid = if args.len() > 8 { args.nums(8)? } else { Vec::new() };
    let min_dist = if args.len() > 9 { args.num(9)? as i32 } else { 0 };
    let claimer = if args.len() > 10 { args.num(10)? as u32 } else { 0 };
    let use_blockers = args.len() > 11 && args.num(11)? != 0.0;
    let abilities = if args.len() > 12 { args.num(12)? as u32 & ABILITY_MASK } else { 0 };
    let profile = args.num(7)? as u32 | abilities << ABILITY_SHIFT;
    byond::num(submit(start, goal, max_cost, profile, &avoid, min_dist, claimer, use_blockers)? as f32)
});

export!(nav_path_poll, |args| {
    match poll(args.num(0)? as u32) {
        Poll::Pending => byond::num(0.0),
        Poll::Done(path) => byond::list_of_nums(&path),
        Poll::Unknown => Ok(byond::null()),
    }
});

export!(nav_path_cancel, |args| {
    cancel(args.num(0)? as u32);
    byond::string("ok")
});
