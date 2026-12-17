use std::{env, net::SocketAddr};

pub struct Config {
    pub database_url: String,
    pub bind_addr: SocketAddr,
    pub supabase_url: String,
    pub supabase_jwt_issuer: String,
    pub supabase_jwt_audience: String,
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
        })
    }
}
