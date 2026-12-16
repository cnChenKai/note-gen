//! V-03 C ABI exposed to the C++ N-API shim (see ../entry/src/main/cpp/ng_core.h).
//! No HarmonyOS API is used here; threading rules for calling back into JS are
//! handled on the C++ side with napi_threadsafe_function.
use std::ffi::{c_char, c_void, CString};
use std::panic::{catch_unwind, AssertUnwindSafe};

use core_v02 as c;

#[no_mangle]
pub extern "C" fn ng_ping() -> i32 {
    42
}

/// JSON with one field per crate that was actually run. Free with ng_string_free.
#[no_mangle]
pub extern "C" fn ng_selftest() -> *mut c_char {
    let r = catch_unwind(|| {
        format!(
            concat!(
                "{{\"ring_sha256_0\":{},\"sha2_0\":{},\"aead\":{},\"argon2\":{},\"x25519_hkdf\":{},",
                "\"uuid\":{},\"sqlite_version_len\":{},\"reqwest\":{},\"zip\":{},\"anydoc_md_len\":{},\"misc\":{}}}"
            ),
            c::v02_ring_sha256_first_byte(),
            c::v02_sha2_first_byte(),
            c::v02_aead_roundtrip(),
            c::v02_argon2_ok(),
            c::v02_x25519_hkdf(),
            c::v02_uuid_v5_first_byte(),
            c::v02_sqlite_version_len(),
            c::v02_reqwest_client_ok(),
            c::v02_zip_ok(),
            c::v02_anydoc_type_present(),
            c::v02_misc(std::ptr::null()),
        )
    })
    .unwrap_or_else(|_| "{\"panic\":true}".to_string());
    CString::new(r).map(CString::into_raw).unwrap_or(std::ptr::null_mut())
}

#[no_mangle]
pub unsafe extern "C" fn ng_string_free(p: *mut c_char) {
    if !p.is_null() {
        drop(CString::from_raw(p));
    }
}

/// Copies `input` reversed into `out` (same length) and writes SHA-256(input) into `sha_out`.
/// Returns 0 on success, -1 on bad arguments.
#[no_mangle]
pub unsafe extern "C" fn ng_echo(input: *const u8, len: usize, out: *mut u8, sha_out: *mut u8) -> i32 {
    if (len > 0 && (input.is_null() || out.is_null())) || sha_out.is_null() {
        return -1;
    }
    let src = if len == 0 { &[][..] } else { std::slice::from_raw_parts(input, len) };
    let d = ring::digest::digest(&ring::digest::SHA256, src);
    std::ptr::copy_nonoverlapping(d.as_ref().as_ptr(), sha_out, 32);
    if len > 0 {
        let dst = std::slice::from_raw_parts_mut(out, len);
        for (o, i) in dst.iter_mut().zip(src.iter().rev()) {
            *o = *i;
        }
    }
    0
}

pub type NgDoneCb = extern "C" fn(ud: *mut c_void, code: i32, msg: *const c_char);

struct SendPtr(*mut c_void);
unsafe impl Send for SendPtr {}

/// Sleeps `ms` on a Rust-spawned thread, then calls `cb(ud, 0, msg)` FROM THAT THREAD.
/// The C++ side must hop to the ArkTS thread (napi_threadsafe_function) before touching JS.
#[no_mangle]
pub extern "C" fn ng_slow_task(ms: u32, cb: NgDoneCb, ud: *mut c_void) {
    let ud = SendPtr(ud);
    std::thread::spawn(move || {
        let ud = ud;
        std::thread::sleep(std::time::Duration::from_millis(ms as u64));
        let tid = format!("{:?}", std::thread::current().id());
        let msg = CString::new(format!("slept {ms} ms on rust thread {tid}")).unwrap();
        cb(ud.0, 0, msg.as_ptr());
    });
}

/// V-09 S1 on the device: SQLite feature probes in `dir` + upstream DDL replay. JSON; free with ng_string_free.
#[no_mangle]
pub unsafe extern "C" fn ng_sqlite_probe(dir: *const c_char) -> *mut c_char {
    let d = if dir.is_null() { String::from(".") } else { std::ffi::CStr::from_ptr(dir).to_string_lossy().into_owned() };
    let r = catch_unwind(|| v09_sqlite::device_report(&d)).unwrap_or_else(|_| "{\"panic\":true}".to_string());
    CString::new(r).map(CString::into_raw).unwrap_or(std::ptr::null_mut())
}

/// Returns 1 if a Rust panic is caught by catch_unwind on the device (unwinding works),
/// which matters for deciding panic = "unwind" vs "abort" at the FFI boundary.
#[no_mangle]
pub extern "C" fn ng_panic_test() -> i32 {
    let r = catch_unwind(AssertUnwindSafe(|| {
        let v: Vec<u8> = Vec::new();
        let i = std::hint::black_box(3usize);
        v[i] // index out of bounds -> panic
    }));
    r.is_err() as i32
}
