//! Input validation and media rules shared by every runtime.

use crate::error::ApiError;

pub const MIB: i64 = 1024 * 1024;

pub fn normalize_handle(value: &str) -> Result<String, ApiError> {
    let handle = value.trim();
    let valid_length = (3..=30).contains(&handle.len());
    let valid_chars = handle
        .bytes()
        .all(|byte| byte.is_ascii_lowercase() || byte.is_ascii_digit() || byte == b'_');
    if !valid_length || !valid_chars {
        return Err(ApiError::Validation(
            "Kullanıcı adı 3-30 karakter olmalı; yalnızca küçük harf, rakam ve alt çizgi içermeli.",
        ));
    }
    Ok(handle.to_string())
}

/// Returns the trimmed display name or a validation error.
pub fn validate_display_name(value: &str) -> Result<&str, ApiError> {
    let display_name = value.trim();
    if display_name.is_empty() || display_name.chars().count() > 80 {
        return Err(ApiError::Validation(
            "Görünen ad 1 ile 80 karakter arasında olmalı.",
        ));
    }
    Ok(display_name)
}

/// Trims the bio and drops empty values. Errors when longer than 300 characters.
pub fn normalize_bio(value: Option<String>) -> Result<Option<String>, ApiError> {
    let bio = value
        .map(|value| value.trim().to_string())
        .filter(|value| !value.is_empty());
    if bio
        .as_ref()
        .is_some_and(|value| value.chars().count() > 300)
    {
        return Err(ApiError::Validation(
            "Biyografi en fazla 300 karakter olabilir.",
        ));
    }
    Ok(bio)
}

pub fn validate_caption(value: &str) -> Result<&str, ApiError> {
    let caption = value.trim();
    if caption.is_empty() || caption.chars().count() > 2200 {
        return Err(ApiError::Validation(
            "Gönderi metni 1 ile 2200 karakter arasında olmalı.",
        ));
    }
    Ok(caption)
}

pub fn normalize_visibility(value: Option<String>) -> Result<String, ApiError> {
    let visibility = value.unwrap_or_else(|| "public".to_string());
    if !matches!(visibility.as_str(), "public" | "followers" | "private") {
        return Err(ApiError::Validation("Geçersiz görünürlük değeri."));
    }
    Ok(visibility)
}

pub fn feed_limit(requested: Option<i64>) -> i64 {
    requested.unwrap_or(20).clamp(1, 50)
}

pub struct MimeRule {
    pub extension: &'static str,
    pub max_bytes: i64,
}

pub fn mime_rule(mime: &str) -> Option<MimeRule> {
    let (extension, max_bytes) = match mime {
        "image/jpeg" => ("jpg", 10 * MIB),
        "image/png" => ("png", 10 * MIB),
        "image/webp" => ("webp", 10 * MIB),
        "image/heic" => ("heic", 15 * MIB),
        "image/avif" => ("avif", 10 * MIB),
        "video/mp4" => ("mp4", 100 * MIB),
        "video/quicktime" => ("mov", 100 * MIB),
        "video/webm" => ("webm", 100 * MIB),
        "audio/mpeg" => ("mp3", 25 * MIB),
        "audio/mp4" => ("m4a", 25 * MIB),
        "audio/aac" => ("aac", 25 * MIB),
        "audio/ogg" => ("ogg", 25 * MIB),
        "audio/wav" => ("wav", 25 * MIB),
        _ => return None,
    };
    Some(MimeRule {
        extension,
        max_bytes,
    })
}

pub fn normalize_mime(value: &str) -> String {
    value
        .split(';')
        .next()
        .unwrap_or_default()
        .trim()
        .to_ascii_lowercase()
}

