//! JSON response/request shapes. Field names and types are the wire contract.

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

#[derive(Serialize)]
pub struct ChatMessageDto {
    pub id: Uuid,
    pub text: String,
    pub is_mine: bool,
}

#[derive(Serialize)]
pub struct ConversationDto {
    pub id: Uuid,
    pub name: String,
    pub unread_count: i64,
    pub messages: Vec<ChatMessageDto>,
}

#[derive(Deserialize)]
pub struct SendMessageRequest {
    pub text: String,
}

#[derive(Serialize)]
pub struct HealthResponse {
    pub status: &'static str,
    pub database: &'static str,
}

#[derive(Serialize)]
pub struct ProfileDto {
    pub id: Uuid,
    pub handle: String,
    pub display_name: String,
    pub bio: Option<String>,
    pub is_private: bool,
}

#[derive(Serialize)]
pub struct FeedAuthorDto {
    pub id: Uuid,
    pub handle: String,
    pub display_name: String,
}

#[derive(Serialize)]
pub struct FeedPostDto {
    pub id: Uuid,
    pub caption: Option<String>,
    pub visibility: String,
    pub created_at: DateTime<Utc>,
    pub author: FeedAuthorDto,
    pub like_count: i64,
    pub comment_count: i64,
}

#[derive(Serialize)]
pub struct PostDto {
    pub id: Uuid,
    pub caption: String,
    pub visibility: String,
    pub created_at: DateTime<Utc>,
}

#[derive(Deserialize)]
pub struct UpsertProfileRequest {
    pub handle: String,
    pub display_name: String,
    pub bio: Option<String>,
}

#[derive(Deserialize)]
pub struct CreatePostRequest {
    pub caption: String,
    pub visibility: Option<String>,
}

#[derive(Deserialize)]
pub struct CreateUploadRequest {
    pub mime_type: String,
    pub byte_size: i64,
}

#[derive(Serialize)]
pub struct UploadTicket {
    pub media_id: Uuid,
    pub upload_url: String,
    pub method: &'static str,
    pub headers: std::collections::BTreeMap<String, String>,
    pub expires_in: u64,
}

#[derive(Serialize)]
pub struct MediaAssetDto {
    pub id: Uuid,
    pub status: String,
    pub mime_type: String,
    pub byte_size: i64,
}

#[derive(Serialize)]
pub struct MediaUrlDto {
    pub url: String,
    pub expires_in: u64,
}

#[derive(Deserialize)]
pub struct PasswordCodeRequest {
    pub email: String,
}

#[derive(Deserialize)]
pub struct PasswordVerifyRequest {
    pub email: String,
    pub code: String,
}

#[derive(Serialize)]
pub struct PasswordCodeResponse {
    pub status: &'static str,
}

/// Doğrulama sonrası dönen kısa ömürlü oturum; istemci yeni şifreyi bununla
/// yazar. Şifre asla bu servisten geçmez.
#[derive(Serialize)]
pub struct PasswordVerifyResponse {
    pub access_token: String,
    pub refresh_token: String,
}

#[derive(Deserialize)]
pub struct SignupRequest {
    pub email: String,
    pub password: String,
}

#[derive(Deserialize)]
pub struct SignupResendRequest {
    pub email: String,
}

#[derive(Deserialize)]
pub struct AdminPushRequest {
    pub title: String,
    pub body: String,
    /// `all` (varsayılan) ya da `user`.
    #[serde(default)]
    pub audience: Option<String>,
    #[serde(default)]
    pub handle: Option<String>,
}

#[derive(Serialize)]
pub struct AdminPushResponse {
    pub ok: bool,
    pub detail: String,
}

#[derive(Serialize)]
pub struct SignupUser {
    pub id: String,
}

/// E-posta doğrulandıktan sonra dönen oturum; istemcinin Supabase oturum
/// yanıtıyla aynı alanlara sahiptir.
#[derive(Serialize)]
pub struct SignupVerifyResponse {
    pub access_token: String,
    pub refresh_token: String,
    pub expires_in: i64,
    pub user: SignupUser,
}
