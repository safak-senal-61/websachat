//! Message moderation gate.
//!
//! The database function scans plaintext before encryption, writes an admin
//! alert, and tells the Worker whether the message must be rejected. Alerts are
//! committed before the send so blocking the message cannot erase the evidence.

use serde_json::Value;
use uuid::Uuid;
use websachat_core::error::ApiError;

use crate::{
    handlers::{Ctx, internal},
    neon::Param,
};

pub async fn gate(ctx: &Ctx<'_>, uid: Uuid, source: &str, body: &str) -> Result<(), ApiError> {
    if body.trim().is_empty() {
        return Ok(());
    }
    let row = ctx
        .db
        .query_one(
            "select app_moderation_check($1::uuid, $2::text, $3::text)::text as result",
            &[
                Param::from(uid),
                Param::from(source),
                Param::from(body),
            ],
        )
        .await
        .map_err(internal)?;
    let raw = row.text("result").map_err(internal)?;
    let result: Value = serde_json::from_str(&raw)
        .map_err(|error| internal(format!("moderation response: {error}")))?;
    if result
        .get("blocked")
        .and_then(Value::as_bool)
        .unwrap_or(false)
    {
        return Err(ApiError::Validation(
            "Mesaj uygunsuz ifade içerdiği için gönderilemedi. Moderasyon ekibine bildirildi.",
        ));
    }
    Ok(())
}