/// Validates an upload request and returns the rule for its MIME type.
pub fn validate_upload(mime_type: &str, byte_size: i64) -> Result<MimeRule, ApiError> {
    let rule = mime_rule(mime_type).ok_or(ApiError::Validation(
        "Desteklenmeyen dosya türü. Yalnızca görsel, video ve ses dosyaları yüklenebilir.",
    ))?;
    if byte_size <= 0 {
        return Err(ApiError::Validation("Dosya boyutu sıfırdan büyük olmalı."));
    }
    if byte_size > rule.max_bytes {
        return Err(ApiError::Validation(
            "Dosya boyutu bu tür için izin verilen sınırı aşıyor.",
        ));
    }
    Ok(rule)
}

/// Trims and lowercases an e-mail address and rejects obviously invalid input.
/// The address is only used to reach Supabase and OneSignal, so the check stays
/// deliberately small: length, a single `@`, and a dotted domain.
pub fn normalize_email(value: &str) -> Result<String, ApiError> {
    let email = value.trim().to_ascii_lowercase();
    let invalid = || ApiError::Validation("Geçerli bir e-posta adresi gir.");
    if email.len() < 5 || email.len() > 254 || email.chars().any(char::is_whitespace) {
        return Err(invalid());
    }
    let mut parts = email.split('@');
    let (Some(local), Some(domain), None) = (parts.next(), parts.next(), parts.next()) else {
        return Err(invalid());
    };
    let dotted = domain.contains('.') && !domain.starts_with('.');
    if local.is_empty() || !dotted || domain.ends_with('.') {
        return Err(invalid());
    }
    Ok(email)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn normalizes_valid_handle() {
        assert_eq!(normalize_handle("  deniz_42 ").unwrap(), "deniz_42");
    }

    #[test]
    fn rejects_invalid_handles() {
        assert!(normalize_handle("ab").is_err());
        assert!(normalize_handle("Deniz").is_err());
        assert!(normalize_handle("deniz-42").is_err());
        assert!(normalize_handle("deniz 42").is_err());
        assert!(normalize_handle(&"a".repeat(31)).is_err());
    }

    #[test]
    fn validates_profile_fields() {
        assert!(validate_display_name("  ").is_err());
        assert!(validate_display_name(&"x".repeat(81)).is_err());
        assert_eq!(validate_display_name(" Deniz ").unwrap(), "Deniz");
        assert_eq!(normalize_bio(Some("   ".into())).unwrap(), None);
        assert!(normalize_bio(Some("x".repeat(301))).is_err());
    }

    #[test]
    fn validates_posts() {
        assert!(validate_caption("").is_err());
        assert!(validate_caption(&"x".repeat(2201)).is_err());
        assert_eq!(validate_caption(" merhaba ").unwrap(), "merhaba");
        assert_eq!(normalize_visibility(None).unwrap(), "public");
        assert!(normalize_visibility(Some("everyone".into())).is_err());
        assert_eq!(feed_limit(None), 20);
        assert_eq!(feed_limit(Some(0)), 1);
        assert_eq!(feed_limit(Some(500)), 50);
    }

    #[test]
    fn normalizes_mime_with_parameters() {
        assert_eq!(normalize_mime("Image/PNG; charset=binary"), "image/png");
    }

    #[test]
    fn rejects_executable_types() {
        assert!(mime_rule("application/x-msdownload").is_none());
        assert!(mime_rule("text/html").is_none());
    }

    #[test]
    fn accepts_images_and_limits_video() {
        let image = mime_rule("image/png").expect("png should be allowed");
        assert_eq!(image.extension, "png");
        assert_eq!(image.max_bytes, 10 * MIB);
        let video = mime_rule("video/mp4").expect("mp4 should be allowed");
        assert_eq!(video.max_bytes, 100 * MIB);
    }

    #[test]
    fn upload_validation_enforces_size() {
        assert!(validate_upload("image/png", 0).is_err());
        assert!(validate_upload("image/png", 10 * MIB + 1).is_err());
        assert!(validate_upload("image/png", 10 * MIB).is_ok());
        assert!(validate_upload("text/html", 10).is_err());
    }
}
