//! Minimal Cloudflare R2 (S3-compatible) client.
//!
//! Only the operations the media API needs are implemented:
//! presigned PUT/GET URLs (query-string SigV4) and signed HEAD/DELETE requests.
//! Secrets never leave the process; nothing here is logged.

use std::time::Duration;

use chrono::{DateTime, Utc};
use hmac::{Hmac, Mac};
use sha2::{Digest, Sha256};

type HmacSha256 = Hmac<Sha256>;

const ALGORITHM: &str = "AWS4-HMAC-SHA256";
const UNSIGNED_PAYLOAD: &str = "UNSIGNED-PAYLOAD";
const EMPTY_PAYLOAD_SHA256: &str =
    "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855";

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
    host: String,
    bucket: String,
    region: String,
    access_key_id: String,
    secret_access_key: String,
}

impl R2Client {
    pub fn new(
        endpoint: &str,
        bucket: String,
        region: String,
        access_key_id: String,
        secret_access_key: String,
    ) -> Result<Self, String> {
        let trimmed = endpoint.trim().trim_end_matches('/');
        let host = trimmed
            .strip_prefix("https://")
            .or_else(|| trimmed.strip_prefix("http://"))
            .unwrap_or(trimmed);
        let host = host.split('/').next().unwrap_or_default().to_string();
        if host.is_empty() {
            return Err("R2_ENDPOINT must contain a host".to_string());
        }
        if bucket.trim().is_empty() {
            return Err("R2_BUCKET_NAME must not be empty".to_string());
        }
        if access_key_id.trim().is_empty() || secret_access_key.trim().is_empty() {
            return Err("R2 credentials must not be empty".to_string());
        }

        let http = reqwest::Client::builder()
            .timeout(Duration::from_secs(10))
            .build()
            .map_err(|error| format!("failed to build R2 http client: {error}"))?;

        Ok(Self {
            http,
            host,
            bucket,
            region,
            access_key_id,
            secret_access_key,
        })
    }

    pub fn presigned_put(&self, key: &str, content_type: &str, expires: Duration) -> String {
        self.presign("PUT", key, Some(content_type), expires, Utc::now())
    }

    pub fn presigned_get(&self, key: &str, expires: Duration) -> String {
        self.presign("GET", key, None, expires, Utc::now())
    }

    pub async fn head_object(&self, key: &str) -> Result<ObjectMeta, R2Error> {
        let path = self.canonical_uri(key);
        let amz_date = Utc::now().format("%Y%m%dT%H%M%SZ").to_string();
        let authorization = self.authorization_header("HEAD", &path, "", &amz_date);

        let response = self
            .http
            .head(format!("https://{}{}", self.host, path))
            .header("x-amz-content-sha256", EMPTY_PAYLOAD_SHA256)
            .header("x-amz-date", &amz_date)
            .header("authorization", authorization)
            .send()
            .await
            .map_err(|error| R2Error::Transport(error.to_string()))?;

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
        let path = self.canonical_uri(key);
        let amz_date = Utc::now().format("%Y%m%dT%H%M%SZ").to_string();
        let authorization = self.authorization_header("DELETE", &path, "", &amz_date);

        let response = self
            .http
            .delete(format!("https://{}{}", self.host, path))
            .header("x-amz-content-sha256", EMPTY_PAYLOAD_SHA256)
            .header("x-amz-date", &amz_date)
            .header("authorization", authorization)
            .send()
            .await
            .map_err(|error| R2Error::Transport(error.to_string()))?;

        if response.status() == reqwest::StatusCode::NOT_FOUND || response.status().is_success() {
            return Ok(());
        }
        Err(R2Error::Unexpected(response.status().as_u16()))
    }

    fn canonical_uri(&self, key: &str) -> String {
        let encoded_key: Vec<String> = key.split('/').map(uri_encode).collect();
        format!("/{}/{}", self.bucket, encoded_key.join("/"))
    }

    fn scope(&self, date: &str) -> String {
        format!("{}/{}/s3/aws4_request", date, self.region)
    }

    fn signing_key(&self, date: &str) -> Vec<u8> {
        let k_date = hmac(
            format!("AWS4{}", self.secret_access_key).as_bytes(),
            date.as_bytes(),
        );
        let k_region = hmac(&k_date, self.region.as_bytes());
        let k_service = hmac(&k_region, b"s3");
        hmac(&k_service, b"aws4_request")
    }

