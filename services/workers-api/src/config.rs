//! Worker configuration from `[vars]` and secrets. Secrets never reach logs.

use worker::Env;

use websachat_core::r2sign::R2Signer;

use crate::cors;

pub struct Config {
    pub database_url: String,
    /// Test/local override for the Neon HTTP endpoint.
    pub neon_http_endpoint: Option<String>,
    pub supabase_url: String,
    pub jwt_issuer: String,
    pub jwt_audience: String,
    pub cors_origins: Vec<String>,
    /// Mesaj gövdelerini şifrelemek için kullanılan anahtar. Boşsa mesajlar düz
    /// metin olarak saklanır; böylece anahtar eklenmeden önceki davranış korunur.
    pub message_key: String,
}

/// Reads a binding that may be a secret or a plain var. Empty counts as unset.
pub fn read(env: &Env, name: &str) -> Option<String> {
    let value = env
        .secret(name)
        .map(|secret| secret.to_string())
        .or_else(|_| env.var(name).map(|var| var.to_string()))
        .ok()?;
    let value = value.trim().to_string();
    (!value.is_empty()).then_some(value)
}

impl Config {
    pub fn from_env(env: &Env) -> Result<Self, String> {
        let database_url = read(env, "DATABASE_URL").ok_or("DATABASE_URL is required")?;
        let supabase_url = read(env, "SUPABASE_URL").ok_or("SUPABASE_URL is required")?;
        let supabase_url = supabase_url.trim_end_matches('/').to_string();
        let jwt_issuer =
            read(env, "SUPABASE_JWT_ISSUER").unwrap_or_else(|| format!("{supabase_url}/auth/v1"));
        let jwt_audience =
            read(env, "SUPABASE_JWT_AUDIENCE").unwrap_or_else(|| "authenticated".to_string());
        // `CORS_ALLOWED_ORIGIN` is the legacy single-origin name from the container edge.
        let cors_raw = read(env, "CORS_ALLOWED_ORIGINS")
            .or_else(|| read(env, "CORS_ALLOWED_ORIGIN"))
            .unwrap_or_default();

        Ok(Self {
            database_url,
            neon_http_endpoint: read(env, "NEON_HTTP_ENDPOINT"),
            supabase_url,
            jwt_issuer,
            jwt_audience,
            cors_origins: cors::parse_allowed_origins(&cors_raw),
            message_key: read(env, "MESSAGE_ENCRYPTION_KEY").unwrap_or_default(),
        })
    }
}

/// Presigning credentials. `None` keeps the media endpoints at 503, exactly
/// like the Axum server when its R2 group is unset.
pub fn r2_signer(env: &Env) -> Option<R2Signer> {
    let access_key_id = read(env, "R2_ACCESS_KEY_ID")?;
    let secret_access_key = read(env, "R2_SECRET_ACCESS_KEY")?;
    let endpoint = read(env, "R2_ENDPOINT").or_else(|| {
        read(env, "R2_ACCOUNT_ID").map(|id| format!("https://{id}.r2.cloudflarestorage.com"))
    })?;
    let bucket = read(env, "R2_BUCKET_NAME").unwrap_or_else(|| "websachat-media".to_string());
    let region = read(env, "R2_REGION").unwrap_or_else(|| "auto".to_string());
    R2Signer::new(&endpoint, bucket, region, access_key_id, secret_access_key).ok()
}
