//! Supabase JWT verification on Workers.
//!
//! ES256 signatures are checked with the runtime's native WebCrypto
//! (`SubtleCrypto.verify`), which costs no JS/WASM CPU time. That matters on the
//! free plan's 10 ms CPU budget. Claims are validated by `websachat-core`.

use std::{cell::RefCell, collections::HashMap};

use js_sys::{Array, Object, Reflect};
use serde::Deserialize;
use uuid::Uuid;
use wasm_bindgen::{JsCast, JsValue};
use wasm_bindgen_futures::JsFuture;
use web_sys::{CryptoKey, SubtleCrypto, WorkerGlobalScope};
use worker::{Fetch, Headers, Method, Request, RequestInit};

use websachat_core::{error::ApiError, jwt};

use crate::platform::{log_error, now_ms};

const JWKS_TTL_MS: i64 = 60 * 60 * 1000;
/// Unknown `kid`s trigger a refetch, but never more often than this.
const FORCED_REFRESH_MIN_INTERVAL_MS: i64 = 60 * 1000;

#[derive(Deserialize)]
struct JwksResponse {
    keys: Vec<Jwk>,
}

#[derive(Deserialize)]
struct Jwk {
    kid: Option<String>,
    kty: Option<String>,
    alg: Option<String>,
    crv: Option<String>,
    x: Option<String>,
    y: Option<String>,
}

struct KeyCache {
    fetched_at_ms: i64,
    last_forced_refresh_ms: i64,
    keys: HashMap<String, CryptoKey>,
}

thread_local! {
    // A Workers isolate is single threaded; this cache lives as long as the isolate.
    static KEYS: RefCell<Option<KeyCache>> = const { RefCell::new(None) };
}

pub struct SupabaseAuth {
    jwks_url: String,
    issuer: String,
    audience: String,
}

impl SupabaseAuth {
    pub fn new(supabase_url: &str, issuer: String, audience: String) -> Self {
        let base = supabase_url.trim_end_matches('/');
        Self {
            jwks_url: format!("{base}/auth/v1/.well-known/jwks.json"),
            issuer,
            audience,
        }
    }

    pub async fn verify_bearer(&self, authorization: Option<&str>) -> Result<Uuid, ApiError> {
        let token = jwt::bearer_token(authorization)?;
        let parsed = jwt::parse(token)?;

        let key = self.key_for(&parsed.kid).await?;
        let valid = verify_es256(&key, parsed.signing_input.as_bytes(), &parsed.signature)
            .await
            .map_err(|_| ApiError::Unauthorized)?;
        if !valid {
            return Err(ApiError::Unauthorized);
        }
        parsed.validate(&self.issuer, &self.audience, now_ms() / 1000)
    }

    async fn key_for(&self, kid: &str) -> Result<CryptoKey, ApiError> {
        let now = now_ms();
        let (cached, has_cache, fresh, can_force) =
            KEYS.with(|cell| match cell.borrow().as_ref() {
                Some(cache) => (
                    cache.keys.get(kid).cloned(),
                    true,
                    now - cache.fetched_at_ms < JWKS_TTL_MS,
                    now - cache.last_forced_refresh_ms >= FORCED_REFRESH_MIN_INTERVAL_MS,
                ),
                None => (None, false, false, true),
            });

        match (&cached, fresh) {
            (Some(key), true) => return Ok(key.clone()),
            // Unknown kid right after a refresh: do not let random kids hammer Supabase.
            (None, _) if has_cache && !can_force => return Err(ApiError::Unauthorized),
            _ => {}
        }

        match self.refresh(now).await {
            Ok(()) => KEYS
                .with(|cell| {
                    cell.borrow()
                        .as_ref()
                        .and_then(|cache| cache.keys.get(kid).cloned())
                })
                .ok_or(ApiError::Unauthorized),
            // A stale-but-known key beats failing every request during a Supabase blip.
            Err(error) => cached.ok_or(error),
        }
    }

    async fn refresh(&self, now: i64) -> Result<(), ApiError> {
        let headers = Headers::new();
        let _ = headers.set("Accept", "application/json");
        let mut init = RequestInit::new();
        init.with_method(Method::Get).with_headers(headers);
        let request = Request::new_with_init(&self.jwks_url, &init).map_err(unavailable)?;
        let mut response = Fetch::Request(request).send().await.map_err(unavailable)?;
        if !(200..300).contains(&response.status_code()) {
            return Err(unavailable(format!(
                "Supabase JWKS returned HTTP {}",
                response.status_code()
            )));
        }
        let jwks: JwksResponse = response.json().await.map_err(unavailable)?;

        let mut keys = HashMap::new();
        for jwk in jwks.keys {
            if jwk.kty.as_deref() != Some("EC")
                || jwk.alg.as_deref() != Some("ES256")
                || jwk.crv.as_deref().is_some_and(|crv| crv != "P-256")
            {
                continue;
            }
            let (Some(kid), Some(x), Some(y)) = (jwk.kid, jwk.x, jwk.y) else {
                continue;
            };
            if let Ok(key) = import_key(&x, &y).await {
                keys.insert(kid, key);
            }
        }
        if keys.is_empty() {
            return Err(unavailable(
                "Supabase JWKS did not contain an ES256 signing key",
            ));
        }

        KEYS.with(|cell| {
            *cell.borrow_mut() = Some(KeyCache {
                fetched_at_ms: now,
                last_forced_refresh_ms: now,
                keys,
            });
        });
        Ok(())
    }
}

fn unavailable(error: impl std::fmt::Display) -> ApiError {
    log_error(&format!("upstream service unavailable: {error}"));
    ApiError::Unavailable
}

fn subtle() -> Result<SubtleCrypto, JsValue> {
    let scope: WorkerGlobalScope = js_sys::global().unchecked_into();
    Ok(scope.crypto()?.subtle())
}

async fn import_key(x: &str, y: &str) -> Result<CryptoKey, JsValue> {
    let jwk = Object::new();
    for (name, value) in [("kty", "EC"), ("crv", "P-256"), ("x", x), ("y", y)] {
        Reflect::set(&jwk, &name.into(), &value.into())?;
    }
    let algorithm = Object::new();
    Reflect::set(&algorithm, &"name".into(), &"ECDSA".into())?;
    Reflect::set(&algorithm, &"namedCurve".into(), &"P-256".into())?;
    let usages = Array::of1(&"verify".into());

    let promise = subtle()?.import_key_with_object("jwk", &jwk, &algorithm, false, &usages)?;
    Ok(JsFuture::from(promise).await?.unchecked_into())
}

async fn verify_es256(key: &CryptoKey, data: &[u8], signature: &[u8]) -> Result<bool, JsValue> {
    let algorithm = Object::new();
    Reflect::set(&algorithm, &"name".into(), &"ECDSA".into())?;
    Reflect::set(&algorithm, &"hash".into(), &"SHA-256".into())?;

    let signature = signature.to_vec();
    let data = data.to_vec();
    let promise = subtle()?.verify_with_object_and_u8_array_and_u8_array(
        &algorithm,
        key,
        &signature,
        &data,
    )?;
    Ok(JsFuture::from(promise).await?.as_bool().unwrap_or(false))
}
