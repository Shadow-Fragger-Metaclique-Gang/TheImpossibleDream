use std::ffi::{c_char, c_void, CString};
use std::sync::{Mutex, MutexGuard};
use std::thread::{Builder, JoinHandle};

const PIN: u32 = 0x1;
const FROM_ADDRESS: u32 = 0x4;

#[link(name = "kernel32")]
extern "system" {
    fn GetModuleHandleExA(flags: u32, name: *const c_char, module: *mut *mut c_void) -> i32;
    fn FreeLibrary(module: *mut c_void) -> i32;
}

struct Hold(usize);

impl Hold {
    fn take() -> Result<Hold, String> {
        let mut module = std::ptr::null_mut();
        let inside = Hold::take as *const () as *const c_char;
        if unsafe { GetModuleHandleExA(FROM_ADDRESS, inside, &mut module) } == 0 {
            return Err(format!("library:{}", std::io::Error::last_os_error()));
        }
        Ok(Hold(module as usize))
    }
}

impl Drop for Hold {
    fn drop(&mut self) {
        unsafe { FreeLibrary(self.0 as *mut c_void) };
    }
}

struct Worker {
    thread: JoinHandle<()>,
    hold: Hold,
}

static WORKERS: Mutex<Vec<Worker>> = Mutex::new(Vec::new());

fn workers() -> MutexGuard<'static, Vec<Worker>> {
    WORKERS.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

pub fn spawn(name: &str, body: impl FnOnce() + Send + 'static) -> Result<(), String> {
    let hold = Hold::take()?;
    let thread = Builder::new().name(name.into()).spawn(body).map_err(|e| format!("thread:{e}"))?;
    workers().push(Worker { thread, hold });
    Ok(())
}

pub fn join_all() -> usize {
    let stopped = std::mem::take(&mut *workers());
    let count = stopped.len();
    for Worker { thread, hold } in stopped {
        let _ = thread.join();
        drop(hold);
    }
    count
}

pub fn keep_loaded(library: &str) -> Result<(), String> {
    let name = CString::new(library).map_err(|e| e.to_string())?;
    let mut module = std::ptr::null_mut();
    if unsafe { GetModuleHandleExA(PIN, name.as_ptr(), &mut module) } == 0 {
        return Err(format!("library:{library}: {}", std::io::Error::last_os_error()));
    }
    Ok(())
}
