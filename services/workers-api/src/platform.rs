//! Thin wrappers over Workers runtime facilities (clock, UUIDs, logging).

use chrono::{DateTime, Utc};
use uuid::Uuid;

/// Milliseconds since the Unix epoch.
#[cfg(target_arch = "wasm32")]
pub fn now_ms() -> i64 {
    js_sys::Date::now() as i64
}

#[cfg(not(target_arch = "wasm32"))]
pub fn now_ms() -> i64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_millis() as i64)
        .unwrap_or(0)
}

pub fn now_utc() -> DateTime<Utc> {
    DateTime::from_timestamp_millis(now_ms()).unwrap_or_default()
}

/// `crypto.randomUUID()` on Workers (CSPRNG-backed).
#[cfg(target_arch = "wasm32")]
pub fn random_uuid() -> Uuid {
    use wasm_bindgen::JsCast;
    let global = js_sys::global();
    let value = js_sys::Reflect::get(&global, &"crypto".into())
        .ok()
        .and_then(|crypto| {
            let function = js_sys::Reflect::get(&crypto, &"randomUUID".into()).ok()?;
            let function: js_sys::Function = function.dyn_into().ok()?;
            function.call0(&crypto).ok()
        })
        .and_then(|value| value.as_string());
    value
        .and_then(|text| Uuid::parse_str(&text).ok())
        .expect("crypto.randomUUID is available on Workers")
}

#[cfg(not(target_arch = "wasm32"))]
pub fn random_uuid() -> Uuid {
    // Native builds only run unit tests; a time-derived id is enough there.
    Uuid::from_u128(now_ms() as u128)
}

/// Logs an error line. Callers must never pass secrets or SQL parameters.
pub fn log_error(message: &str) {
    #[cfg(target_arch = "wasm32")]
    worker::console_error!("{}", message);
    #[cfg(not(target_arch = "wasm32"))]
    eprintln!("{message}");
}

pub fn log_warn(message: &str) {
    #[cfg(target_arch = "wasm32")]
    worker::console_warn!("{}", message);
    #[cfg(not(target_arch = "wasm32"))]
    eprintln!("{message}");
}
