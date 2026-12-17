use std::{collections::HashMap, sync::Arc, time::Duration};

use axum::http::{HeaderMap, header::AUTHORIZATION};
use jsonwebtoken::{Algorithm, DecodingKey, Validation, decode, decode_header};
use serde::Deserialize;
use tokio::sync::RwLock;
use uuid::Uuid;

use crate::error::AppError;

#[derive(Deserialize)]
struct JwksResponse {
    keys: Vec<Jwk>,
}

#[derive(Deserialize)]
struct Jwk {
    kid: Option<String>,
    kty: Option<String>,
    alg: Option<String>,
    x: Option<String>,
    y: Option<String>,
}

#[derive(Deserialize)]
struct Claims {
    sub: String,
    #[allow(dead_code)]
    exp: usize,
}

pub struct SupabaseAuth {
    client: reqwest::Client,
    jwks_url: String,
    issuer: String,
    audience: String,
    keys: RwLock<Option<Arc<HashMap<String, DecodingKey>>>>,
}

impl SupabaseAuth {
    pub fn new(supabase_url: &str, issuer: String, audience: String) -> Self {
        let base = supabase_url.trim_end_matches('/');
        Self {
            client: reqwest::Client::new(),
            jwks_url: format!("{base}/auth/v1/.well-known/jwks.json"),
            issuer,
            audience,
            keys: RwLock::new(None),
        }
    }

    pub async fn verify_bearer(&self, headers: &HeaderMap) -> Result<Uuid, AppError> {
        let token = headers
            .get(AUTHORIZATION)
            .and_then(|value| value.to_str().ok())
            .and_then(|value| value.strip_prefix("Bearer "))
            .filter(|value| !value.trim().is_empty())
            .ok_or(AppError::Unauthorized)?;

        let header = decode_header(token).map_err(|_| AppError::Unauthorized)?;
        let kid = header.kid.ok_or(AppError::Unauthorized)?;

        let mut keys = self.current_keys().await?;
        if !keys.contains_key(&kid) {
            keys = self.refresh_keys().await?;
        }
        let key = keys.get(&kid).ok_or(AppError::Unauthorized)?;

        let mut validation = Validation::new(Algorithm::ES256);
        validation.set_issuer(&[self.issuer.as_str()]);
        validation.set_audience(&[self.audience.as_str()]);
        validation.required_spec_claims.insert("exp".to_string());

        let claims = decode::<Claims>(token, key, &validation)
            .map_err(|_| AppError::Unauthorized)?
            .claims;
        Uuid::parse_str(&claims.sub).map_err(|_| AppError::Unauthorized)
    }

    async fn current_keys(&self) -> Result<Arc<HashMap<String, DecodingKey>>, AppError> {
        if let Some(keys) = self.keys.read().await.as_ref() {
            return Ok(Arc::clone(keys));
        }
        self.refresh_keys().await
    }

    async fn refresh_keys(&self) -> Result<Arc<HashMap<String, DecodingKey>>, AppError> {
        let response = self
            .client
            .get(&self.jwks_url)
            .timeout(Duration::from_secs(5))
            .send()
            .await
            .map_err(AppError::unavailable)?;

        if !response.status().is_success() {
            return Err(AppError::unavailable(format!(
                "Supabase JWKS returned HTTP {}",
                response.status()
            )));
        }

        let jwks = response
            .json::<JwksResponse>()
            .await
            .map_err(AppError::unavailable)?;

        let mut keys = HashMap::new();
        for jwk in jwks.keys {
            if jwk.kty.as_deref() != Some("EC") || jwk.alg.as_deref() != Some("ES256") {
                continue;
            }
            let Some(kid) = jwk.kid else {
                continue;
            };
            let (Some(x), Some(y)) = (jwk.x, jwk.y) else {
                continue;
            };
            if let Ok(key) = DecodingKey::from_ec_components(&x, &y) {
                keys.insert(kid, key);
            }
        }

        if keys.is_empty() {
            return Err(AppError::unavailable(
                "Supabase JWKS did not contain an ES256 signing key",
            ));
        }

        let keys = Arc::new(keys);
        *self.keys.write().await = Some(Arc::clone(&keys));
        Ok(keys)
    }
}
