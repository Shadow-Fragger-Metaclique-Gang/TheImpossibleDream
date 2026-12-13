use std::collections::{HashMap, HashSet};
use std::sync::atomic::{AtomicU32, Ordering};
use std::sync::mpsc::{channel, Receiver, Sender};
use std::sync::{Mutex, MutexGuard, OnceLock};
use std::thread;

use super::grid::GridMirror;
use super::nav::{find_path_stopping, key, PathProfile, StopRule};
use super::service::{blockers_near, claims_snapshot, export, snapshot};
use crate::byond::{self, Args, Value};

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
static QUEUE: OnceLock<Mutex<Sender<Job>>> = OnceLock::new();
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
    let claims = claims_snapshot();
    let rule = StopRule {
        min_dist: job.min_dist,
        claims: &claims,
        claimer: job.claimer,
    };
    find_path_stopping(
        mirror,
        job.start.0,
        job.start.1,
        job.start.2,
        job.goal.0,
        job.goal.1,
        job.goal.2,
        job.max_cost,
        &PathProfile::unpack(job.profile),
        &job.avoid,
        (job.min_dist > 0).then_some(&rule),
    )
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
        let path = search(&grid, &job);
        let mut guard = results();
        match guard.get_or_insert_with(HashMap::new).get_mut(&job.id) {
            Some(slot) => *slot = Some(path),
            None => {
                take_cancelled(job.id);
            }
        }
    }
}

fn queue() -> &'static Mutex<Sender<Job>> {
    QUEUE.get_or_init(|| {
        let (sender, receiver) = channel();
        thread::Builder::new()
            .name("impossible_nav".into())
            .spawn(move || work(receiver))
            .expect("nav worker thread");
        Mutex::new(sender)
    })
}

#[allow(clippy::too_many_arguments)]
pub fn submit(start: (i32, i32, i32), goal: (i32, i32, i32), max_cost: f32, profile: u32, avoid: &[f32], min_dist: i32, claimer: u32, use_blockers: bool) -> Result<u32, String> {
    let id = match NEXT_ID.try_update(Ordering::Relaxed, Ordering::Relaxed, |id| Some(next_request_id(id))) {
        Ok(id) | Err(id) => id,
    };
    results().get_or_insert_with(HashMap::new).insert(id, None);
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
    if queue().lock().unwrap_or_else(|poisoned| poisoned.into_inner()).send(job).is_err() {
        results().get_or_insert_with(HashMap::new).remove(&id);
        return Err("state:nav worker stopped".to_string());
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
    let profile = args.num(7)? as u32;
    let avoid = if args.len() > 8 { args.nums(8)? } else { Vec::new() };
    let min_dist = if args.len() > 9 { args.num(9)? as i32 } else { 0 };
    let claimer = if args.len() > 10 { args.num(10)? as u32 } else { 0 };
    let use_blockers = args.len() > 11 && args.num(11)? != 0.0;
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
