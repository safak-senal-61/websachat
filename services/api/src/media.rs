//! Media API: authorized R2 upload/download tickets backed by `media_assets`.
//!
//! The mobile client never sees R2 credentials. It asks this API for a
//! short-lived presigned URL, uploads directly to R2, then confirms the object.

use std::collections::BTreeMap;
use std::time::Duration;

use axum::{
    Json,
    extract::{Path, State},
    http::{HeaderMap, StatusCode},
};
use sqlx::Row;
use uuid::Uuid;
use websachat_core::{
    dto::{CreateUploadRequest, MediaAssetDto, MediaUrlDto, UploadTicket},
    validation::{normalize_mime, validate_upload},
};

use crate::{AppState, error::AppError, r2::R2Error};

const UPLOAD_URL_TTL_SECONDS: u64 = 600;
const DOWNLOAD_URL_TTL_SECONDS: u64 = 300;

pub async fn create_upload_url(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(payload): Json<CreateUploadRequest>,
) -> Result<(StatusCode, Json<UploadTicket>), AppError> {
    let user_id = state.auth.verify_bearer(&headers).await?;
    let r2 = state.r2.as_ref().ok_or(AppError::Unavailable)?;

    let mime_type = normalize_mime(&payload.mime_type);
    let rule = validate_upload(&mime_type, payload.byte_size)?;

    let profile_exists =
        sqlx::query_scalar::<_, bool>("select exists(select 1 from profiles where id = $1)")
            .bind(user_id)
            .fetch_one(&state.db)
            .await
            .map_err(AppError::internal)?;
    if !profile_exists {
        return Err(AppError::Conflict(
            "Medya yüklemeden önce profil oluşturulmalı.",
        ));
    }

    let object_id = Uuid::new_v4();
    let storage_key = format!("u/{user_id}/{object_id}.{}", rule.extension);

    let row = sqlx::query(
        r#"
        insert into media_assets (owner_id, provider, storage_key, mime_type, byte_size, status)
        values ($1, 'r2', $2, $3, $4, 'pending')
        returning id
        "#,
    )
    .bind(user_id)
    .bind(&storage_key)
    .bind(&mime_type)
    .bind(payload.byte_size)
    .fetch_one(&state.db)
    .await
    .map_err(AppError::internal)?;

    let upload_url = r2.presigned_put(
        &storage_key,
        &mime_type,
        payload.byte_size as u64,
        Duration::from_secs(UPLOAD_URL_TTL_SECONDS),
    );

    let mut required_headers = BTreeMap::new();
    required_headers.insert("content-type".to_string(), mime_type);

    Ok((
        StatusCode::CREATED,
        Json(UploadTicket {
            media_id: row.get("id"),
            upload_url,
            method: "PUT",
            headers: required_headers,
            expires_in: UPLOAD_URL_TTL_SECONDS,
        }),
    ))
}

pub async fn complete_upload(
    State(state): State<AppState>,
    Path(media_id): Path<Uuid>,
    headers: HeaderMap,
) -> Result<Json<MediaAssetDto>, AppError> {
    let user_id = state.auth.verify_bearer(&headers).await?;
    let r2 = state.r2.as_ref().ok_or(AppError::Unavailable)?;

    let row = sqlx::query(
        "select owner_id, storage_key, mime_type, byte_size, status from media_assets where id = $1",
    )
    .bind(media_id)
    .fetch_optional(&state.db)
    .await
    .map_err(AppError::internal)?
    .ok_or(AppError::NotFound("Medya bulunamadı."))?;

    let owner_id: Uuid = row.get("owner_id");
    if owner_id != user_id {
        return Err(AppError::NotFound("Medya bulunamadı."));
    }

    let storage_key: String = row.get("storage_key");
    let mime_type: String = row.get("mime_type");
    let byte_size: i64 = row.get("byte_size");
    let status: String = row.get("status");

    if status == "removed" {
        return Err(AppError::NotFound("Medya bulunamadı."));
    }
    if status == "ready" {
        return Ok(Json(MediaAssetDto {
            id: media_id,
            status,
            mime_type,
            byte_size,
        }));
    }

    let object = r2
        .head_object(&storage_key)
        .await
        .map_err(|error| match error {
            R2Error::NotFound => {
                AppError::Conflict("Dosya R2 üzerinde bulunamadı; yükleme tamamlanmamış.")
            }
            other => AppError::unavailable(other),
        })?;

    if object.content_length != byte_size as u64 {
        mark_failed(&state, media_id).await?;
        return Err(AppError::Validation(
            "Yüklenen dosyanın boyutu beyan edilen boyutla uyuşmuyor.",
        ));
    }

    if let Some(uploaded_type) = object.content_type.as_deref()
        && normalize_mime(uploaded_type) != mime_type
    {
        mark_failed(&state, media_id).await?;
        return Err(AppError::Validation(
            "Yüklenen dosyanın türü beyan edilen türle uyuşmuyor.",
        ));
    }

    sqlx::query("update media_assets set status = 'ready' where id = $1 and owner_id = $2")
        .bind(media_id)
        .bind(user_id)
        .execute(&state.db)
        .await
        .map_err(AppError::internal)?;

    Ok(Json(MediaAssetDto {
        id: media_id,
        status: "ready".to_string(),
        mime_type,
        byte_size,
    }))
}