    fn presign(
        &self,
        method: &str,
        key: &str,
        content_type: Option<&str>,
        expires: Duration,
        now: DateTime<Utc>,
    ) -> String {
        let path = self.canonical_uri(key);
        let amz_date = now.format("%Y%m%dT%H%M%SZ").to_string();
        let date = now.format("%Y%m%d").to_string();
        let scope = self.scope(&date);
        let expires_seconds = expires.as_secs().clamp(1, 604_800).to_string();

        let signed_headers = if content_type.is_some() {
            "content-type;host"
        } else {
            "host"
        };

        let canonical_headers = match content_type {
            Some(value) => format!(
                "content-type:{}\nhost:{}\n",
                value.trim().to_ascii_lowercase(),
                self.host
            ),
            None => format!("host:{}\n", self.host),
        };

        let credential = format!("{}/{}", self.access_key_id, scope);
        let mut params = [
            ("X-Amz-Algorithm".to_string(), ALGORITHM.to_string()),
            ("X-Amz-Credential".to_string(), credential),
            ("X-Amz-Date".to_string(), amz_date.clone()),
            ("X-Amz-Expires".to_string(), expires_seconds),
            (
                "X-Amz-SignedHeaders".to_string(),
                signed_headers.to_string(),
            ),
        ];
        params.sort_by(|left, right| left.0.cmp(&right.0));
        let canonical_query = params
            .iter()
            .map(|(name, value)| format!("{}={}", uri_encode(name), uri_encode(value)))
            .collect::<Vec<_>>()
            .join("&");

        let canonical_request = format!(
            "{method}\n{path}\n{canonical_query}\n{canonical_headers}\n{signed_headers}\n{UNSIGNED_PAYLOAD}"
        );
        let string_to_sign = format!(
            "{ALGORITHM}\n{amz_date}\n{scope}\n{}",
            hex(&sha256_hex_bytes(&canonical_request))
        );
        let signature = hex(&hmac(&self.signing_key(&date), string_to_sign.as_bytes()));

        format!(
            "https://{host}{path}?{canonical_query}&X-Amz-Signature={signature}",
            host = self.host
        )
    }

    fn authorization_header(
        &self,
        method: &str,
        path: &str,
        query: &str,
        amz_date: &str,
    ) -> String {
        let date = &amz_date[..8];
        let scope = self.scope(date);
        let signed_headers = "host;x-amz-content-sha256;x-amz-date";
        let canonical_headers = format!(
            "host:{}\nx-amz-content-sha256:{}\nx-amz-date:{}\n",
            self.host, EMPTY_PAYLOAD_SHA256, amz_date
        );
        let canonical_request = format!(
            "{method}\n{path}\n{query}\n{canonical_headers}\n{signed_headers}\n{EMPTY_PAYLOAD_SHA256}"
        );
        let string_to_sign = format!(
            "{ALGORITHM}\n{amz_date}\n{scope}\n{}",
            hex(&sha256_hex_bytes(&canonical_request))
        );
        let signature = hex(&hmac(&self.signing_key(date), string_to_sign.as_bytes()));

        format!(
            "{ALGORITHM} Credential={}/{}, SignedHeaders={signed_headers}, Signature={signature}",
            self.access_key_id, scope
        )
    }
}

fn hmac(key: &[u8], data: &[u8]) -> Vec<u8> {
    let mut mac = HmacSha256::new_from_slice(key).expect("HMAC accepts keys of any length");
    mac.update(data);
    mac.finalize().into_bytes().to_vec()
}

fn sha256_hex_bytes(data: &str) -> Vec<u8> {
    let mut hasher = Sha256::new();
    hasher.update(data.as_bytes());
    hasher.finalize().to_vec()
}

fn hex(bytes: &[u8]) -> String {
    let mut output = String::with_capacity(bytes.len() * 2);
    for byte in bytes {
        output.push_str(&format!("{byte:02x}"));
    }
    output
}

/// RFC 3986 encoding with the AWS unreserved set, as required by SigV4.
fn uri_encode(value: &str) -> String {
    let mut encoded = String::with_capacity(value.len());
    for byte in value.as_bytes() {
        let unreserved = byte.is_ascii_alphanumeric() || matches!(*byte, b'-' | b'_' | b'.' | b'~');
        if unreserved {
            encoded.push(*byte as char);
        } else {
            encoded.push_str(&format!("%{byte:02X}"));
        }
    }
    encoded
}

#[cfg(test)]
mod protocol_tests {
    use super::uri_encode;

    #[test]
    fn encodes_only_reserved_characters() {
        assert_eq!(uri_encode("u/abc-123_x.y~z"), "u%2Fabc-123_x.y~z");
        assert_eq!(uri_encode("a b"), "a%20b");
        assert_eq!(uri_encode("ğ"), "%C4%9F");
    }
}

#[cfg(test)]
mod signing_tests {
    use std::time::Duration;

