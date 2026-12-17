//! Platform-independent Websachat API logic.
//!
//! Shared by `services/api` (Axum + Tokio + SQLx container) and
//! `services/workers-api` (Cloudflare Workers, WASM). Nothing in here touches
//! the network, the filesystem or the system clock.

pub mod agora;
pub mod calls;
pub mod dto;
pub mod error;
pub mod jwt;
pub mod r2sign;
pub mod validation;
