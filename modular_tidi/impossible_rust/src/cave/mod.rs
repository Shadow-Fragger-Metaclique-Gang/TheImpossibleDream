pub mod bsp;
pub mod engine;
pub mod rng;

use crate::byond::{self, Args, Value};
use engine::{Params, Stack};

#[no_mangle]
pub unsafe extern "C" fn cave_generate(n: u32, v: *const Value) -> Value {
    let args = unsafe { Args::new(n, v) };
    byond::export(move || {
        let params = Params::parse(&args.text(0)?)?;
        let blocked = args.text(1)?;
        let stack = Stack::generate(&params, blocked.as_bytes())?;
        byond::string(&stack.encode())
    })
}
