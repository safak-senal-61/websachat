use std::{env, net::SocketAddr};

pub struct Config {
    pub database_url: String,
    pub bind_addr: SocketAddr,
    pub supabase_url: String,
    pub supabase_jwt_issuer: String,
    pub supabase_jwt_audience: String,
    pub r2: Option<R2Settings>,
}

/// Server-side-only R2 settings. Deliberately not `Debug` so secrets cannot be logged.
pub struct R2Settings {
    pub endpoint: String,
    pub bucket: String,
    pub region: String,
    pub access_key_id: String,
    pub secret_access_key: String,
}

impl Config {
    pub fn from_env() -> Result<Self, String> {
        let database_url =
            env::var("DATABASE_URL").map_err(|_| "DATABASE_URL is required".to_string())?;
        if database_url.trim().is_empty() {
            return Err("DATABASE_URL must not be empty".to_string());
        }

        let bind_addr = env::var("BIND_ADDR")
            .unwrap_or_else(|_| "0.0.0.0:8080".to_string())
            .parse::<SocketAddr>()
            .map_err(|_| "BIND_ADDR must be a valid socket address".to_string())?;

        let supabase_url =
            env::var("SUPABASE_URL").map_err(|_| "SUPABASE_URL is required".to_string())?;
        let supabase_url = supabase_url.trim().trim_end_matches('/').to_string();
        if supabase_url.is_empty() {
            return Err("SUPABASE_URL must not be empty".to_string());
        }

        let supabase_jwt_issuer =
            env::var("SUPABASE_JWT_ISSUER").unwrap_or_else(|_| format!("{supabase_url}/auth/v1"));
        let supabase_jwt_audience =
            env::var("SUPABASE_JWT_AUDIENCE").unwrap_or_else(|_| "authenticated".to_string());
        if supabase_jwt_audience.trim().is_empty() {
            return Err("SUPABASE_JWT_AUDIENCE must not be empty".to_string());
        }

        Ok(Self {
            database_url,
            bind_addr,
            supabase_url,
            supabase_jwt_issuer,
            supabase_jwt_audience,
            r2: read_r2_settings()?,
        })
    }
}

/// R2 is optional so local runs without media storage still boot.
/// Supplying any R2 variable makes the group required and validated.
fn read_r2_settings() -> Result<Option<R2Settings>, String> {
    let endpoint = optional_env("R2_ENDPOINT");
    let account_id = optional_env("R2_ACCOUNT_ID");
    let access_key_id = optional_env("R2_ACCESS_KEY_ID");
    let secret_access_key = optional_env("R2_SECRET_ACCESS_KEY");
    let bucket = optional_env("R2_BUCKET_NAME");
    let region = optional_env("R2_REGION");

    if endpoint.is_none()
        && account_id.is_none()
        && access_key_id.is_none()
        && secret_access_key.is_none()
        && bucket.is_none()
        && region.is_none()
    {
        return Ok(None);
    }

    let endpoint = match (endpoint, account_id) {
        (Some(endpoint), _) => endpoint,
        (None, Some(account_id)) => format!("https://{account_id}.r2.cloudflarestorage.com"),
        (None, None) => {
            return Err(
                "R2_ENDPOINT or R2_ACCOUNT_ID is required when R2 is configured".to_string(),
            );
        }
    };

    let access_key_id =
        access_key_id.ok_or("R2_ACCESS_KEY_ID is required when R2 is configured".to_string())?;
    let secret_access_key = secret_access_key
        .ok_or("R2_SECRET_ACCESS_KEY is required when R2 is configured".to_string())?;

    Ok(Some(R2Settings {
        endpoint,
        bucket: bucket.unwrap_or_else(|| "websachat-media".to_string()),
        region: region.unwrap_or_else(|| "auto".to_string()),
        access_key_id,
        secret_access_key,
    }))
}

fn optional_env(name: &str) -> Option<String> {
    env::var(name)
        .ok()
        .map(|value| value.trim().to_string())
        .filter(|value| !value.is_empty())
}
