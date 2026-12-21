#![allow(non_snake_case)]
#![allow(clippy::missing_safety_doc)]

pub mod ai;
pub mod byond;
pub mod cave;
pub mod chart;
pub mod fire;
pub mod liquid;
pub mod minimap;
pub mod workers;

use byond::{Args, Value};

#[no_mangle]
pub unsafe extern "C" fn impossible_rust_version(n: u32, v: *const Value) -> Value {
    let _ = unsafe { Args::new(n, v) };
    byond::export(|| {
        let (major, build) = byond::version()?;
        byond::string(&format!("{} byond={major}.{build}", env!("CARGO_PKG_VERSION")))
    })
}

pub fn shutdown() -> usize {
    liquid::service::stop();
    fire::service::stop();
    ai::scheduler::stop();
    let stopped = workers::join_all();
    ai::scheduler::forget();
    stopped
}

#[no_mangle]
pub unsafe extern "C" fn impossible_rust_shutdown(n: u32, v: *const Value) -> Value {
    let _ = unsafe { Args::new(n, v) };
    byond::export(|| byond::num(shutdown() as f32))
}

#[no_mangle]
pub unsafe extern "C" fn keep_library_loaded(n: u32, v: *const Value) -> Value {
    let args = unsafe { Args::new(n, v) };
    byond::export(move || {
        workers::keep_loaded(&args.text(0)?)?;
        byond::string("ok")
    })
}
