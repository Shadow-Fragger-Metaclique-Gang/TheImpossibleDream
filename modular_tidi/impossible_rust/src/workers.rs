use std::ffi::{c_char, c_void, CString};
use std::sync::{Mutex, MutexGuard};
use std::thread::{Builder, JoinHandle};

#[cfg(windows)]
mod host {
    use std::ffi::{c_char, c_void};

    const PIN: u32 = 0x1;
    const FROM_ADDRESS: u32 = 0x4;

    #[link(name = "kernel32")]
    extern "system" {
        fn GetModuleHandleExA(flags: u32, name: *const c_char, module: *mut *mut c_void) -> i32;
        fn FreeLibrary(module: *mut c_void) -> i32;
    }

    pub unsafe fn hold(inside: *const c_char) -> *mut c_void {
        let mut module = std::ptr::null_mut();
        if unsafe { GetModuleHandleExA(FROM_ADDRESS, inside, &mut module) } == 0 {
            return std::ptr::null_mut();
        }
        module
    }

    pub unsafe fn release(module: *mut c_void) {
        unsafe { FreeLibrary(module) };
    }

    pub unsafe fn pin(name: *const c_char) -> bool {
        let mut module = std::ptr::null_mut();
        unsafe { GetModuleHandleExA(PIN, name, &mut module) != 0 }
    }
}

#[cfg(not(windows))]
mod host {
    use std::ffi::{c_char, c_int, c_void};

    const NOW: c_int = 0x2;
    const NODELETE: c_int = 0x1000;

    #[repr(C)]
    struct Found {
        file: *const c_char,
        base: *mut c_void,
        symbol: *const c_char,
        address: *mut c_void,
    }

    #[link(name = "dl")]
    extern "C" {
        fn dlopen(name: *const c_char, flags: c_int) -> *mut c_void;
        fn dlclose(handle: *mut c_void) -> c_int;
        fn dladdr(address: *const c_void, found: *mut Found) -> c_int;
    }

    pub unsafe fn hold(inside: *const c_char) -> *mut c_void {
        let mut found = Found { file: std::ptr::null(), base: std::ptr::null_mut(), symbol: std::ptr::null(), address: std::ptr::null_mut() };
        if unsafe { dladdr(inside.cast(), &mut found) } == 0 || found.file.is_null() {
            return std::ptr::null_mut();
        }
        unsafe { dlopen(found.file, NOW) }
    }

    pub unsafe fn release(module: *mut c_void) {
        unsafe { dlclose(module) };
    }

    pub unsafe fn pin(name: *const c_char) -> bool {
        !unsafe { dlopen(name, NOW | NODELETE) }.is_null()
    }
}

struct Hold(usize);

impl Hold {
    fn take() -> Result<Hold, String> {
        let module = unsafe { host::hold(Hold::take as *const () as *const c_char) };
        if module.is_null() {
            return Err(format!("library:{}", std::io::Error::last_os_error()));
        }
        Ok(Hold(module as usize))
    }
}

impl Drop for Hold {
    fn drop(&mut self) {
        unsafe { host::release(self.0 as *mut c_void) };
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
    if !unsafe { host::pin(name.as_ptr()) } {
        return Err(format!("library:{library}: {}", std::io::Error::last_os_error()));
    }
    Ok(())
}
