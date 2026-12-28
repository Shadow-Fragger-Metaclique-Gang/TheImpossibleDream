pub mod engine;
pub mod service;
mod smoke;
mod tuning;

use crate::byond::{self, Args, Value};

fn coords(args: &Args) -> Result<(i32, i32, i32), String> {
    Ok((args.num(0)? as i32, args.num(1)? as i32, args.num(2)? as i32))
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
    let (w, h, zn) = coords(&args)?;
    service::init(w, h, zn, &args.nums(3)?)?;
    ok()
});

export!(fire_grow, |args| {
    let zn = args.num(0)? as i32;
    let links = args.nums(1)?;
    service::with_idle_engine(|engine| {
        if !engine.grow_z(zn) {
            return Err(format!("args:cannot grow to {zn} z-levels"));
        }
        service::set_links(engine, &links)
    })?;
    ok()
});

export!(fire_load_plane, |args| {
    let z = args.num(0)? as i32;
    let values = args.nums(1)?;
    service::with_idle_engine(|engine| engine.load_plane(z, &values).map_err(|e| format!("args:{e}")))?;
    ok()
});

export!(fire_edit, |args| {
    byond::num(service::edit(args.nums(0)?)? as f32)
});

export!(fire_survey, |args| {
    byond::num(service::survey(args.nums(0)?)? as f32)
});

export!(fire_config, |args| {
    service::config(args.text(0)?, args.num(1)?)?;
    ok()
});

export!(fire_tick_begin, |args| {
    let _ = args.len();
    byond::string(service::tick_begin()?)
});

export!(fire_tick_collect, |args| {
    let _ = args.len();
    match service::tick_collect() {
        None => byond::list_of_nums(&[]),
        Some(result) => byond::list_of_nums(&result?),
    }
});

export!(fire_at, |args| {
    let (x, y, z) = coords(&args)?;
    byond::list_of_nums(&service::at(x, y, z))
});

export!(fire_get, |args| {
    let (x, y, z) = coords(&args)?;
    let props = service::with_idle_engine(|engine| Ok(engine.props_at(x, y, z)))?;
    byond::list_of_nums(&props)
});
