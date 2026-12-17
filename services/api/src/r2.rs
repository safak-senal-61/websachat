//! Minimal Cloudflare R2 (S3-compatible) client for the Axum server.
//!
//! SigV4 signing lives in `websachat-core` (shared with the Workers API); this
//! file only performs the signed HEAD/DELETE HTTP calls.
//! Secrets never leave the process; nothing here is logged.

use std::time::Duration;

use chrono::Utc;
use websachat_core::r2sign::{EMPTY_PAYLOAD_SHA256, R2Signer};

#[derive(Debug)]
pub enum R2Error {
    NotFound,
    Transport(String),
    Unexpected(u16),
}

impl std::fmt::Display for R2Error {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Self::NotFound => write!(formatter, "object not found"),
            Self::Transport(message) => write!(formatter, "r2 transport error: {message}"),
            Self::Unexpected(status) => write!(formatter, "unexpected r2 status: {status}"),
        }
    }
}

pub struct ObjectMeta {
    pub content_length: u64,
    pub content_type: Option<String>,
}

pub struct R2Client {
    http: reqwest::Client,
    signer: R2Signer,
}

impl R2Client {
    pub fn new(
        endpoint: &str,
        bucket: String,
        region: String,
        access_key_id: String,
        secret_access_key: String,
    ) -> Result<Self, String> {
        let signer = R2Signer::new(endpoint, bucket, region, access_key_id, secret_access_key)?;
        let http = reqwest::Client::builder()
            .timeout(Duration::from_secs(10))
            .build()
            .map_err(|error| format!("failed to build R2 http client: {error}"))?;
        Ok(Self { http, signer })
    }

    pub fn presigned_put(
        &self,
        key: &str,
        content_type: &str,
        content_length: u64,
        expires: Duration,
    ) -> String {
        self.signer
            .presigned_put(key, content_type, content_length, expires, Utc::now())
    }

    pub fn presigned_get(&self, key: &str, expires: Duration) -> String {
        self.signer.presigned_get(key, expires, Utc::now())
    }

    pub async fn head_object(&self, key: &str) -> Result<ObjectMeta, R2Error> {
        let response = self.signed_request(reqwest::Method::HEAD, key).await?;

        if response.status() == reqwest::StatusCode::NOT_FOUND {
            return Err(R2Error::NotFound);
        }
        if !response.status().is_success() {
            return Err(R2Error::Unexpected(response.status().as_u16()));
        }

        let content_length = response
            .headers()
            .get(reqwest::header::CONTENT_LENGTH)
            .and_then(|value| value.to_str().ok())
            .and_then(|value| value.parse::<u64>().ok())
            .unwrap_or(0);
        let content_type = response
            .headers()
            .get(reqwest::header::CONTENT_TYPE)
            .and_then(|value| value.to_str().ok())
            .map(|value| value.to_ascii_lowercase());

        Ok(ObjectMeta {
            content_length,
            content_type,
        })
    }

    pub async fn delete_object(&self, key: &str) -> Result<(), R2Error> {
        let response = self.signed_request(reqwest::Method::DELETE, key).await?;
        if response.status() == reqwest::StatusCode::NOT_FOUND || response.status().is_success() {
            return Ok(());
        }
        Err(R2Error::Unexpected(response.status().as_u16()))
    }

    async fn signed_request(
        &self,
        method: reqwest::Method,
        key: &str,
    ) -> Result<reqwest::Response, R2Error> {
        let path = self.signer.canonical_uri(key);
        let amz_date = Utc::now().format("%Y%m%dT%H%M%SZ").to_string();
        let authorization = self
            .signer
            .authorization_header(method.as_str(), &path, "", &amz_date);

        self.http
            .request(method, format!("https://{}{}", self.signer.host(), path))
            .header("x-amz-content-sha256", EMPTY_PAYLOAD_SHA256)
            .header("x-amz-date", &amz_date)
            .header("authorization", authorization)
            .send()
            .await
            .map_err(|error| R2Error::Transport(error.to_string()))
    }
}
