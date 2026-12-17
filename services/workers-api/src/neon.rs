//! Neon serverless PostgreSQL over HTTPS (`POST https://<host>/sql`).
//!
//! Workers cannot open raw TCP connections the way SQLx does, so queries are
//! sent through Neon's HTTP SQL endpoint instead. Everything in this file is
//! pure (no I/O) so it can be unit-tested natively; the actual `fetch` lives
//! in `db.rs`.

use chrono::{DateTime, Utc};
use serde_json::{Map, Value, json};
use uuid::Uuid;

/// Where and how to reach Neon, derived from `DATABASE_URL`.
pub struct NeonTarget {
    /// Full `https://<host>/sql` URL.
    pub endpoint: String,
    /// Value for the `Neon-Connection-String` header. Secret: never log it.
    pub connection_string: String,
}

impl NeonTarget {
    /// `override_endpoint` is only for tests and local mocks.
    pub fn from_database_url(
        database_url: &str,
        override_endpoint: Option<&str>,
    ) -> Result<Self, String> {
        let database_url = database_url.trim();
        let parsed = worker::Url::parse(database_url)
            .map_err(|_| "DATABASE_URL is not a valid URL".to_string())?;
        if !matches!(parsed.scheme(), "postgres" | "postgresql") {
            return Err("DATABASE_URL must use the postgres:// scheme".to_string());
        }
        let host = parsed
            .host_str()
            .filter(|host| !host.is_empty())
            .ok_or_else(|| "DATABASE_URL has no host".to_string())?;
        let endpoint = match override_endpoint.map(str::trim).filter(|v| !v.is_empty()) {
            Some(value) => value.to_string(),
            None => format!("https://{host}/sql"),
        };
        Ok(Self {
            endpoint,
            connection_string: database_url.to_string(),
        })
    }
}

/// SQL parameter. Neon accepts text-encoded values; Postgres infers the type
/// from the statement, so every query casts where inference could be ambiguous.
#[derive(Clone, Debug, PartialEq)]
pub enum Param {
    Null,
    Text(String),
}

impl From<&str> for Param {
    fn from(value: &str) -> Self {
        Self::Text(value.to_string())
    }
}
impl From<String> for Param {
    fn from(value: String) -> Self {
        Self::Text(value)
    }
}
impl From<Uuid> for Param {
    fn from(value: Uuid) -> Self {
        Self::Text(value.to_string())
    }
}
impl From<i64> for Param {
    fn from(value: i64) -> Self {
        Self::Text(value.to_string())
    }
}
impl<T: Into<Param>> From<Option<T>> for Param {
    fn from(value: Option<T>) -> Self {
        value.map(Into::into).unwrap_or(Param::Null)
    }
}

pub fn request_body(sql: &str, params: &[Param]) -> String {
    let params: Vec<Value> = params
        .iter()
        .map(|param| match param {
            Param::Null => Value::Null,
            Param::Text(text) => Value::String(text.clone()),
        })
        .collect();
    json!({ "query": sql, "params": params }).to_string()
}

#[derive(Debug, PartialEq)]
pub enum DbError {
    /// The request never produced a usable HTTP response.
    Transport(String),
    /// Neon/Postgres rejected the statement. `code` is the SQLSTATE if present.
    Query {
        code: Option<String>,
        message: String,
    },
    /// The response did not look like a Neon SQL response.
    Protocol(String),
}

impl DbError {
    pub fn is_unique_violation(&self) -> bool {
        matches!(self, Self::Query { code: Some(code), .. } if code == "23505")
    }
}

impl std::fmt::Display for DbError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Self::Transport(message) => write!(f, "database transport error: {message}"),
            Self::Query { code, message } => {
                write!(
                    f,
                    "database error {}: {message}",
                    code.as_deref().unwrap_or("?")
                )
            }
            Self::Protocol(message) => write!(f, "database protocol error: {message}"),
        }
    }
}

/// One result row. Neon is asked for raw text output, so every value is a
/// JSON string or null; typed accessors parse the Postgres text format.
pub struct Row(Map<String, Value>);

impl Row {
    fn raw(&self, column: &str) -> Result<&Value, DbError> {
        self.0
            .get(column)
            .ok_or_else(|| DbError::Protocol(format!("missing column {column}")))
    }

    pub fn text(&self, column: &str) -> Result<String, DbError> {
        match self.raw(column)? {
            Value::String(value) => Ok(value.clone()),
            other => Err(DbError::Protocol(format!(
                "column {column} is not text: {other}"
            ))),
        }
    }

    pub fn opt_text(&self, column: &str) -> Result<Option<String>, DbError> {
        match self.raw(column)? {
            Value::Null => Ok(None),
            Value::String(value) => Ok(Some(value.clone())),
            other => Err(DbError::Protocol(format!(
                "column {column} is not text: {other}"
            ))),
        }
    }

    pub fn uuid(&self, column: &str) -> Result<Uuid, DbError> {
        Uuid::parse_str(&self.text(column)?)
            .map_err(|_| DbError::Protocol(format!("column {column} is not a uuid")))
    }

    pub fn i64(&self, column: &str) -> Result<i64, DbError> {
        self.text(column)?
            .parse()
            .map_err(|_| DbError::Protocol(format!("column {column} is not an integer")))
    }

    pub fn bool(&self, column: &str) -> Result<bool, DbError> {
        match self.text(column)?.as_str() {
            "t" | "true" => Ok(true),
            "f" | "false" => Ok(false),
            _ => Err(DbError::Protocol(format!(
                "column {column} is not a boolean"
            ))),
        }
    }

