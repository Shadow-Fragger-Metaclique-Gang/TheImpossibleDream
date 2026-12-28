use std::ffi::{c_char, c_void, CString};
use std::sync::OnceLock;

#[repr(C)]
#[derive(Clone, Copy, Default)]
pub struct Value {
    kind: u8,
    junk: [u8; 3],
    data: u32,
}

#[cfg(windows)]
mod host {
    use std::ffi::{c_char, c_void};

    pub const NAME: &str = "byondcore.dll";

    #[link(name = "kernel32")]
    extern "system" {
        fn GetModuleHandleA(name: *const c_char) -> *mut c_void;
        fn GetProcAddress(module: *mut c_void, name: *const c_char) -> *mut c_void;
    }

    pub unsafe fn open() -> *mut c_void {
        unsafe { GetModuleHandleA(c"byondcore.dll".as_ptr()) }
    }

    pub unsafe fn find(core: *mut c_void, name: *const c_char) -> *mut c_void {
        unsafe { GetProcAddress(core, name) }
    }
}

#[cfg(not(windows))]
mod host {
    use std::ffi::{c_char, c_int, c_void};

    pub const NAME: &str = "libbyond.so";
    const LAZY: c_int = 0x1;
    const NOLOAD: c_int = 0x4;

    #[link(name = "dl")]
    extern "C" {
        fn dlopen(name: *const c_char, flags: c_int) -> *mut c_void;
        fn dlsym(handle: *mut c_void, name: *const c_char) -> *mut c_void;
    }

    pub unsafe fn open() -> *mut c_void {
        let loaded = unsafe { dlopen(c"libbyond.so".as_ptr(), LAZY | NOLOAD) };
        if loaded.is_null() {
            unsafe { dlopen(std::ptr::null(), LAZY) }
        } else {
            loaded
        }
    }

    pub unsafe fn find(core: *mut c_void, name: *const c_char) -> *mut c_void {
        unsafe { dlsym(core, name) }
    }
}

struct Api {
    is_num: unsafe extern "C-unwind" fn(*const Value) -> bool,
    is_list: unsafe extern "C-unwind" fn(*const Value) -> bool,
    get_num: unsafe extern "C-unwind" fn(*const Value) -> f32,
    set_num: unsafe extern "C-unwind" fn(*mut Value, f32),
    set_str: unsafe extern "C-unwind" fn(*mut Value, *const c_char),
    create_list: unsafe extern "C-unwind" fn(*mut Value) -> bool,
    read_list: unsafe extern "C-unwind" fn(*const Value, *mut Value, *mut u32) -> bool,
    write_list: unsafe extern "C-unwind" fn(*const Value, *const Value, u32) -> bool,
    to_string: unsafe extern "C-unwind" fn(*const Value, *mut c_char, *mut u32) -> bool,
    get_version: unsafe extern "C-unwind" fn(*mut u32, *mut u32),
}

static API: OnceLock<Result<Api, String>> = OnceLock::new();

macro_rules! resolve {
    ($core:expr, $missing:expr, $name:literal) => {{
        let symbol = unsafe { host::find($core, concat!($name, "\0").as_ptr().cast()) };
        if symbol.is_null() {
            $missing.push($name);
        }
        symbol
    }};
}

unsafe fn cast<F: Copy>(symbol: *mut c_void) -> F {
    unsafe { std::mem::transmute_copy::<*mut c_void, F>(&symbol) }
}

fn load() -> Result<Api, String> {
    let core = unsafe { host::open() };
    if core.is_null() {
        return Err(format!("{} is not loaded in this process", host::NAME));
    }
    let mut missing: Vec<&str> = Vec::new();
    let symbols = [
        resolve!(core, missing, "ByondValue_IsNum"),
        resolve!(core, missing, "ByondValue_IsList"),
        resolve!(core, missing, "ByondValue_GetNum"),
        resolve!(core, missing, "ByondValue_SetNum"),
        resolve!(core, missing, "ByondValue_SetStr"),
        resolve!(core, missing, "Byond_CreateList"),
        resolve!(core, missing, "Byond_ReadList"),
        resolve!(core, missing, "Byond_WriteList"),
        resolve!(core, missing, "Byond_ToString"),
        resolve!(core, missing, "Byond_GetVersion"),
    ];
    if !missing.is_empty() {
        return Err(format!("{} is missing {}", host::NAME, missing.join(", ")));
    }
    unsafe {
        Ok(Api {
            is_num: cast(symbols[0]),
            is_list: cast(symbols[1]),
            get_num: cast(symbols[2]),
            set_num: cast(symbols[3]),
            set_str: cast(symbols[4]),
            create_list: cast(symbols[5]),
            read_list: cast(symbols[6]),
            write_list: cast(symbols[7]),
            to_string: cast(symbols[8]),
            get_version: cast(symbols[9]),
        })
    }
}

