use std::sync::{Mutex, MutexGuard};

use super::bt::{intent, BehaviorTreeEvaluator, SYNC_FIELDS};
use super::service::{export, with_mirror};
use crate::byond::{self, Args, Value};

static EVALUATOR: Mutex<Option<BehaviorTreeEvaluator>> = Mutex::new(None);

fn evaluator() -> MutexGuard<'static, Option<BehaviorTreeEvaluator>> {
    EVALUATOR.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

fn with_evaluator<T>(body: impl FnOnce(&mut BehaviorTreeEvaluator) -> Result<T, String>) -> Result<T, String> {
    let mut guard = evaluator();
    body(guard.get_or_insert_with(BehaviorTreeEvaluator::default))
}

fn ok() -> Result<Value, String> {
    byond::string("ok")
}

pub fn reset() {
    let _ = with_evaluator(|vm| {
        vm.reset();
        Ok(())
    });
}

pub fn load_tree(flat: &[f32]) -> Result<i32, String> {
    if flat.is_empty() {
        return Err("args:expected the tree export list".into());
    }
    with_evaluator(|vm| match vm.load_tree(flat) {
        id if id < 1 => Err("tree:malformed tree export".into()),
        id => Ok(id),
    })
}

pub fn add_mob(mob: u32, tree: i32) -> Result<(), String> {
    with_evaluator(|vm| {
        if vm.add_mob(mob, tree) {
            Ok(())
        } else {
            Err(format!("args:unknown tree id {tree}"))
        }
    })
}

pub fn remove_mob(mob: u32) {
    let _ = with_evaluator(|vm| {
        vm.remove_mob(mob);
        Ok(())
    });
}

pub fn signal(flat: &[f32]) -> i32 {
    with_evaluator(|vm| Ok(vm.signal(flat))).unwrap_or(0)
}

pub fn begin(mob: u32, now: i32, sync: &[f32]) -> Result<Vec<f32>, String> {
    with_evaluator(|vm| {
        let mut out = Vec::with_capacity(12);
        let started = with_mirror(|grid| Ok(vm.begin(mob, now, sync, grid, &mut out)))?;
        if !started {
            return Err(format!("args:cannot begin a pass for mob {mob}"));
        }
        Ok(out)
    })
}

pub fn resume(mob: u32, now: i32, node: usize, result: i32, flags: i32) -> Result<Vec<f32>, String> {
    with_evaluator(|vm| {
        let mut out = Vec::with_capacity(12);
        let resumed = with_mirror(|grid| Ok(vm.resume(mob, now, node, result, flags, grid, &mut out)))?;
        if !resumed {
            return Err(format!("args:mob {mob} is not waiting on node {node}"));
        }
        Ok(out)
    })
}

const RESUME_STRIDE: usize = 4;

fn tag_intents(mob: u32, local: &[f32], out: &mut Vec<f32>) {
    for [node, kind, param] in local.as_chunks::<3>().0 {
        out.extend_from_slice(&[mob as f32, *node, *kind, *param]);
    }
}

pub fn begin_many(now: i32, flat: &[f32]) -> Result<Vec<f32>, String> {
    let stride = SYNC_FIELDS + 1;
    if flat.len() % stride != 0 {
        return Err(format!("args:begin batch length {} is not a multiple of {stride}", flat.len()));
    }
    with_evaluator(|vm| {
        let mut out = Vec::with_capacity(flat.len() / stride * 8);
        let mut local = Vec::with_capacity(12);
        with_mirror(|grid| {
            for entry in flat.chunks_exact(stride) {
                let mob = entry[0] as u32;
                local.clear();
                if vm.begin(mob, now, &entry[1..], grid, &mut local) {
                    tag_intents(mob, &local, &mut out);
                } else {
                    out.extend_from_slice(&[mob as f32, 0.0, intent::ERROR as f32, 0.0]);
                }
            }
            Ok(())
        })?;
        Ok(out)
    })
}

pub fn resume_many(now: i32, flat: &[f32]) -> Result<Vec<f32>, String> {
    if flat.len() % RESUME_STRIDE != 0 {
        return Err(format!("args:resume batch length {} is not a multiple of {RESUME_STRIDE}", flat.len()));
    }
    with_evaluator(|vm| {
        let mut out = Vec::with_capacity(flat.len() / RESUME_STRIDE * 8);
        let mut local = Vec::with_capacity(12);
        with_mirror(|grid| {
            for [mob, node, result, flags] in flat.as_chunks::<RESUME_STRIDE>().0 {
                let mob = *mob as u32;
                local.clear();
                if vm.resume(mob, now, *node as usize, *result as i32, *flags as i32, grid, &mut local) {
                    tag_intents(mob, &local, &mut out);
                } else {
                    out.extend_from_slice(&[mob as f32, 0.0, intent::ERROR as f32, 0.0]);
                }
            }
            Ok(())
        })?;
        Ok(out)
    })
}

pub fn counts() -> (i32, i32) {
    with_evaluator(|vm| Ok((vm.tree_count() - 1, vm.mob_count()))).unwrap_or((0, 0))
}

export!(bt_vm_reset, |_args| {
    reset();
    ok()
});

export!(bt_vm_load_tree, |args| {
    let id = load_tree(&args.nums(0)?)?;
    byond::num(id as f32)
});

export!(bt_vm_add_mob, |args| {
    add_mob(args.num(0)? as u32, args.num(1)? as i32)?;
    ok()
});

export!(bt_vm_remove_mob, |args| {
    remove_mob(args.num(0)? as u32);
    ok()
});

export!(bt_vm_signal, |args| {
    byond::num(signal(&args.nums(0)?) as f32)
});

export!(bt_vm_begin, |args| {
    let out = begin(args.num(0)? as u32, args.num(1)? as i32, &args.nums(2)?)?;
    byond::list_of_nums(&out)
});

export!(bt_vm_resume, |args| {
    let out = resume(args.num(0)? as u32, args.num(1)? as i32, args.num(2)? as usize, args.num(3)? as i32, args.num(4)? as i32)?;
    byond::list_of_nums(&out)
});

export!(bt_vm_begin_many, |args| {
    let out = begin_many(args.num(0)? as i32, &args.nums(1)?)?;
    byond::list_of_nums(&out)
});

export!(bt_vm_resume_many, |args| {
    let out = resume_many(args.num(0)? as i32, &args.nums(1)?)?;
    byond::list_of_nums(&out)
});
