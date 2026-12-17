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
use serde::{Deserialize, Serialize};
use sqlx::Row;
use uuid::Uuid;

use crate::{AppState, error::AppError, r2::R2Error};

const MIB: i64 = 1024 * 1024;
const UPLOAD_URL_TTL_SECONDS: u64 = 600;
const DOWNLOAD_URL_TTL_SECONDS: u64 = 300;

struct MimeRule {
    extension: &'static str,
    max_bytes: i64,
}

fn mime_rule(mime: &str) -> Option<MimeRule> {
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

fn normalize_mime(value: &str) -> String {
    value
        .split(';')
        .next()
        .unwrap_or_default()
        .trim()
        .to_ascii_lowercase()
}

#[derive(Deserialize)]
pub struct CreateUploadRequest {
    mime_type: String,
    byte_size: i64,
}

#[derive(Serialize)]
pub struct UploadTicket {
    media_id: Uuid,
    upload_url: String,
    method: &'static str,
    headers: BTreeMap<String, String>,
    expires_in: u64,
}

#[derive(Serialize)]
pub struct MediaAssetDto {
    id: Uuid,
    status: String,
    mime_type: String,
    byte_size: i64,
}

#[derive(Serialize)]
pub struct MediaUrlDto {
    url: String,
    expires_in: u64,
}

pub async fn create_upload_url(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(payload): Json<CreateUploadRequest>,
) -> Result<(StatusCode, Json<UploadTicket>), AppError> {
    let user_id = state.auth.verify_bearer(&headers).await?;
    let r2 = state.r2.as_ref().ok_or(AppError::Unavailable)?;

    let mime_type = normalize_mime(&payload.mime_type);
    let rule = mime_rule(&mime_type).ok_or(AppError::Validation(
        "Desteklenmeyen dosya türü. Yalnızca görsel, video ve ses dosyaları yüklenebilir.",
    ))?;

    if payload.byte_size <= 0 {
        return Err(AppError::Validation("Dosya boyutu sıfırdan büyük olmalı."));
    }
    if payload.byte_size > rule.max_bytes {
        return Err(AppError::Validation(
            "Dosya boyutu bu tür için izin verilen sınırı aşıyor.",
        ));
    }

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

#[cfg(test)]
mod tests {
    use super::{mime_rule, normalize_mime};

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
        assert_eq!(image.max_bytes, 10 * 1024 * 1024);

        let video = mime_rule("video/mp4").expect("mp4 should be allowed");
        assert_eq!(video.max_bytes, 100 * 1024 * 1024);
    }
}
