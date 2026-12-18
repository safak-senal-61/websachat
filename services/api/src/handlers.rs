use axum::{
    Json,
    extract::{Path, Query, State},
    http::HeaderMap,
};
use serde::Deserialize;
use sqlx::Row;
use websachat_core::{
    dto::{
        ChatMessageDto, ConversationDto, CreatePostRequest, FeedAuthorDto, FeedPostDto,
        HealthResponse, PostDto, ProfileDto, SendMessageRequest, UpsertProfileRequest,
    },
    validation,
};

use crate::{AppState, error::AppError};

fn conversation_from_rows(
    id: uuid::Uuid,
    name: String,
    unread_count: i64,
    rows: Vec<sqlx::postgres::PgRow>,
    user_id: uuid::Uuid,
) -> ConversationDto {
    ConversationDto {
        id,
        name,
        unread_count,
        messages: rows
            .into_iter()
            .map(|row| ChatMessageDto {
                id: row.get("id"),
                text: row.get("body"),
                is_mine: row.get::<uuid::Uuid, _>("sender_id") == user_id,
            })
            .collect(),
    }
}

async fn load_conversation(
    state: &AppState,
    user_id: uuid::Uuid,
    conversation_id: uuid::Uuid,
) -> Result<ConversationDto, AppError> {
    let member = sqlx::query(
        r#"select p.display_name, cm.last_read_at
           from conversation_members cm
           join profiles p on p.id = (
             select user_id from conversation_members
             where conversation_id = cm.conversation_id and user_id <> $1 limit 1
           )
           where cm.conversation_id = $2 and cm.user_id = $1"#,
    )
    .bind(user_id)
    .bind(conversation_id)
    .fetch_optional(&state.db)
    .await
    .map_err(AppError::internal)?
    .ok_or(AppError::NotFound("Sohbet bulunamadı."))?;
    let name: String = member.get("display_name");
    let last_read_at: chrono::DateTime<chrono::Utc> = member.get("last_read_at");
    let rows = sqlx::query(
        "select id, sender_id, body from messages where conversation_id = $1 order by created_at asc limit 200",
    )
    .bind(conversation_id)
    .fetch_all(&state.db)
    .await
    .map_err(AppError::internal)?;
    let unread_count = sqlx::query_scalar::<_, i64>(
        "select count(*) from messages where conversation_id = $1 and sender_id <> $2 and created_at > $3",
    )
    .bind(conversation_id)
    .bind(user_id)
    .bind(last_read_at)
    .fetch_one(&state.db)
    .await
    .map_err(AppError::internal)?;
    Ok(conversation_from_rows(
        conversation_id,
        name,
        unread_count,
        rows,
        user_id,
    ))
}

pub async fn get_conversations(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<Vec<ConversationDto>>, AppError> {
    let user_id = state.auth.verify_bearer(&headers).await?;
    let ids = sqlx::query_scalar::<_, uuid::Uuid>(
        "select conversation_id from conversation_members where user_id = $1 order by joined_at desc",
    )
    .bind(user_id)
    .fetch_all(&state.db)
    .await
    .map_err(AppError::internal)?;
    let mut result = Vec::with_capacity(ids.len());
    for id in ids {
        result.push(load_conversation(&state, user_id, id).await?);
    }
    Ok(Json(result))
}

pub async fn get_conversation(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<uuid::Uuid>,
) -> Result<Json<ConversationDto>, AppError> {
    let user_id = state.auth.verify_bearer(&headers).await?;
    Ok(Json(load_conversation(&state, user_id, id).await?))
}

pub async fn send_message(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<uuid::Uuid>,
    Json(payload): Json<SendMessageRequest>,
) -> Result<Json<ChatMessageDto>, AppError> {
    let user_id = state.auth.verify_bearer(&headers).await?;
    let body = payload.text.trim();
    if body.is_empty() || body.len() > 4000 {
        return Err(AppError::Validation(
            "Mesaj 1 ile 4000 karakter arasında olmalı.",
        ));
    }
    let member = sqlx::query_scalar::<_, bool>(
        "select exists(select 1 from conversation_members where conversation_id = $1 and user_id = $2)",
    )
    .bind(id)
    .bind(user_id)
    .fetch_one(&state.db)
    .await
    .map_err(AppError::internal)?;
    if !member {
        return Err(AppError::NotFound("Sohbet bulunamadı."));
    }
    let row = sqlx::query(
        "insert into messages (conversation_id, sender_id, body) values ($1, $2, $3) returning id, body, sender_id",
    )
    .bind(id).bind(user_id).bind(body)
    .fetch_one(&state.db).await.map_err(AppError::internal)?;
    Ok(Json(ChatMessageDto {
        id: row.get("id"),
        text: row.get("body"),
        is_mine: true,
    }))
}

pub async fn mark_conversation_read(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<uuid::Uuid>,
) -> Result<Json<serde_json::Value>, AppError> {
    let user_id = state.auth.verify_bearer(&headers).await?;
    let result = sqlx::query(
        "update conversation_members set last_read_at = now() where conversation_id = $1 and user_id = $2",
    ).bind(id).bind(user_id).execute(&state.db).await.map_err(AppError::internal)?;
    if result.rows_affected() == 0 {
        return Err(AppError::NotFound("Sohbet bulunamadı."));
    }
    Ok(Json(serde_json::json!({"read": true})))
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

#[derive(Deserialize)]
pub struct FeedQuery {
    limit: Option<i64>,
}

pub async fn get_feed(
    State(state): State<AppState>,
    Query(query): Query<FeedQuery>,
) -> Result<Json<Vec<FeedPostDto>>, AppError> {
    let limit = validation::feed_limit(query.limit);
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
    let handle = validation::normalize_handle(&payload.handle)?;
    let display_name = validation::validate_display_name(&payload.display_name)?;
    let bio = validation::normalize_bio(payload.bio)?;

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
    let caption = validation::validate_caption(&payload.caption)?;
    let visibility = validation::normalize_visibility(payload.visibility)?;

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
