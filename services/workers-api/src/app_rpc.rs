//! Generic application RPC: `POST /v1/app/{fn}` runs `app_rpc(fn, uid, args)`
//! in Postgres (see `services/api/migrations/0004_app.sql` onward).

use std::cell::Cell;

use serde_json::Value;

use crate::{
    handlers::{Ctx, Reply},
    moderation,
    neon::{DbError, Param},
    platform::log_error,
};
use websachat_core::error::ApiError;

const MIGRATIONS: [&str; 18] = [
    include_str!("../../api/migrations/0001_core_schema.sql"),
    include_str!("../../api/migrations/0002_calls.sql"),
    include_str!("../../api/migrations/0003_messaging.sql"),
    include_str!("../../api/migrations/0004_app.sql"),
    include_str!("../../api/migrations/0005_post_media.sql"),
    include_str!("../../api/migrations/0006_profile_avatar.sql"),
    include_str!("../../api/migrations/0007_post_manage.sql"),
    include_str!("../../api/migrations/0008_party_room_controls.sql"),
    include_str!("../../api/migrations/0009_dm_unread_count.sql"),
    include_str!("../../api/migrations/0010_search_match_chat.sql"),
    include_str!("../../api/migrations/0011_match_priority.sql"),
    include_str!("../../api/migrations/0012_message_audio_meta.sql"),
    include_str!("../../api/migrations/0013_dm_message_actions.sql"),
    include_str!("../../api/migrations/0014_gifts_wallet_stats.sql"),
    include_str!("../../api/migrations/0015_message_encryption_moderation.sql"),
    include_str!("../../api/migrations/0016_gifts_moderation_settings.sql"),
    include_str!("../../api/migrations/0017_gifts_catalog_100.sql"),
    include_str!("../../api/migrations/0018_follow_lists.sql"),
];

/// Must match the comment placed on `app_rpc` at the end of the latest migration.
const SCHEMA_VERSION: &str = "v17";

thread_local! {
    static READY: Cell<bool> = const { Cell::new(false) };
}

/// Splits a migration file into statements on `-- @@` marker lines.
pub fn split_statements(sql: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut current = String::new();
    for line in sql.lines() {
        if line.trim() == "-- @@" {
            push_statement(&mut out, &mut current);
        } else {
            current.push_str(line);
            current.push('\n');
        }
    }
    push_statement(&mut out, &mut current);
    out
}

fn push_statement(out: &mut Vec<String>, current: &mut String) {
    let has_code = current
        .lines()
        .any(|line| !line.trim().is_empty() && !line.trim_start().starts_with("--"));
    if has_code {
        out.push(std::mem::take(current));
    } else {
        current.clear();
    }
}

/// Parses `E<status>:<message>` raised by `app_fail`.
pub fn parse_app_error(message: &str) -> Option<(u16, String)> {
    let start = message.find('E')?;
    let rest = &message[start + 1..];
    let (digits, text) = rest.split_once(':')?;
    if digits.len() != 3 {
        return None;
    }
    let status: u16 = digits.parse().ok()?;
    if !(400..600).contains(&status) {
        return None;
    }
    Some((status, text.trim().to_string()))
}

pub(crate) async fn ensure_schema_db(ctx: &Ctx<'_>) -> Result<(), DbError> {
    if READY.with(Cell::get) {
        return Ok(());
    }
    let current = ctx
        .db
        .query_one(
            "select coalesce(obj_description(to_regproc('app_rpc'), 'pg_proc'), '') as v",
            &[],
        )
        .await
        .and_then(|row| row.text("v"))?;
    if current != SCHEMA_VERSION {
        let statements: Vec<String> = MIGRATIONS
            .iter()
            .flat_map(|file| split_statements(file))
            .collect();
        ctx.db.batch(&statements).await?;
    }
    READY.with(|ready| ready.set(true));
    Ok(())
}

pub(crate) async fn ensure_schema(ctx: &Ctx<'_>) -> Result<(), ApiError> {
    ensure_schema_db(ctx).await.map_err(internal)
}

fn internal(error: DbError) -> ApiError {
    log_error(&format!("app rpc failure: {error}"));
    ApiError::Internal
}

fn error_reply(status: u16, message: &str) -> Reply {
    Reply {
        status,
        body: serde_json::json!({ "error": message, "message": message }).to_string(),
        cache_control: None,
    }
}

pub async fn app_rpc(ctx: &Ctx<'_>, name: &str, args: Value) -> Result<Reply, ApiError> {
    let uid = ctx.user().await?;
    if name.is_empty()
        || name.len() > 48
        || !name.bytes().all(|b| b.is_ascii_lowercase() || b == b'_')
    {
        return Ok(error_reply(404, "Bilinmeyen işlem."));
    }
    ensure_schema(ctx).await?;
    let mut args = if args.is_object() {
        args
    } else {
        Value::Object(Default::default())
    };
    let moderation_source = match name {
        "dm_send" | "dm_edit" => Some("messages"),
        "room_message" => Some("room_messages"),
        _ => None,
    };
    if let (Some(source), Some(body)) = (
        moderation_source,
        args.get("body").and_then(Value::as_str).map(str::to_owned),
    ) {
        moderation::gate(ctx, uid, source, &body).await?;
    }
    // Internal argument: the message key never comes from the client.
    if let Value::Object(map) = &mut args {
        map.insert(
            "_message_key".to_string(),
            Value::String(ctx.message_key.to_string()),
        );
    }
    let result = ctx
        .db
        .query_one(
            "select app_rpc($1::text, $2::uuid, $3::jsonb)::text as result",
            &[
                Param::Text(name.to_string()),
                Param::from(uid),
                Param::Text(args.to_string()),
            ],
        )
        .await;
    match result {
        Ok(row) => {
            let body = row.text("result").map_err(internal)?;
            if let Some(push) = ctx.push {
                push.drain(ctx.db).await;
            }
            Ok(Reply {
                status: 200,
                body,
                cache_control: None,
            })
        }
        Err(DbError::Query { message, .. }) => match parse_app_error(&message) {
            Some((status, text)) => Ok(error_reply(status, &text)),
            None => Err(internal(DbError::Query {
                code: None,
                message,
            })),
        },
        Err(error) => Err(internal(error)),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_app_errors() {
        assert_eq!(
            parse_app_error("E409:Bu kullanıcı adı alınmış."),
            Some((409, "Bu kullanıcı adı alınmış.".to_string()))
        );
        assert_eq!(parse_app_error("syntax error"), None);
    }

    #[test]
    fn splits_migration_and_has_version() {
        let statements = split_statements(MIGRATIONS.last().unwrap());
        assert!(!statements.is_empty());
        assert!(statements.last().unwrap().contains(SCHEMA_VERSION));
        assert!(split_statements(MIGRATIONS[3]).len() > 10);
    }
}