    pub fn timestamp(&self, column: &str) -> Result<DateTime<Utc>, DbError> {
        parse_pg_timestamptz(&self.text(column)?)
            .ok_or_else(|| DbError::Protocol(format!("column {column} is not a timestamptz")))
    }
}

/// Parses Postgres text `timestamptz` output, e.g. `2026-12-17 15:53:55.556123+00`.
pub fn parse_pg_timestamptz(value: &str) -> Option<DateTime<Utc>> {
    DateTime::parse_from_str(value.trim(), "%Y-%m-%d %H:%M:%S%.f%#z")
        .ok()
        .map(|parsed| parsed.with_timezone(&Utc))
}

/// Interprets a Neon `/sql` response. `status` is the HTTP status.
pub fn parse_response(status: u16, body: &str) -> Result<Vec<Row>, DbError> {
    let value: Value = serde_json::from_str(body)
        .map_err(|_| DbError::Protocol(format!("HTTP {status} with a non-JSON body")))?;

    if !(200..300).contains(&status) {
        return Err(DbError::Query {
            code: value
                .get("code")
                .and_then(Value::as_str)
                .map(str::to_string),
            message: value
                .get("message")
                .and_then(Value::as_str)
                .unwrap_or("database request failed")
                .to_string(),
        });
    }

    let rows = value
        .get("rows")
        .and_then(Value::as_array)
        .ok_or_else(|| DbError::Protocol("response has no rows array".to_string()))?;
    rows.iter()
        .map(|row| match row {
            Value::Object(map) => Ok(Row(map.clone())),
            _ => Err(DbError::Protocol("row is not an object".to_string())),
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn derives_http_endpoint_from_database_url() {
        let target = NeonTarget::from_database_url(
            "postgresql://u:p@ep-cool-12345-pooler.eu-central-1.aws.neon.tech/neondb?sslmode=require",
            None,
        )
        .unwrap();
        assert_eq!(
            target.endpoint,
            "https://ep-cool-12345-pooler.eu-central-1.aws.neon.tech/sql"
        );
        assert!(target.connection_string.starts_with("postgresql://u:p@"));
    }

    #[test]
    fn rejects_bad_database_urls() {
        assert!(NeonTarget::from_database_url("not a url", None).is_err());
        assert!(NeonTarget::from_database_url("https://example.com/db", None).is_err());
    }

    #[test]
    fn honours_endpoint_override() {
        let target = NeonTarget::from_database_url(
            "postgres://u:p@h.example/db",
            Some("http://127.0.0.1:9/sql"),
        )
        .unwrap();
        assert_eq!(target.endpoint, "http://127.0.0.1:9/sql");
    }

    #[test]
    fn builds_request_body_with_text_params() {
        let body = request_body(
            "select $1::uuid, $2",
            &[Param::from("abc"), Param::Null, Param::from(5_i64)],
        );
        let value: Value = serde_json::from_str(&body).unwrap();
        assert_eq!(value["query"], "select $1::uuid, $2");
        assert_eq!(value["params"], json!(["abc", null, "5"]));
    }

    #[test]
    fn parses_postgres_timestamps() {
        let parsed = parse_pg_timestamptz("2026-12-17 15:53:55.556123+00").unwrap();
        assert_eq!(parsed.to_rfc3339(), "2026-12-17T15:53:55.556123+00:00");
        assert!(parse_pg_timestamptz("2026-12-17 15:53:55+03").is_some());
        assert!(parse_pg_timestamptz("garbage").is_none());
    }

    #[test]
    fn serializes_timestamps_like_the_axum_api() {
        let parsed = parse_pg_timestamptz("2026-12-17 15:53:55.556123+00").unwrap();
        assert_eq!(
            serde_json::to_string(&parsed).unwrap(),
            "\"2026-12-17T15:53:55.556123Z\""
        );
    }

    #[test]
    fn parses_rows_and_typed_accessors() {
        let body = r#"{"command":"SELECT","rowCount":1,"rows":[{"id":"6f1c1b0e-6a52-4b43-9f5d-5d0f5f4f9a11","n":"42","flag":"t","bio":null,"at":"2026-12-17 15:53:55.5+00"}],"fields":[]}"#;
        let rows = parse_response(200, body).unwrap();
        let row = &rows[0];
        assert_eq!(
            row.uuid("id").unwrap().to_string(),
            "6f1c1b0e-6a52-4b43-9f5d-5d0f5f4f9a11"
        );
        assert_eq!(row.i64("n").unwrap(), 42);
        assert!(row.bool("flag").unwrap());
        assert_eq!(row.opt_text("bio").unwrap(), None);
        assert!(row.timestamp("at").is_ok());
        assert!(row.text("missing").is_err());
    }

    #[test]
    fn maps_database_errors_including_unique_violation() {
        let error = parse_response(
            400,
            r#"{"message":"duplicate key value violates unique constraint","code":"23505"}"#,
        )
        .err()
        .unwrap();
        assert!(error.is_unique_violation());
        let other = parse_response(400, r#"{"message":"syntax error","code":"42601"}"#)
            .err()
            .unwrap();
        assert!(!other.is_unique_violation());
        assert!(matches!(
            parse_response(502, "<html>bad gateway</html>"),
            Err(DbError::Protocol(_))
        ));
        assert!(matches!(
            parse_response(200, r#"{"foo":1}"#),
            Err(DbError::Protocol(_))
        ));
    }
}
