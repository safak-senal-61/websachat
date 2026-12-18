use std::{sync::Arc, time::Duration};

use axum::{Router, routing::{delete, get, post}};
use sqlx::postgres::PgPoolOptions;
use tokio::net::TcpListener;
use tracing_subscriber::EnvFilter;

mod auth;
mod config;
mod error;
mod handlers;
mod media;
mod r2;

use auth::SupabaseAuth;
use config::Config;
use r2::R2Client;

#[derive(Clone)]
struct AppState {
    pub(crate) db: sqlx::PgPool,
    pub(crate) auth: Arc<SupabaseAuth>,
    pub(crate) r2: Option<Arc<R2Client>>,
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    dotenvy::dotenv().ok();
    tracing_subscriber::fmt()
        .with_env_filter(
            EnvFilter::try_from_default_env().unwrap_or_else(|_| "websachat_api=info".into()),
        )
        .init();

    let config = Config::from_env()
        .map_err(|message| std::io::Error::new(std::io::ErrorKind::InvalidInput, message))?;

    let db = PgPoolOptions::new()
        .max_connections(10)
        .acquire_timeout(Duration::from_secs(5))
        .connect(&config.database_url)
        .await?;

    let auth = Arc::new(SupabaseAuth::new(
        &config.supabase_url,
        config.supabase_jwt_issuer,
        config.supabase_jwt_audience,
    ));
    let r2 = match config.r2 {
        Some(settings) => Some(Arc::new(
            R2Client::new(
                &settings.endpoint,
                settings.bucket,
                settings.region,
                settings.access_key_id,
                settings.secret_access_key,
            )
            .map_err(|message| std::io::Error::new(std::io::ErrorKind::InvalidInput, message))?,
        )),
        None => None,
    };
    tracing::info!(media_storage = r2.is_some(), "media storage configured");

    let state = AppState { db, auth, r2 };
    let app = build_router(state);

    let listener = TcpListener::bind(config.bind_addr).await?;
    tracing::info!(address = %listener.local_addr()?, "Websachat API listening");
    axum::serve(listener, app)
        .with_graceful_shutdown(shutdown_signal())
        .await?;

    Ok(())
}

fn build_router(state: AppState) -> Router {
    Router::new()
        .route("/health", get(handlers::health))
        .route("/v1/feed", get(handlers::get_feed))
        .route(
            "/v1/profiles/me",
            get(handlers::get_me).put(handlers::upsert_me),
        )
        .route("/v1/profiles/{handle}", get(handlers::get_profile))
        .route("/v1/posts", post(handlers::create_post))
        .route("/v1/conversations", get(handlers::get_conversations))
        .route(
            "/v1/conversations/{id}",
            get(handlers::get_conversation),
        )
        .route(
            "/v1/conversations/{id}/messages",
            post(handlers::send_message),
        )
        .route(
            "/v1/conversations/{id}/read",
            post(handlers::mark_conversation_read),
        )
        .route("/v1/media/upload-url", post(media::create_upload_url))
        .route("/v1/media/{id}/complete", post(media::complete_upload))
        .route("/v1/media/{id}/url", get(media::media_url))
        .route("/v1/media/{id}", delete(media::delete_media))
        .with_state(state)
}

async fn shutdown_signal() {
    if let Err(error) = tokio::signal::ctrl_c().await {
        tracing::error!(error = %error, "failed to listen for shutdown signal");
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn router_builds_without_route_conflicts() {
        let db = PgPoolOptions::new()
            .connect_lazy("postgres://test:test@127.0.0.1/test")
            .expect("lazy pool should be valid");
        let auth = Arc::new(SupabaseAuth::new(
            "https://example.supabase.co",
            "https://example.supabase.co/auth/v1".to_string(),
            "authenticated".to_string(),
        ));
        let _ = build_router(AppState { db, auth, r2: None });
    }
}
