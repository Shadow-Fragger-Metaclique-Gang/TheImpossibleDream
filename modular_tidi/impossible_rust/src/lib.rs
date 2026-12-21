#![allow(non_snake_case)]
#![allow(clippy::missing_safety_doc)]

pub mod ai;
pub mod byond;
pub mod cave;
pub mod fire;
pub mod liquid;
pub mod minimap;

use byond::{Args, Value};

#[no_mangle]
pub unsafe extern "C" fn impossible_rust_version(n: u32, v: *const Value) -> Value {
    let _ = unsafe { Args::new(n, v) };
    byond::export(|| {
        let (major, build) = byond::version()?;
        byond::string(&format!("{} byond={major}.{build}", env!("CARGO_PKG_VERSION")))
    })
}
