//! CORS allow-list. Nothing is allowed unless the origin is explicitly configured.

pub const ALLOW_METHODS: &str = "GET, POST, PUT, DELETE, OPTIONS";
pub const ALLOW_HEADERS: &str = "Authorization, Content-Type, X-Request-Id";
pub const MAX_AGE: &str = "3600";

/// Parses `CORS_ALLOWED_ORIGINS` (comma separated). `*` is ignored on purpose:
/// the API never reflects arbitrary origins.
pub fn parse_allowed_origins(value: &str) -> Vec<String> {
    value
        .split(',')
        .map(|origin| origin.trim().trim_end_matches('/'))
        .filter(|origin| !origin.is_empty() && *origin != "*")
        .map(str::to_string)
        .collect()
}

/// Returns the origin to echo back, if it is allowed.
pub fn allowed_origin<'a>(origin: Option<&'a str>, allowed: &[String]) -> Option<&'a str> {
    let origin = origin?;
    allowed
        .iter()
        .any(|candidate| candidate == origin)
        .then_some(origin)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_list_and_drops_wildcards() {
        let parsed = parse_allowed_origins(" https://a.example/ , https://b.example,*, ");
        assert_eq!(parsed, vec!["https://a.example", "https://b.example"]);
        assert!(parse_allowed_origins("").is_empty());
        assert!(parse_allowed_origins("*").is_empty());
    }

    #[test]
    fn only_exact_origins_are_allowed() {
        let allowed = parse_allowed_origins("https://app.example");
        assert_eq!(
            allowed_origin(Some("https://app.example"), &allowed),
            Some("https://app.example")
        );
        assert_eq!(allowed_origin(Some("https://evil.example"), &allowed), None);
        assert_eq!(
            allowed_origin(Some("https://app.example.evil"), &allowed),
            None
        );
        assert_eq!(allowed_origin(None, &allowed), None);
        assert_eq!(allowed_origin(Some("https://app.example"), &[]), None);
    }
}
