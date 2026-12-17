//! Agora AccessToken2 ("007") builder for RTC channels.
//!
//! Layout follows Agora's reference implementation (AgoraIO/Tools,
//! `DynamicKey/AgoraDynamicKey`). Tests compare the decompressed token bytes
//! with output of that reference code.

use base64::{Engine, engine::general_purpose::STANDARD};
use hmac::{Hmac, Mac};
use sha2::Sha256;

const PRIVILEGE_JOIN: u16 = 1;
const PRIVILEGE_PUBLISH_AUDIO: u16 = 2;
const PRIVILEGE_PUBLISH_VIDEO: u16 = 3;
const PRIVILEGE_PUBLISH_DATA: u16 = 4;
const SERVICE_RTC: u16 = 1;

fn hmac_sha256(key: &[u8], data: &[u8]) -> Vec<u8> {
    let mut mac = <Hmac<Sha256> as Mac>::new_from_slice(key).expect("hmac accepts any key length");
    mac.update(data);
    mac.finalize().into_bytes().to_vec()
}

fn pack_u16(out: &mut Vec<u8>, value: u16) {
    out.extend_from_slice(&value.to_le_bytes());
}

fn pack_u32(out: &mut Vec<u8>, value: u32) {
    out.extend_from_slice(&value.to_le_bytes());
}

fn pack_str(out: &mut Vec<u8>, value: &[u8]) {
    pack_u16(out, value.len() as u16);
    out.extend_from_slice(value);
}

fn is_hex32(value: &str) -> bool {
    value.len() == 32 && value.bytes().all(|byte| byte.is_ascii_hexdigit())
}

/// Builds a publisher token for `channel` and numeric `uid` (non-zero).
/// `ttl_seconds` applies to both the token and its privileges.
/// Returns `None` when the app id or certificate is malformed.
pub fn build_rtc_token(
    app_id: &str,
    app_certificate: &str,
    channel: &str,
    uid: u32,
    issued_at: u32,
    ttl_seconds: u32,
    salt: u32,
) -> Option<String> {
    if !is_hex32(app_id) || !is_hex32(app_certificate) || channel.is_empty() || uid == 0 {
        return None;
    }

    let signing = hmac_sha256(&issued_at.to_le_bytes(), app_certificate.as_bytes());
    let signing = hmac_sha256(&salt.to_le_bytes(), &signing);

    let mut info = Vec::new();
    pack_str(&mut info, app_id.as_bytes());
    pack_u32(&mut info, issued_at);
    pack_u32(&mut info, ttl_seconds);
    pack_u32(&mut info, salt);
    pack_u16(&mut info, 1);

    pack_u16(&mut info, SERVICE_RTC);
    let privileges = [
        PRIVILEGE_JOIN,
        PRIVILEGE_PUBLISH_AUDIO,
        PRIVILEGE_PUBLISH_VIDEO,
        PRIVILEGE_PUBLISH_DATA,
    ];
    pack_u16(&mut info, privileges.len() as u16);
    for privilege in privileges {
        pack_u16(&mut info, privilege);
        pack_u32(&mut info, ttl_seconds);
    }
    pack_str(&mut info, channel.as_bytes());
    pack_str(&mut info, uid.to_string().as_bytes());

    let signature = hmac_sha256(&signing, &info);
    let mut content = Vec::new();
    pack_str(&mut content, &signature);
    content.extend_from_slice(&info);

    let compressed = miniz_oxide::deflate::compress_to_vec_zlib(&content, 6);
    Some(format!("007{}", STANDARD.encode(compressed)))
}

/// Stable non-zero 32-bit Agora uid derived from a user id.
pub fn uid_for_user(user_id: &uuid::Uuid) -> u32 {
    let bytes = user_id.as_bytes();
    let value = u32::from_be_bytes([bytes[0], bytes[1], bytes[2], bytes[3]]) & 0x7fff_ffff;
    value.max(1)
}

#[cfg(test)]
mod tests {
    use super::*;

    const APP_ID: &str = "970CA35de60c44645bbae8a215061b33";
    const CERT: &str = "5CFd2fd1755d40ecb72977518be15d3b";
    /// Decompressed token bytes produced by Agora's Python reference builder.
    const REFERENCE_HEX: &str = "2000633944b06a223107d02909da13952411b498e068508ccff0642dd389a5c79af22000393730434133356465363063343436343562626165386132313530363162333300f15365100e000040e201000100010004000100100e00000200100e00000300100e00000400100e00000600726f6f6d2d3102003432";

    fn hex(bytes: &[u8]) -> String {
        bytes.iter().map(|byte| format!("{byte:02x}")).collect()
    }

    #[test]
    fn matches_agora_reference_bytes() {
        let token = build_rtc_token(APP_ID, CERT, "room-1", 42, 1_700_000_000, 3600, 123_456)
            .expect("token");
        assert!(token.starts_with("007"));
        let compressed = STANDARD.decode(&token[3..]).expect("base64");
        let raw = miniz_oxide::inflate::decompress_to_vec_zlib(&compressed).expect("zlib");
        assert_eq!(hex(&raw), REFERENCE_HEX);
    }

    #[test]
    fn rejects_malformed_credentials_and_zero_uid() {
        assert!(build_rtc_token("short", CERT, "c", 1, 1, 60, 1).is_none());
        assert!(build_rtc_token(APP_ID, "zz", "c", 1, 1, 60, 1).is_none());
        assert!(build_rtc_token(APP_ID, CERT, "", 1, 1, 60, 1).is_none());
        assert!(build_rtc_token(APP_ID, CERT, "c", 0, 1, 60, 1).is_none());
    }

    #[test]
    fn uid_is_stable_and_non_zero() {
        let id = uuid::Uuid::nil();
        assert_eq!(uid_for_user(&id), 1);
        let other = uuid::Uuid::parse_str("aaaaaaaa-0000-4000-8000-00000000c0de").unwrap();
        assert_eq!(uid_for_user(&other), uid_for_user(&other));
        assert_ne!(uid_for_user(&other), 0);
    }
}
