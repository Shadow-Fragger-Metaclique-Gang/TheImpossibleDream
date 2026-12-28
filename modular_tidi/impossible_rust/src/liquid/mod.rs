pub mod engine;
pub mod grid;
mod mix;
pub mod service;

use crate::byond::{self, Args, Value};

fn coords(args: &Args, first: usize) -> Result<(i32, i32, i32), String> {
    Ok((
        args.num(first)? as i32,
        args.num(first + 1)? as i32,
        args.num(first + 2)? as i32,
    ))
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

export!(liquid_init, |args| {
    let (w, h, zn) = coords(&args, 0)?;
    service::init(w, h, zn, &args.nums(3)?)?;
    ok()
});

export!(liquid_grow, |args| {
    let zn = args.num(0)? as i32;
    let links = args.nums(1)?;
    service::with_idle_engine(|engine| {
        if !engine.grow_z(zn) {
            return Err(format!("args:cannot grow to {zn} z-levels"));
        }
        for link in links.as_chunks::<3>().0 {
            if !engine.grid.set_z_link(link[0] as i32, link[1] as i32, link[2] as i32) {
                return Err(format!("args:bad z link {} {} {}", link[0], link[1], link[2]));
            }
        }
        Ok(())
    })?;
    ok()
});

export!(liquid_load_plane, |args| {
    let z = args.num(0)? as i32;
    let values = args.nums(1)?;
    service::with_idle_engine(|engine| engine.grid.load_plane(z, &values).map_err(|e| format!("args:{e}")))?;
    ok()
});

export!(liquid_register_mat, |args| {
    let name = args.text(0)?;
    if name.is_empty() {
        return Err("args:empty material name".into());
    }
    let id = service::with_idle_engine(|engine| {
        engine
            .register_mat(&name)
            .ok_or_else(|| format!("mats:material budget ({}) exhausted", engine::MATS - 1))
    })?;
    byond::num(id as f32)
});

export!(liquid_mat_color, |args| {
    let id = args.num(0)? as i32;
    let rgb = args.num(1)? as u32;
    service::with_idle_engine(|engine| {
        engine
            .set_mat_color(id, rgb)
            .then_some(())
            .ok_or("args:unknown mat id".into())
    })?;
    ok()
});

export!(liquid_mat_flow, |args| {
    let id = args.num(0)? as i32;
    let permille = args.num(1)? as i32;
    if !(0..=1000).contains(&permille) {
        return Err("args:permille out of range (0..1000)".into());
    }
    service::with_idle_engine(|engine| {
        engine
            .set_mat_flow(id, permille as u16)
            .then_some(())
            .ok_or("args:unknown mat id".into())
    })?;
    ok()
});

export!(liquid_mat_douses, |args| {
    let id = args.num(0)? as i32;
    let douses = args.num(1)? != 0.0;
    service::set_mat_douses(id, douses)
        .then_some(())
        .ok_or("args:unknown mat id")?;
    ok()
});

export!(liquid_mat_tint, |args| {
    let id = args.num(0)? as i32;
    let tint = args.num(1)? as u8;
    service::set_mat_tint(id, tint)
        .then_some(())
        .ok_or("args:unknown mat id")?;
    ok()
});

export!(liquid_config, |args| {
    let name = args.text(0)?;
    let value = args.num(1)?;
    service::with_idle_engine(|engine| {
        engine
            .set_config(&name, value)
            .then_some(())
            .ok_or_else(|| format!("args:unknown config key \"{name}\""))
    })?;
    ok()
});

export!(liquid_edit, |args| {
    let applied = service::edit(&args.nums(0)?)?;
    byond::num(applied as f32)
});

export!(liquid_change, |args| {
    let op = args.num(0)? as i32;
    let (x, y, z) = coords(&args, 1)?;
    let moved = service::change(op, x, y, z, args.num(4)? as i32, args.num(5)? as i32)?;
    byond::num(moved as f32)
});

export!(liquid_tick_begin, |args| {
    let _ = args.len();
    byond::string(service::tick_begin()?)
});

export!(liquid_tick_collect, |args| {
    let _ = args.len();
    match service::tick_collect() {
        None => byond::list_of_nums(&[]),
        Some(Ok(out)) => byond::list_of_nums(&out),
        Some(Err(e)) => Err(e),
    }
});

export!(liquid_total, |args| {
    let (x, y, z) = coords(&args, 0)?;
    byond::num(service::total(x, y, z) as f32)
});

export!(liquid_get, |args| {
    let (x, y, z) = coords(&args, 0)?;
    byond::list_of_nums(&service::types_at(x, y, z))
});

export!(liquid_pool_cells, |args| {
    let (x, y, z) = coords(&args, 0)?;
    let mut out = Vec::new();
    service::with_idle_engine(|engine| {
        engine.pool_cells(x, y, z, &mut out);
        Ok(())
    })?;
    byond::list_of_nums(&out)
});

export!(liquid_pool_stats, |args| {
    let (x, y, z) = coords(&args, 0)?;
    let stats = service::with_idle_engine(|engine| Ok(engine.pool_stats(x, y, z)))?;
    byond::list_of_nums(&stats)
});

export!(liquid_pools, |args| {
    let limit = args.num(0)?.max(0.0) as usize;
    let mut out = Vec::new();
    service::with_idle_engine(|engine| {
        engine.pools(limit, &mut out);
        Ok(())
    })?;
    byond::list_of_nums(&out)
});

export!(liquid_status, |args| {
    let _ = args.len();
    let text = service::with_idle_engine(|engine| {
        Ok(format!(
            "active={};sleeping={};mats={};drained={};deficit={};backlog={};mass={}",
            engine.active_count(),
            engine.sleeping_count(),
            engine.mat_count(),
            engine.drained_mass(),
            engine.deficit(),
            engine.backlog_count(),
            engine.total_mass()
        ))
    })?;
    byond::string(&text)
});
