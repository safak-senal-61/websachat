use axum::{
    Json,
    extract::{Path, Query, State},
    http::HeaderMap,
};
use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use sqlx::Row;
use uuid::Uuid;

use crate::{AppState, error::AppError};

#[derive(Serialize)]
pub struct HealthResponse {
    status: &'static str,
    database: &'static str,
}

pub async fn health(State(state): State<AppState>) -> Result<Json<HealthResponse>, AppError> {
    sqlx::query_scalar::<_, i32>("select 1")
        .fetch_one(&state.db)
        .await
        .map_err(AppError::unavailable)?;

    Ok(Json(HealthResponse {
        status: "ok",
        database: "up",
    }))
}

#[derive(Serialize)]
pub struct ProfileDto {
    id: Uuid,
    handle: String,
    display_name: String,
    bio: Option<String>,
    is_private: bool,
}

#[derive(Serialize)]
pub struct FeedAuthorDto {
    id: Uuid,
    handle: String,
    display_name: String,
}

#[derive(Serialize)]
pub struct FeedPostDto {
    id: Uuid,
    caption: Option<String>,
    visibility: String,
    created_at: DateTime<Utc>,
    author: FeedAuthorDto,
    like_count: i64,
    comment_count: i64,
}

#[derive(Serialize)]
pub struct PostDto {
    id: Uuid,
    caption: String,
    visibility: String,
    created_at: DateTime<Utc>,
}

#[derive(Deserialize)]
pub struct UpsertProfileRequest {
    handle: String,
    display_name: String,
    bio: Option<String>,
}

#[derive(Deserialize)]
pub struct CreatePostRequest {
    caption: String,
    visibility: Option<String>,
}

#[derive(Deserialize)]
pub struct FeedQuery {
    limit: Option<i64>,
}

pub async fn get_feed(
    State(state): State<AppState>,
    Query(query): Query<FeedQuery>,
) -> Result<Json<Vec<FeedPostDto>>, AppError> {
    let limit = query.limit.unwrap_or(20).clamp(1, 50);
    let rows = sqlx::query(
        r#"
        select
            p.id,
            p.caption,
            p.visibility,
            p.created_at,
            pr.id as author_id,
            pr.handle as author_handle,
            pr.display_name as author_display_name,
            (select count(*) from post_likes pl where pl.post_id = p.id)::bigint as like_count,
            (select count(*) from comments c
                where c.post_id = p.id and c.status = 'visible')::bigint as comment_count
        from posts p
        join profiles pr on pr.id = p.author_id
        where p.status = 'published' and p.visibility = 'public'
        order by p.created_at desc, p.id desc
        limit $1
        "#,
    )
    .bind(limit)
    .fetch_all(&state.db)
    .await
    .map_err(AppError::internal)?;

    let posts = rows
        .into_iter()
        .map(|row| FeedPostDto {
            id: row.get("id"),
            caption: row.get("caption"),
            visibility: row.get("visibility"),
            created_at: row.get("created_at"),
            author: FeedAuthorDto {
                id: row.get("author_id"),
                handle: row.get("author_handle"),
                display_name: row.get("author_display_name"),
            },
            like_count: row.get("like_count"),
            comment_count: row.get("comment_count"),
        })
        .collect();

    Ok(Json(posts))
}

pub async fn get_profile(
    State(state): State<AppState>,
    Path(handle): Path<String>,
) -> Result<Json<ProfileDto>, AppError> {
    let handle = handle.trim().to_ascii_lowercase();
    let row = sqlx::query(
        "select id, handle, display_name, bio, is_private from profiles where handle = $1",
    )
    .bind(handle)
    .fetch_optional(&state.db)
    .await
    .map_err(AppError::internal)?
    .ok_or(AppError::NotFound("Profil bulunamadı."))?;

    Ok(Json(profile_from_row(&row)))
}