pub async fn media_url(
    State(state): State<AppState>,
    Path(media_id): Path<Uuid>,
    headers: HeaderMap,
) -> Result<Json<MediaUrlDto>, AppError> {
    let user_id = state.auth.verify_bearer(&headers).await?;
    let r2 = state.r2.as_ref().ok_or(AppError::Unavailable)?;

    let row = sqlx::query(
        r#"
        select
            m.owner_id,
            m.storage_key,
            m.status,
            exists(
                select 1
                from post_media pm
                join posts p on p.id = pm.post_id
                where pm.media_id = m.id
                  and p.status = 'published'
                  and p.visibility = 'public'
            ) as public_attached
        from media_assets m
        where m.id = $1
        "#,
    )
    .bind(media_id)
    .fetch_optional(&state.db)
    .await
    .map_err(AppError::internal)?
    .ok_or(AppError::NotFound("Medya bulunamadı."))?;

    let owner_id: Uuid = row.get("owner_id");
    let public_attached: bool = row.get("public_attached");
    if owner_id != user_id && !public_attached {
        return Err(AppError::NotFound("Medya bulunamadı."));
    }

    let status: String = row.get("status");
    if status != "ready" {
        return Err(AppError::Conflict("Medya henüz hazır değil."));
    }

    let storage_key: String = row.get("storage_key");
    let url = r2.presigned_get(&storage_key, Duration::from_secs(DOWNLOAD_URL_TTL_SECONDS));

    Ok(Json(MediaUrlDto {
        url,
        expires_in: DOWNLOAD_URL_TTL_SECONDS,
    }))
}

pub async fn delete_media(
    State(state): State<AppState>,
    Path(media_id): Path<Uuid>,
    headers: HeaderMap,
) -> Result<Json<MediaAssetDto>, AppError> {
    let user_id = state.auth.verify_bearer(&headers).await?;
    let r2 = state.r2.as_ref().ok_or(AppError::Unavailable)?;

    let row = sqlx::query(
        "select owner_id, storage_key, mime_type, byte_size, status from media_assets where id = $1",
    )
    .bind(media_id)
    .fetch_optional(&state.db)
    .await
    .map_err(AppError::internal)?
    .ok_or(AppError::NotFound("Medya bulunamadı."))?;

    let owner_id: Uuid = row.get("owner_id");
    if owner_id != user_id {
        return Err(AppError::NotFound("Medya bulunamadı."));
    }

    let mime_type: String = row.get("mime_type");
    let byte_size: i64 = row.get("byte_size");
    let status: String = row.get("status");
    if status == "removed" {
        return Ok(Json(MediaAssetDto {
            id: media_id,
            status,
            mime_type,
            byte_size,
        }));
    }

    let attached = sqlx::query_scalar::<_, bool>(
        r#"
        select exists(
            select 1
            from post_media pm
            join posts p on p.id = pm.post_id
            where pm.media_id = $1 and p.status <> 'removed'
        )
        "#,
    )
    .bind(media_id)
    .fetch_one(&state.db)
    .await
    .map_err(AppError::internal)?;
    if attached {
        return Err(AppError::Conflict(
            "Yayındaki bir gönderiye bağlı medya silinemez.",
        ));
    }

    let storage_key: String = row.get("storage_key");
    r2.delete_object(&storage_key)
        .await
        .map_err(AppError::unavailable)?;

    sqlx::query("update media_assets set status = 'removed' where id = $1 and owner_id = $2")
        .bind(media_id)
        .bind(user_id)
        .execute(&state.db)
        .await
        .map_err(AppError::internal)?;

    Ok(Json(MediaAssetDto {
        id: media_id,
        status: "removed".to_string(),
        mime_type,
        byte_size,
    }))
}

async fn mark_failed(state: &AppState, media_id: Uuid) -> Result<(), AppError> {
    sqlx::query("update media_assets set status = 'failed' where id = $1")
        .bind(media_id)
        .execute(&state.db)
        .await
        .map_err(AppError::internal)?;
    Ok(())
}