    use chrono::{TimeZone, Utc};

    use super::R2Client;

    fn client() -> R2Client {
        R2Client::new(
            "https://exampleaccount.r2.cloudflarestorage.com",
            "websachat-media".to_string(),
            "auto".to_string(),
            "AKIAIOSFODNN7EXAMPLE".to_string(),
            "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY".to_string(),
        )
        .expect("client should build")
    }

    #[test]
    fn presigned_put_signs_content_type_and_host() {
        let client = client();
        let now = Utc.with_ymd_and_hms(2026, 1, 2, 3, 4, 5).unwrap();
        let url = client.presign(
            "PUT",
            "u/owner/photo.png",
            Some("image/png"),
            Duration::from_secs(600),
            now,
        );

        assert!(url.starts_with(
            "https://exampleaccount.r2.cloudflarestorage.com/websachat-media/u/owner/photo.png?X-Amz-Algorithm=AWS4-HMAC-SHA256"
        ));
        assert!(url.contains(
            "X-Amz-Credential=AKIAIOSFODNN7EXAMPLE%2F20260102%2Fauto%2Fs3%2Faws4_request"
        ));
        assert!(url.contains("X-Amz-Date=20260102T030405Z"));
        assert!(url.contains("X-Amz-Expires=600"));
        assert!(url.contains("X-Amz-SignedHeaders=content-type%3Bhost"));
        assert!(url.contains("&X-Amz-Signature="));
    }

    #[test]
    fn presigned_get_signs_host_only() {
        let client = client();
        let now = Utc.with_ymd_and_hms(2026, 1, 2, 3, 4, 5).unwrap();
        let url = client.presign(
            "GET",
            "u/owner/photo.png",
            None,
            Duration::from_secs(300),
            now,
        );

        assert!(url.contains("X-Amz-SignedHeaders=host"));
        assert!(!url.contains("content-type"));
    }

    /// Reference signatures produced by botocore's S3SigV4QueryAuth
    /// with the same inputs (credentials, region "auto", fixed timestamp).
    #[test]
    fn matches_reference_signatures() {
        let client = client();
        let now = Utc.with_ymd_and_hms(2026, 1, 2, 3, 4, 5).unwrap();

        let put = client.presign(
            "PUT",
            "u/owner/photo.png",
            Some("image/png"),
            Duration::from_secs(600),
            now,
        );
        assert!(put.ends_with(
            "X-Amz-Signature=5b941852f62b38ec393e044abb063d9720758343e909d40af17365b6be93ce8f"
        ));

        let get = client.presign(
            "GET",
            "u/owner/photo.png",
            None,
            Duration::from_secs(300),
            now,
        );
        assert!(get.ends_with(
            "X-Amz-Signature=1429a8442f09398d30f57f5ad5f1a9cec7fad64a5d23284939a0dc62a676e37a"
        ));
    }

    /// Reference headers from botocore's S3SigV4Auth (header-based signing).
    #[test]
    fn matches_reference_authorization_headers() {
        let client = client();
        let path = client.canonical_uri("u/owner/photo.png");

        let head = client.authorization_header("HEAD", &path, "", "20260102T030405Z");
        assert_eq!(
            head,
            "AWS4-HMAC-SHA256 Credential=AKIAIOSFODNN7EXAMPLE/20260102/auto/s3/aws4_request, SignedHeaders=host;x-amz-content-sha256;x-amz-date, Signature=1aba941af457758c1418b74786ff765632f692d420db830760a84edcaabd7b71"
        );

        let delete = client.authorization_header("DELETE", &path, "", "20260102T030405Z");
        assert_eq!(
            delete,
            "AWS4-HMAC-SHA256 Credential=AKIAIOSFODNN7EXAMPLE/20260102/auto/s3/aws4_request, SignedHeaders=host;x-amz-content-sha256;x-amz-date, Signature=e70f77cff68dcbb3cbf8b3883ca5cd1372bed6dc53c61fcf0d0fdb46474687a2"
        );
    }

    #[test]
    fn signature_is_stable_for_fixed_time_and_input() {
        let client = client();
        let now = Utc.with_ymd_and_hms(2026, 1, 2, 3, 4, 5).unwrap();
        let first = client.presign(
            "GET",
            "u/owner/photo.png",
            None,
            Duration::from_secs(300),
            now,
        );
        let second = client.presign(
            "GET",
            "u/owner/photo.png",
            None,
            Duration::from_secs(300),
            now,
        );
        assert_eq!(first, second);
        assert_eq!(
            first
                .rsplit_once("X-Amz-Signature=")
                .map(|(_, value)| value.len()),
            Some(64)
        );
    }
}