pub async fn get_me(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<ProfileDto>, AppError> {
    let user_id = state.auth.verify_bearer(&headers).await?;
    let row =
        sqlx::query("select id, handle, display_name, bio, is_private from profiles where id = $1")
            .bind(user_id)
            .fetch_optional(&state.db)
            .await
            .map_err(AppError::internal)?
            .ok_or(AppError::NotFound("Profil henüz oluşturulmadı."))?;

    Ok(Json(profile_from_row(&row)))
}

pub async fn upsert_me(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(payload): Json<UpsertProfileRequest>,
) -> Result<Json<ProfileDto>, AppError> {
    let user_id = state.auth.verify_bearer(&headers).await?;
    let handle = normalize_handle(&payload.handle)?;
    let display_name = payload.display_name.trim();
    if display_name.is_empty() || display_name.chars().count() > 80 {
        return Err(AppError::Validation(
            "Görünen ad 1 ile 80 karakter arasında olmalı.",
        ));
    }
    let bio = payload
        .bio
        .map(|value| value.trim().to_string())
        .filter(|value| !value.is_empty());
    if bio
        .as_ref()
        .is_some_and(|value| value.chars().count() > 300)
    {
        return Err(AppError::Validation(
            "Biyografi en fazla 300 karakter olabilir.",
        ));
    }

    let row = sqlx::query(
        r#"
        insert into profiles (id, handle, display_name, bio)
        values ($1, $2, $3, $4)
        on conflict (id) do update set
            handle = excluded.handle,
            display_name = excluded.display_name,
            bio = excluded.bio,
            updated_at = now()
        returning id, handle, display_name, bio, is_private
        "#,
    )
    .bind(user_id)
    .bind(handle)
    .bind(display_name)
    .bind(bio)
    .fetch_one(&state.db)
    .await
    .map_err(map_unique_violation)?;

    Ok(Json(profile_from_row(&row)))
}

pub async fn create_post(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(payload): Json<CreatePostRequest>,
) -> Result<Json<PostDto>, AppError> {
    let user_id = state.auth.verify_bearer(&headers).await?;
    let caption = payload.caption.trim();
    if caption.is_empty() || caption.chars().count() > 2200 {
        return Err(AppError::Validation(
            "Gönderi metni 1 ile 2200 karakter arasında olmalı.",
        ));
    }
    let visibility = payload.visibility.unwrap_or_else(|| "public".to_string());
    if !matches!(visibility.as_str(), "public" | "followers" | "private") {
        return Err(AppError::Validation("Geçersiz görünürlük değeri."));
    }

    let profile_exists =
        sqlx::query_scalar::<_, bool>("select exists(select 1 from profiles where id = $1)")
            .bind(user_id)
            .fetch_one(&state.db)
            .await
            .map_err(AppError::internal)?;
    if !profile_exists {
        return Err(AppError::Conflict(
            "Gönderi oluşturmadan önce profil oluşturulmalı.",
        ));
    }

    let row = sqlx::query(
        r#"
        insert into posts (author_id, caption, visibility)
        values ($1, $2, $3)
        returning id, caption, visibility, created_at
        "#,
    )
    .bind(user_id)
    .bind(caption)
    .bind(visibility)
    .fetch_one(&state.db)
    .await
    .map_err(AppError::internal)?;

    Ok(Json(PostDto {
        id: row.get("id"),
        caption: row.get("caption"),
        visibility: row.get("visibility"),
        created_at: row.get("created_at"),
    }))
}

fn profile_from_row(row: &sqlx::postgres::PgRow) -> ProfileDto {
    ProfileDto {
        id: row.get("id"),
        handle: row.get("handle"),
        display_name: row.get("display_name"),
        bio: row.get("bio"),
        is_private: row.get("is_private"),
    }
}

fn map_unique_violation(error: sqlx::Error) -> AppError {
    if let sqlx::Error::Database(database_error) = &error
        && database_error.code().as_deref() == Some("23505")
    {
        return AppError::Conflict("Bu kullanıcı adı zaten kullanılıyor.");
    }
    AppError::internal(error)
}

fn normalize_handle(value: &str) -> Result<String, AppError> {
    let handle = value.trim();
    let valid_length = (3..=30).contains(&handle.len());
    let valid_chars = handle
        .bytes()
        .all(|byte| byte.is_ascii_lowercase() || byte.is_ascii_digit() || byte == b'_');
    if !valid_length || !valid_chars {
        return Err(AppError::Validation(
            "Kullanıcı adı 3-30 karakter olmalı; yalnızca küçük harf, rakam ve alt çizgi içermeli.",
        ));
    }
    Ok(handle.to_string())
}

#[cfg(test)]
mod tests {
    use super::normalize_handle;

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
    }
}