fn api() -> Result<&'static Api, String> {
    API.get_or_init(load).as_ref().map_err(Clone::clone)
}

pub fn null() -> Value {
    Value::default()
}

pub fn num(n: f32) -> Result<Value, String> {
    let mut v = Value::default();
    unsafe { (api()?.set_num)(&mut v, n) };
    Ok(v)
}

pub fn string(s: &str) -> Result<Value, String> {
    let text = CString::new(s.replace('\0', "")).map_err(|e| e.to_string())?;
    let mut v = Value::default();
    unsafe { (api()?.set_str)(&mut v, text.as_ptr()) };
    Ok(v)
}

pub fn list_of_nums(items: &[f32]) -> Result<Value, String> {
    let api = api()?;
    let mut list = Value::default();
    if !unsafe { (api.create_list)(&mut list) } {
        return Err("Byond_CreateList failed".into());
    }
    if items.is_empty() {
        return Ok(list);
    }
    let mut values = vec![Value::default(); items.len()];
    for (slot, n) in values.iter_mut().zip(items) {
        unsafe { (api.set_num)(slot, *n) };
    }
    let len = u32::try_from(values.len()).map_err(|e| e.to_string())?;
    if !unsafe { (api.write_list)(&list, values.as_ptr(), len) } {
        return Err("Byond_WriteList failed".into());
    }
    Ok(list)
}

pub fn version() -> Result<(u32, u32), String> {
    let (mut major, mut build) = (0u32, 0u32);
    unsafe { (api()?.get_version)(&mut major, &mut build) };
    Ok((major, build))
}

pub struct Args<'a> {
    values: &'a [Value],
}

impl<'a> Args<'a> {
    pub unsafe fn new(n: u32, v: *const Value) -> Self {
        let values = if n == 0 || v.is_null() {
            &[][..]
        } else {
            unsafe { std::slice::from_raw_parts(v, n as usize) }
        };
        Args { values }
    }

    pub fn len(&self) -> usize {
        self.values.len()
    }

    pub fn is_empty(&self) -> bool {
        self.values.is_empty()
    }

    pub fn num(&self, i: usize) -> Result<f32, String> {
        let api = api()?;
        let v = self
            .values
            .get(i)
            .ok_or_else(|| format!("missing argument {}", i + 1))?;
        if !unsafe { (api.is_num)(v) } {
            return Err(format!("argument {} is not a number", i + 1));
        }
        Ok(unsafe { (api.get_num)(v) })
    }

    pub fn text(&self, i: usize) -> Result<String, String> {
        let api = api()?;
        let v = self
            .values
            .get(i)
            .ok_or_else(|| format!("missing argument {}", i + 1))?;
        let mut len = 0u32;
        unsafe { (api.to_string)(v, std::ptr::null_mut(), &mut len) };
        if len == 0 {
            return Ok(String::new());
        }
        let mut buf = vec![0u8; len as usize];
        if !unsafe { (api.to_string)(v, buf.as_mut_ptr().cast(), &mut len) } {
            return Err(format!("argument {} could not be read as text", i + 1));
        }
        if let Some(end) = buf.iter().position(|b| *b == 0) {
            buf.truncate(end);
        }
        Ok(String::from_utf8_lossy(&buf).into_owned())
    }

    pub fn nums(&self, i: usize) -> Result<Vec<f32>, String> {
        let api = api()?;
        let v = self
            .values
            .get(i)
            .ok_or_else(|| format!("missing argument {}", i + 1))?;
        if !unsafe { (api.is_list)(v) } {
            return Err(format!("argument {} is not a list", i + 1));
        }
        let mut len = 0u32;
        if !unsafe { (api.read_list)(v, std::ptr::null_mut(), &mut len) } && len == 0 {
            return Err(format!("argument {} could not be read", i + 1));
        }
        let mut items = vec![Value::default(); len as usize];
        if len > 0 && !unsafe { (api.read_list)(v, items.as_mut_ptr(), &mut len) } {
            return Err(format!("argument {} could not be read", i + 1));
        }
        items.truncate(len as usize);
        Ok(items
            .iter()
            .map(|item| {
                if unsafe { (api.is_num)(item) } {
                    unsafe { (api.get_num)(item) }
                } else {
                    0.0
                }
            })
            .collect())
    }
}

pub fn export(body: impl FnOnce() -> Result<Value, String> + std::panic::UnwindSafe) -> Value {
    let outcome = std::panic::catch_unwind(body);
    let message = match outcome {
        Ok(Ok(v)) => return v,
        Ok(Err(e)) => format!("ERR:{e}"),
        Err(panic) => {
            let detail = panic
                .downcast_ref::<&str>()
                .map(|s| s.to_string())
                .or_else(|| panic.downcast_ref::<String>().cloned())
                .unwrap_or_else(|| "unknown".into());
            format!("ERR:panic:{detail}")
        }
    };
    string(&message).unwrap_or_else(|_| null())
}
