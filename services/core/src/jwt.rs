//! Runtime-independent JWT handling for Supabase access tokens.
//!
//! Signature verification is platform specific (WebCrypto on Workers), so this
//! module only parses the token and validates the claims. Callers MUST verify
//! the signature over [`ParsedJwt::signing_input`] before trusting the claims.

use base64::{Engine, engine::general_purpose::URL_SAFE_NO_PAD};
use serde::Deserialize;
use uuid::Uuid;

use crate::error::ApiError;

/// Allowed clock skew when checking `exp` / `nbf`.
pub const LEEWAY_SECONDS: i64 = 60;

#[derive(Deserialize)]
struct Header {
    alg: String,
    kid: Option<String>,
}

#[derive(Deserialize)]
struct Claims {
    sub: String,
    exp: i64,
    nbf: Option<i64>,
    iss: Option<String>,
    aud: Option<Audience>,
}

#[derive(Deserialize)]
#[serde(untagged)]
enum Audience {
    One(String),
    Many(Vec<String>),
}

pub struct ParsedJwt {
    pub kid: String,
    /// `<header>.<payload>` exactly as received; this is what the signature covers.
    pub signing_input: String,
    /// Raw (r || s) ES256 signature, 64 bytes.
    pub signature: Vec<u8>,
    claims: Claims,
}

pub fn parse(token: &str) -> Result<ParsedJwt, ApiError> {
    let mut parts = token.split('.');
    let (Some(header_b64), Some(payload_b64), Some(signature_b64), None) =
        (parts.next(), parts.next(), parts.next(), parts.next())
    else {
        return Err(ApiError::Unauthorized);
    };

    let header: Header = decode_json(header_b64)?;
    // Only ES256 is accepted: rejects `none` and HS256 downgrade/confusion attacks.
    if header.alg != "ES256" {
        return Err(ApiError::Unauthorized);
    }
    let kid = header.kid.ok_or(ApiError::Unauthorized)?;
    let claims: Claims = decode_json(payload_b64)?;
    let signature = URL_SAFE_NO_PAD
        .decode(signature_b64)
        .map_err(|_| ApiError::Unauthorized)?;
    if signature.len() != 64 {
        return Err(ApiError::Unauthorized);
    }

    Ok(ParsedJwt {
        kid,
        signing_input: format!("{header_b64}.{payload_b64}"),
        signature,
        claims,
    })
}

impl ParsedJwt {
    /// Validates issuer, audience and time claims; returns the Supabase user id.
    pub fn validate(&self, issuer: &str, audience: &str, now_unix: i64) -> Result<Uuid, ApiError> {
        let claims = &self.claims;
        if claims.iss.as_deref() != Some(issuer) {
            return Err(ApiError::Unauthorized);
        }
        let audience_ok = match &claims.aud {
            Some(Audience::One(value)) => value == audience,
            Some(Audience::Many(values)) => values.iter().any(|value| value == audience),
            None => false,
        };
        if !audience_ok {
            return Err(ApiError::Unauthorized);
        }
        if claims.exp + LEEWAY_SECONDS <= now_unix {
            return Err(ApiError::Unauthorized);
        }
        if claims
            .nbf
            .is_some_and(|nbf| nbf - LEEWAY_SECONDS > now_unix)
        {
            return Err(ApiError::Unauthorized);
        }
        Uuid::parse_str(&claims.sub).map_err(|_| ApiError::Unauthorized)
    }
}

/// Extracts the token from an `Authorization: Bearer <token>` header value.
pub fn bearer_token(header_value: Option<&str>) -> Result<&str, ApiError> {
    header_value
        .and_then(|value| value.strip_prefix("Bearer "))
        .filter(|value| !value.trim().is_empty())
        .ok_or(ApiError::Unauthorized)
}

fn decode_json<T: for<'de> Deserialize<'de>>(segment: &str) -> Result<T, ApiError> {
    let bytes = URL_SAFE_NO_PAD
        .decode(segment)
        .map_err(|_| ApiError::Unauthorized)?;
    serde_json::from_slice(&bytes).map_err(|_| ApiError::Unauthorized)
}

