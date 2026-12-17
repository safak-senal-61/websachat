use axum::{
    Json,
    http::StatusCode,
    response::{IntoResponse, Response},
};
use serde_json::json;

#[derive(Debug)]
pub enum AppError {
    Unauthorized,
    NotFound(&'static str),
    Conflict(&'static str),
    Validation(&'static str),
    Unavailable,
    Internal,
}

impl AppError {
    pub fn internal<E: std::fmt::Display>(error: E) -> Self {
        tracing::error!(error = %error, "internal server error");
        Self::Internal
    }

    pub fn unavailable<E: std::fmt::Display>(error: E) -> Self {
        tracing::error!(error = %error, "upstream service unavailable");
        Self::Unavailable
    }
}

impl IntoResponse for AppError {
    fn into_response(self) -> Response {
        let (status, code, message) = match self {
            Self::Unauthorized => (
                StatusCode::UNAUTHORIZED,
                "unauthorized",
                "Geçerli bir erişim token'ı gerekli.",
            ),
            Self::NotFound(message) => (StatusCode::NOT_FOUND, "not_found", message),
            Self::Conflict(message) => (StatusCode::CONFLICT, "conflict", message),
            Self::Validation(message) => (
                StatusCode::UNPROCESSABLE_ENTITY,
                "validation_error",
                message,
            ),
            Self::Unavailable => (
                StatusCode::SERVICE_UNAVAILABLE,
                "unavailable",
                "Servis şu anda kullanılamıyor.",
            ),
            Self::Internal => (
                StatusCode::INTERNAL_SERVER_ERROR,
                "internal_error",
                "Beklenmeyen bir sunucu hatası oluştu.",
            ),
        };

        (
            status,
            Json(json!({ "error": { "code": code, "message": message } })),
        )
            .into_response()
    }
}
