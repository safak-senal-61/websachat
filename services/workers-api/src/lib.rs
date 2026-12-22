//! Websachat API for Cloudflare Workers (Rust compiled to WebAssembly).
//!
//! Same HTTP contract as `services/api` (Axum). Differences are internal:
//! Neon is reached over HTTPS instead of TCP, JWTs are verified with WebCrypto,
//! and R2 is reached through a Worker binding plus presigned URLs.

mod app;
mod app_rpc;
mod auth;
mod calls;
mod config;
pub mod cors;
mod db;
mod email_auth;
mod handlers;
pub mod hub;
mod moderation;
pub mod neon;
mod platform;
mod push;
mod r2;
pub mod route;

use worker::{Context, Env, Request, Response, Result, event};

#[event(fetch)]
async fn fetch(req: Request, env: Env, _ctx: Context) -> Result<Response> {
    app::handle(req, env).await
}