#[cfg(test)]
mod tests {
    use super::*;

    const ISS: &str = "https://p.supabase.co/auth/v1";
    const SUB: &str = "6f1c1b0e-6a52-4b43-9f5d-5d0f5f4f9a11";

    fn b64(value: &str) -> String {
        URL_SAFE_NO_PAD.encode(value)
    }

    fn token(header: &str, payload: &str) -> String {
        format!(
            "{}.{}.{}",
            b64(header),
            b64(payload),
            URL_SAFE_NO_PAD.encode([7u8; 64])
        )
    }

    fn good_payload(exp: i64) -> String {
        format!(r#"{{"sub":"{SUB}","exp":{exp},"iss":"{ISS}","aud":"authenticated"}}"#)
    }

    const GOOD_HEADER: &str = r#"{"alg":"ES256","kid":"k1","typ":"JWT"}"#;

    #[test]
    fn accepts_valid_claims() {
        let jwt = parse(&token(GOOD_HEADER, &good_payload(2_000))).unwrap();
        assert_eq!(jwt.kid, "k1");
        assert_eq!(
            jwt.validate(ISS, "authenticated", 1_000)
                .unwrap()
                .to_string(),
            SUB
        );
    }

    #[test]
    fn rejects_expired_token_beyond_leeway() {
        let jwt = parse(&token(GOOD_HEADER, &good_payload(1_000))).unwrap();
        assert!(
            jwt.validate(ISS, "authenticated", 1_000 + LEEWAY_SECONDS)
                .is_err()
        );
        assert!(
            jwt.validate(ISS, "authenticated", 1_000 + LEEWAY_SECONDS - 1)
                .is_ok()
        );
    }

    #[test]
    fn rejects_wrong_issuer_or_audience() {
        let jwt = parse(&token(GOOD_HEADER, &good_payload(2_000))).unwrap();
        assert!(
            jwt.validate("https://evil/auth/v1", "authenticated", 1_000)
                .is_err()
        );
        assert!(jwt.validate(ISS, "anon", 1_000).is_err());
    }

    #[test]
    fn accepts_audience_array() {
        let payload =
            format!(r#"{{"sub":"{SUB}","exp":2000,"iss":"{ISS}","aud":["x","authenticated"]}}"#);
        let jwt = parse(&token(GOOD_HEADER, &payload)).unwrap();
        assert!(jwt.validate(ISS, "authenticated", 1_000).is_ok());
    }

    #[test]
    fn rejects_not_before_in_future() {
        let payload = format!(
            r#"{{"sub":"{SUB}","exp":9000,"nbf":5000,"iss":"{ISS}","aud":"authenticated"}}"#
        );
        let jwt = parse(&token(GOOD_HEADER, &payload)).unwrap();
        assert!(jwt.validate(ISS, "authenticated", 1_000).is_err());
    }

    #[test]
    fn rejects_non_es256_algorithms() {
        for alg in ["none", "HS256", "RS256"] {
            let header = format!(r#"{{"alg":"{alg}","kid":"k1"}}"#);
            assert!(parse(&token(&header, &good_payload(2_000))).is_err());
        }
    }

    #[test]
    fn rejects_missing_kid_bad_sub_and_malformed_tokens() {
        assert!(parse(&token(r#"{"alg":"ES256"}"#, &good_payload(2_000))).is_err());
        let payload =
            format!(r#"{{"sub":"not-a-uuid","exp":2000,"iss":"{ISS}","aud":"authenticated"}}"#);
        let jwt = parse(&token(GOOD_HEADER, &payload)).unwrap();
        assert!(jwt.validate(ISS, "authenticated", 1_000).is_err());
        assert!(parse("a.b").is_err());
        assert!(parse("a.b.c.d").is_err());
        assert!(parse("!!.!!.!!").is_err());
    }

    #[test]
    fn extracts_bearer_token() {
        assert_eq!(bearer_token(Some("Bearer abc")).unwrap(), "abc");
        assert!(bearer_token(Some("Basic abc")).is_err());
        assert!(bearer_token(Some("Bearer   ")).is_err());
        assert!(bearer_token(None).is_err());
    }
}
