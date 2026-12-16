pub mod engine;

use std::sync::{LazyLock, Mutex, MutexGuard};

use crate::byond::{self, Args, Value};
use crate::liquid::service;
use engine::FireEngine;

static FIRE: LazyLock<Mutex<Option<FireEngine>>> = LazyLock::new(|| Mutex::new(None));

fn fire() -> MutexGuard<'static, Option<FireEngine>> {
    FIRE.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

fn with_fire<T>(body: impl FnOnce(&mut FireEngine) -> Result<T, String>) -> Result<T, String> {
    let mut guard = fire();
    let engine = guard.as_mut().ok_or("state:fire not initialized")?;
    body(engine)
}

fn ok() -> Result<Value, String> {
    byond::string("ok")
}

macro_rules! export {
    ($name:ident, |$args:ident| $body:block) => {
        #[no_mangle]
        pub unsafe extern "C" fn $name(n: u32, v: *const Value) -> Value {
            let $args = unsafe { Args::new(n, v) };
            byond::export(move || $body)
        }
    };
}

export!(fire_init, |args| {
    let (w, h, zn) = (args.num(0)? as i32, args.num(1)? as i32, args.num(2)? as i32);
    let engine = FireEngine::new(w, h, zn).ok_or_else(|| format!("args:bad world size {w}x{h}x{zn}"))?;
    *fire() = Some(engine);
    ok()
});

export!(fire_grow, |args| {
    let zn = args.num(0)? as i32;
    with_fire(|engine| {
        engine
            .grow_z(zn)
            .then_some(())
            .ok_or_else(|| format!("args:cannot grow to {zn} z-levels"))
    })?;
    ok()
});

export!(fire_load_plane, |args| {
    let z = args.num(0)? as i32;
    let values = args.nums(1)?;
    with_fire(|engine| engine.load_plane(z, &values).map_err(|e| format!("args:{e}")))?;
    ok()
});

export!(fire_edit, |args| {
    let flat = args.nums(0)?;
    if !flat.len().is_multiple_of(5) {
        return Err("args:list length not a multiple of 5".into());
    }
    let applied = with_fire(|engine| Ok(engine.apply_edits(&flat)))?;
    byond::num(applied as f32)
});

export!(fire_config, |args| {
    let name = args.text(0)?;
    let value = args.num(1)?;
    with_fire(|engine| {
        engine
            .set_config(&name, value)
            .then_some(())
            .ok_or_else(|| format!("args:unknown config key \"{name}\""))
    })?;
    ok()
});

export!(fire_tick, |args| {
    let _ = args.len();
    let mut out = Vec::new();
    with_fire(|engine| {
        engine.tick(service::dousing, &mut out);
        Ok(())
    })?;
    byond::list_of_nums(&out)
});

export!(fire_get, |args| {
    let (x, y, z) = (args.num(0)? as i32, args.num(1)? as i32, args.num(2)? as i32);
    let props = with_fire(|engine| Ok(engine.props_at(x, y, z)))?;
    byond::list_of_nums(&props)
});

export!(fire_status, |args| {
    let _ = args.len();
    let text = with_fire(|engine| {
        Ok(format!(
            "active={};burnt={};rain={}",
            engine.active_count(),
            engine.burnt_count(),
            engine.raining() as i32
        ))
    })?;
    byond::string(&text)
});
