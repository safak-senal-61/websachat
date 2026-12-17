//! API error model. Status codes, error codes and Turkish messages are the
//! public contract with the Flutter client and must stay stable.

use serde_json::{Value, json};

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ApiError {
    Unauthorized,
    NotFound(&'static str),
    Conflict(&'static str),
    Validation(&'static str),
    Unavailable,
    /// Both call providers reached their configured monthly free quota.
    CallQuotaExhausted,
    Internal,
}

impl ApiError {
    pub fn status(&self) -> u16 {
        match self {
            Self::Unauthorized => 401,
            Self::NotFound(_) => 404,
            Self::Conflict(_) => 409,
            Self::Validation(_) => 422,
            Self::Unavailable | Self::CallQuotaExhausted => 503,
            Self::Internal => 500,
        }
    }

    pub fn code(&self) -> &'static str {
        match self {
            Self::Unauthorized => "unauthorized",
            Self::NotFound(_) => "not_found",
            Self::Conflict(_) => "conflict",
            Self::Validation(_) => "validation_error",
            Self::Unavailable => "unavailable",
            Self::CallQuotaExhausted => "calls_quota_exhausted",
            Self::Internal => "internal_error",
        }
    }

    pub fn message(&self) -> &'static str {
        match self {
            Self::Unauthorized => "Geçerli bir erişim token'ı gerekli.",
            Self::NotFound(message) | Self::Conflict(message) | Self::Validation(message) => {
                message
            }
            Self::Unavailable => "Servis şu anda kullanılamıyor.",
            Self::CallQuotaExhausted => "Görüşme kotası bu ay için doldu.",
            Self::Internal => "Beklenmeyen bir sunucu hatası oluştu.",
        }
    }

    pub fn body(&self) -> Value {
        json!({ "error": { "code": self.code(), "message": self.message() } })
    }
}

#[cfg(test)]
mod tests {
    use super::ApiError;

    #[test]
    fn error_contract_is_stable() {
        let cases = [
            (ApiError::Unauthorized, 401, "unauthorized"),
            (ApiError::NotFound("x"), 404, "not_found"),
            (ApiError::Conflict("x"), 409, "conflict"),
            (ApiError::Validation("x"), 422, "validation_error"),
            (ApiError::Unavailable, 503, "unavailable"),
            (ApiError::Internal, 500, "internal_error"),
        ];
        for (error, status, code) in cases {
            assert_eq!(error.status(), status);
            assert_eq!(error.body()["error"]["code"], code);
        }
        assert_eq!(
            ApiError::Unauthorized.body()["error"]["message"],
            "Geçerli bir erişim token'ı gerekli."
        );
    }
}
