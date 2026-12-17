use axum::{
    Json,
    http::StatusCode,
    response::{IntoResponse, Response},
};
use websachat_core::error::ApiError;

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

    fn into_api(self) -> ApiError {
        match self {
            Self::Unauthorized => ApiError::Unauthorized,
            Self::NotFound(message) => ApiError::NotFound(message),
            Self::Conflict(message) => ApiError::Conflict(message),
            Self::Validation(message) => ApiError::Validation(message),
            Self::Unavailable => ApiError::Unavailable,
            Self::Internal => ApiError::Internal,
        }
    }
}

impl From<ApiError> for AppError {
    fn from(error: ApiError) -> Self {
        match error {
            ApiError::Unauthorized => Self::Unauthorized,
            ApiError::NotFound(message) => Self::NotFound(message),
            ApiError::Conflict(message) => Self::Conflict(message),
            ApiError::Validation(message) => Self::Validation(message),
            ApiError::Unavailable | ApiError::CallQuotaExhausted => Self::Unavailable,
            ApiError::Internal => Self::Internal,
        }
    }
}

impl IntoResponse for AppError {
    fn into_response(self) -> Response {
        // Status codes, error codes and messages live in websachat-core so the
        // Axum server and the Workers API return identical error bodies.
        let error = self.into_api();
        let status =
            StatusCode::from_u16(error.status()).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR);
        (status, Json(error.body())).into_response()
    }
}
