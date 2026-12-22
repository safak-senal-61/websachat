//! Endpoint handlers. SQL, validation and status codes mirror `services/api`.

use std::{cell::RefCell, collections::HashMap, time::Duration};

use serde::Serialize;
use uuid::Uuid;
use websachat_core::{
    dto::{
        ChatMessageDto, ConversationDto, CreatePostRequest, CreateUploadRequest, FeedAuthorDto,
        FeedPostDto, HealthResponse, MediaAssetDto, MediaUrlDto, PasswordCodeRequest,
        PasswordCodeResponse, PasswordVerifyRequest, PasswordVerifyResponse, PostDto, ProfileDto,
        SendMessageRequest, SignupRequest, SignupResendRequest, SignupUser, SignupVerifyResponse,
        UploadTicket, UpsertProfileRequest,
    },
    error::ApiError,
    validation::{self, normalize_mime},
};

use crate::email_auth::EmailError;
use crate::{
    auth::SupabaseAuth,
    db::Db,
    moderation,
    neon::{DbError, Param, Row},
    platform::{log_error, log_warn, now_ms, random_uuid},
    push::PushConfig,
    r2::Media,
};

const UPLOAD_URL_TTL_SECONDS: u64 = 600;
const DOWNLOAD_URL_TTL_SECONDS: u64 = 300;
/// Public feed responses are reused for a few seconds inside one isolate to
/// spare Neon compute and the free plan's request budget.
const FEED_CACHE_TTL_MS: i64 = 10_000;

pub struct Ctx<'a> {
    pub calls: &'a crate::calls::CallsConfig,
    pub db: &'a Db,
    pub auth: &'a SupabaseAuth,
    pub media: Option<&'a Media>,
    pub authorization: Option<String>,
    /// Sunucu tarafı mesaj şifreleme anahtarı; boşsa şifreleme devre dışı.
    pub message_key: &'a str,
    /// OneSignal push ayarları; tanımlı değilse bildirim gönderilmez.
    pub push: Option<&'a PushConfig>,
    /// Şifre sıfırlama e-postası ayarları; tanımlı değilse özellik kapalıdır.
    pub email: Option<&'a crate::email_auth::EmailAuth>,
    /// Yönetim panelinden gelen isteklerin ortak gizli anahtarı.
    pub admin_secret: Option<String>,
}

pub struct Reply {
    pub status: u16,
    pub body: String,
    /// Extra `Cache-Control` for public, cacheable replies.
    pub cache_control: Option<&'static str>,
}

impl Reply {
    pub fn json_pub<T: Serialize>(status: u16, value: &T) -> Result<Self, ApiError> {
        Self::json(status, value)
    }

    fn json<T: Serialize>(status: u16, value: &T) -> Result<Self, ApiError> {
        serde_json::to_string(value)
            .map(|body| Self {
                status,
                body,
                cache_control: None,
            })
            .map_err(internal)
    }
}

pub fn internal(error: impl std::fmt::Display) -> ApiError {
    log_error(&format!("internal server error: {error}"));
    ApiError::Internal
}

pub fn unavailable(error: impl std::fmt::Display) -> ApiError {
    log_error(&format!("upstream service unavailable: {error}"));
    ApiError::Unavailable
}

pub fn db_internal(error: DbError) -> ApiError {
    internal(error)
}

impl Ctx<'_> {
    pub async fn user(&self) -> Result<Uuid, ApiError> {
        self.auth.verify_bearer(self.authorization.as_deref()).await
    }

    fn media(&self) -> Result<&Media, ApiError> {
        self.media.ok_or(ApiError::Unavailable)
    }
}

pub async fn health(ctx: &Ctx<'_>) -> Result<Reply, ApiError> {
    ctx.db
        .query_one("select 1 as ok", &[])
        .await
        .map_err(unavailable)?;
    crate::app_rpc::ensure_schema(ctx).await?;
    Reply::json(
        200,
        &HealthResponse {
            status: "ok",
            database: "up",
        },
    )
}

thread_local! {
    static FEED_CACHE: RefCell<HashMap<i64, (i64, String)>> = RefCell::new(HashMap::new());
}

pub async fn get_feed(ctx: &Ctx<'_>, limit: Option<i64>) -> Result<Reply, ApiError> {
    let limit = validation::feed_limit(limit);
    let now = now_ms();

    if let Some(body) = FEED_CACHE.with(|cache| {
        cache
            .borrow()
            .get(&limit)
            .filter(|(expires, _)| *expires > now)
            .map(|(_, body)| body.clone())
    }) {
        return Ok(Reply {
            status: 200,
            body,
            cache_control: Some("public, max-age=10"),
        });
    }

    let rows = ctx
        .db
        .query(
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
        limit $1::bigint
        "#,
            &[Param::from(limit)],
        )
        .await
        .map_err(db_internal)?;

    let posts = rows
        .iter()
        .map(feed_post_from_row)
        .collect::<Result<Vec<_>, DbError>>()
        .map_err(db_internal)?;
    let reply = Reply::json(200, &posts)?;

    FEED_CACHE.with(|cache| {
        cache
            .borrow_mut()
            .insert(limit, (now + FEED_CACHE_TTL_MS, reply.body.clone()));
    });
    Ok(Reply {
        cache_control: Some("public, max-age=10"),
        ..reply
    })
}

fn feed_post_from_row(row: &Row) -> Result<FeedPostDto, DbError> {
    Ok(FeedPostDto {
        id: row.uuid("id")?,
        caption: row.opt_text("caption")?,
        visibility: row.text("visibility")?,
        created_at: row.timestamp("created_at")?,
        author: FeedAuthorDto {
            id: row.uuid("author_id")?,
            handle: row.text("author_handle")?,
            display_name: row.text("author_display_name")?,
        },
        like_count: row.i64("like_count")?,
        comment_count: row.i64("comment_count")?,
    })
}

fn profile_from_row(row: &Row) -> Result<ProfileDto, DbError> {
    Ok(ProfileDto {
        id: row.uuid("id")?,
        handle: row.text("handle")?,
        display_name: row.text("display_name")?,
        bio: row.opt_text("bio")?,
        is_private: row.bool("is_private")?,
    })
}

pub async fn get_profile(ctx: &Ctx<'_>, handle: &str) -> Result<Reply, ApiError> {
    let handle = handle.trim().to_ascii_lowercase();
    let row = ctx
        .db
        .query_opt(
            "select id, handle, display_name, bio, is_private from profiles where handle = $1::text",
            &[Param::from(handle)],
        )
        .await
        .map_err(db_internal)?
        .ok_or(ApiError::NotFound("Profil bulunamadı."))?;
    Reply::json(200, &profile_from_row(&row).map_err(db_internal)?)
}

pub async fn get_me(ctx: &Ctx<'_>) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    let row = ctx
        .db
        .query_opt(
            "select id, handle, display_name, bio, is_private from profiles where id = $1::uuid",
            &[Param::from(user_id)],
        )
        .await
        .map_err(db_internal)?
        .ok_or(ApiError::NotFound("Profil henüz oluşturulmadı."))?;
    Reply::json(200, &profile_from_row(&row).map_err(db_internal)?)
}

pub async fn upsert_me(ctx: &Ctx<'_>, payload: UpsertProfileRequest) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    let handle = validation::normalize_handle(&payload.handle)?;
    let display_name = validation::validate_display_name(&payload.display_name)?.to_string();
    let bio = validation::normalize_bio(payload.bio)?;

    let row = ctx
        .db
        .query_one(
            r#"
        insert into profiles (id, handle, display_name, bio)
        values ($1::uuid, $2::text, $3::text, $4::text)
        on conflict (id) do update set
            handle = excluded.handle,
            display_name = excluded.display_name,
            bio = excluded.bio,
            updated_at = now()
        returning id, handle, display_name, bio, is_private
        "#,
            &[
                Param::from(user_id),
                Param::from(handle),
                Param::from(display_name),
                Param::from(bio),
            ],
        )
        .await
        .map_err(|error| {
            if error.is_unique_violation() {
                ApiError::Conflict("Bu kullanıcı adı zaten kullanılıyor.")
            } else {
                internal(error)
            }
        })?;
    Reply::json(200, &profile_from_row(&row).map_err(db_internal)?)
}

pub async fn create_post(ctx: &Ctx<'_>, payload: CreatePostRequest) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    let caption = validation::validate_caption(&payload.caption)?.to_string();
    let visibility = validation::normalize_visibility(payload.visibility)?;

    let profile_exists = ctx
        .db
        .exists(
            "select exists(select 1 from profiles where id = $1::uuid) as exists",
            &[Param::from(user_id)],
        )
        .await
        .map_err(db_internal)?;
    if !profile_exists {
        return Err(ApiError::Conflict(
            "Gönderi oluşturmadan önce profil oluşturulmalı.",
        ));
    }

    let row = ctx
        .db
        .query_one(
            r#"
        insert into posts (author_id, caption, visibility)
        values ($1::uuid, $2::text, $3::text)
        returning id, caption, visibility, created_at
        "#,
            &[
                Param::from(user_id),
                Param::from(caption),
                Param::from(visibility),
            ],
        )
        .await
        .map_err(db_internal)?;

    // A new post must show up in this isolate's next feed read.
    FEED_CACHE.with(|cache| cache.borrow_mut().clear());

    Reply::json(
        200,
        &PostDto {
            id: row.uuid("id").map_err(db_internal)?,
            caption: row.text("caption").map_err(db_internal)?,
            visibility: row.text("visibility").map_err(db_internal)?,
            created_at: row.timestamp("created_at").map_err(db_internal)?,
        },
    )
}

fn parse_messages(row: &Row, user_id: Uuid) -> Result<Vec<ChatMessageDto>, ApiError> {
    let raw = row
        .opt_text("messages_json")
        .map_err(db_internal)?
        .unwrap_or_else(|| "[]".into());
    let values: Vec<serde_json::Value> = serde_json::from_str(&raw).map_err(internal)?;
    values
        .into_iter()
        .map(|value| {
            let id = value
                .get("id")
                .and_then(|v| v.as_str())
                .and_then(|v| Uuid::parse_str(v).ok())
                .ok_or_else(|| internal("invalid message id"))?;
            let sender_id = value
                .get("sender_id")
                .and_then(|v| v.as_str())
                .and_then(|v| Uuid::parse_str(v).ok())
                .ok_or_else(|| internal("invalid message sender"))?;
            Ok(ChatMessageDto {
                id,
                text: value
                    .get("text")
                    .and_then(|v| v.as_str())
                    .unwrap_or_default()
                    .to_string(),
                is_mine: sender_id == user_id,
            })
        })
        .collect()
}

async fn load_conversation(
    ctx: &Ctx<'_>,
    user_id: Uuid,
    conversation_id: Uuid,
) -> Result<ConversationDto, ApiError> {
    let row = ctx.db.query_opt(
        r#"select
             (select p.display_name from conversation_members cm2 join profiles p on p.id = cm2.user_id
               where cm2.conversation_id = cm.conversation_id and cm2.user_id <> $1::uuid limit 1) as name,
             cm.last_read_at,
             (select count(*) from messages m2 where m2.conversation_id = cm.conversation_id and m2.sender_id <> $1::uuid and m2.created_at > cm.last_read_at)::bigint as unread_count,
             coalesce((select json_agg(json_build_object('id', m.id, 'sender_id', m.sender_id, 'text', chat_decrypt(m.body, $3::text)) order by m.created_at asc)
               from messages m where m.conversation_id = cm.conversation_id), '[]'::json)::text as messages_json
           from conversation_members cm
           where cm.conversation_id = $2::uuid and cm.user_id = $1::uuid"#,
        &[
            Param::from(user_id),
            Param::from(conversation_id),
            Param::from(ctx.message_key),
        ],
    ).await.map_err(db_internal)?.ok_or(ApiError::NotFound("Sohbet bulunamadı."))?;
    Ok(ConversationDto {
        id: conversation_id,
        name: row
            .opt_text("name")
            .map_err(db_internal)?
            .unwrap_or_else(|| "Sohbet".into()),
        unread_count: row.i64("unread_count").map_err(db_internal)?,
        messages: parse_messages(&row, user_id)?,
    })
}

pub async fn get_conversations(ctx: &Ctx<'_>) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    let rows = ctx.db.query(
        "select conversation_id from conversation_members where user_id = $1::uuid order by joined_at desc",
        &[Param::from(user_id)],
    ).await.map_err(db_internal)?;
    let mut conversations = Vec::with_capacity(rows.len());
    for row in rows {
        conversations.push(
            load_conversation(
                ctx,
                user_id,
                row.uuid("conversation_id").map_err(db_internal)?,
            )
            .await?,
        );
    }
    Reply::json(200, &conversations)
}

pub async fn get_conversation(ctx: &Ctx<'_>, conversation_id: Uuid) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    Reply::json(
        200,
        &load_conversation(ctx, user_id, conversation_id).await?,
    )
}

pub async fn send_message(
    ctx: &Ctx<'_>,
    conversation_id: Uuid,
    payload: SendMessageRequest,
) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    let text = payload.text.trim();
    if text.is_empty() || text.len() > 4000 {
        return Err(ApiError::Validation(
            "Mesaj 1 ile 4000 karakter arasında olmalı.",
        ));
    }
    let member = ctx.db.exists(
        "select exists(select 1 from conversation_members where conversation_id = $1::uuid and user_id = $2::uuid) as exists",
        &[Param::from(conversation_id), Param::from(user_id)],
    ).await.map_err(db_internal)?;
    if !member {
        return Err(ApiError::NotFound("Sohbet bulunamadı."));
    }
    // Moderasyon düz metin üzerinde çalışır; gövde veritabanı fonksiyonunda
    // şifrelenir ve yalnızca çözülebilir hali istemciye döner.
    moderation::gate(ctx, user_id, "messages", text).await?;
    let row = ctx
        .db
        .query_one(
            "select id, body from chat_send_message($1::uuid, $2::uuid, $3::text, $4::text)",
            &[
                Param::from(conversation_id),
                Param::from(user_id),
                Param::from(text),
                Param::from(ctx.message_key),
            ],
        )
        .await
        .map_err(db_internal)?;
    if let Some(push) = ctx.push {
        push.drain(ctx.db).await;
    }
    Reply::json(
        201,
        &ChatMessageDto {
            id: row.uuid("id").map_err(db_internal)?,
            text: row.text("body").map_err(db_internal)?,
            is_mine: true,
        },
    )
}

pub async fn mark_conversation_read(
    ctx: &Ctx<'_>,
    conversation_id: Uuid,
) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    let rows = ctx.db.query(
        "update conversation_members set last_read_at = now() where conversation_id = $1::uuid and user_id = $2::uuid returning conversation_id",
        &[Param::from(conversation_id), Param::from(user_id)],
    ).await.map_err(db_internal)?;
    if rows.is_empty() {
        return Err(ApiError::NotFound("Sohbet bulunamadı."));
    }
    Reply::json(200, &serde_json::json!({"read": true}))
}

// ---- media ----------------------------------------------------------------

pub async fn create_upload_url(
    ctx: &Ctx<'_>,
    payload: CreateUploadRequest,
) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    let media = ctx.media()?;

    let mime_type = normalize_mime(&payload.mime_type);
    let rule = validation::validate_upload(&mime_type, payload.byte_size)?;

    let profile_exists = ctx
        .db
        .exists(
            "select exists(select 1 from profiles where id = $1::uuid) as exists",
            &[Param::from(user_id)],
        )
        .await
        .map_err(db_internal)?;
    if !profile_exists {
        return Err(ApiError::Conflict(
            "Medya yüklemeden önce profil oluşturulmalı.",
        ));
    }

    let object_id = random_uuid();
    let storage_key = format!("u/{user_id}/{object_id}.{}", rule.extension);

    let row = ctx
        .db
        .query_one(
            r#"
        insert into media_assets (owner_id, provider, storage_key, mime_type, byte_size, status)
        values ($1::uuid, 'r2', $2::text, $3::text, $4::bigint, 'pending')
        returning id
        "#,
            &[
                Param::from(user_id),
                Param::from(storage_key.as_str()),
                Param::from(mime_type.as_str()),
                Param::from(payload.byte_size),
            ],
        )
        .await
        .map_err(db_internal)?;

    let upload_url = media.presigned_put(
        &storage_key,
        &mime_type,
        payload.byte_size as u64,
        Duration::from_secs(UPLOAD_URL_TTL_SECONDS),
    );
    let mut headers = std::collections::BTreeMap::new();
    headers.insert("content-type".to_string(), mime_type);

    Reply::json(
        201,
        &UploadTicket {
            media_id: row.uuid("id").map_err(db_internal)?,
            upload_url,
            method: "PUT",
            headers,
            expires_in: UPLOAD_URL_TTL_SECONDS,
        },
    )
}

struct MediaRow {
    owner_id: Uuid,
    storage_key: String,
    mime_type: String,
    byte_size: i64,
    status: String,
}

async fn load_media(ctx: &Ctx<'_>, media_id: Uuid) -> Result<MediaRow, ApiError> {
    let row = ctx
        .db
        .query_opt(
            "select owner_id, storage_key, mime_type, byte_size, status from media_assets where id = $1::uuid",
            &[Param::from(media_id)],
        )
        .await
        .map_err(db_internal)?
        .ok_or(ApiError::NotFound("Medya bulunamadı."))?;
    let parse = || -> Result<MediaRow, DbError> {
        Ok(MediaRow {
            owner_id: row.uuid("owner_id")?,
            storage_key: row.text("storage_key")?,
            mime_type: row.text("mime_type")?,
            byte_size: row.i64("byte_size")?,
            status: row.text("status")?,
        })
    };
    parse().map_err(db_internal)
}

fn asset_dto(media_id: Uuid, status: String, mime_type: String, byte_size: i64) -> MediaAssetDto {
    MediaAssetDto {
        id: media_id,
        status,
        mime_type,
        byte_size,
    }
}

async fn mark_failed(ctx: &Ctx<'_>, media_id: Uuid) -> Result<(), ApiError> {
    ctx.db
        .query(
            "update media_assets set status = 'failed' where id = $1::uuid",
            &[Param::from(media_id)],
        )
        .await
        .map_err(db_internal)?;
    Ok(())
}

pub async fn complete_upload(ctx: &Ctx<'_>, media_id: Uuid) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    let media = ctx.media()?;
    let row = load_media(ctx, media_id).await?;

    if row.owner_id != user_id || row.status == "removed" {
        return Err(ApiError::NotFound("Medya bulunamadı."));
    }
    if row.status == "ready" {
        return Reply::json(
            200,
            &asset_dto(media_id, row.status, row.mime_type, row.byte_size),
        );
    }

    let object = media
        .head(&row.storage_key)
        .await
        .map_err(unavailable)?
        .ok_or(ApiError::Conflict(
            "Dosya R2 üzerinde bulunamadı; yükleme tamamlanmamış.",
        ))?;

    if object.size != row.byte_size as u64 {
        mark_failed(ctx, media_id).await?;
        return Err(ApiError::Validation(
            "Yüklenen dosyanın boyutu beyan edilen boyutla uyuşmuyor.",
        ));
    }
    if let Some(uploaded_type) = object.content_type.as_deref()
        && normalize_mime(uploaded_type) != row.mime_type
    {
        mark_failed(ctx, media_id).await?;
        return Err(ApiError::Validation(
            "Yüklenen dosyanın türü beyan edilen türle uyuşmuyor.",
        ));
    }

    ctx.db
        .query(
            "update media_assets set status = 'ready' where id = $1::uuid and owner_id = $2::uuid",
            &[Param::from(media_id), Param::from(user_id)],
        )
        .await
        .map_err(db_internal)?;

    Reply::json(
        200,
        &asset_dto(media_id, "ready".to_string(), row.mime_type, row.byte_size),
    )
}

pub async fn media_url(ctx: &Ctx<'_>, media_id: Uuid) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    let media = ctx.media()?;

    let row = ctx
        .db
        .query_opt(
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
            ) as public_attached,
            exists(
                select 1
                from profiles p
                where p.avatar_media_id = m.id
                  and not p.is_private
            ) as avatar_public
        from media_assets m
        where m.id = $1::uuid
        "#,
            &[Param::from(media_id)],
        )
        .await
        .map_err(db_internal)?
        .ok_or(ApiError::NotFound("Medya bulunamadı."))?;

    let owner_id = row.uuid("owner_id").map_err(db_internal)?;
    let public_attached = row.bool("public_attached").map_err(db_internal)?;
    let avatar_public = row.bool("avatar_public").map_err(db_internal)?;
    if owner_id != user_id && !public_attached && !avatar_public {
        return Err(ApiError::NotFound("Medya bulunamadı."));
    }
    if row.text("status").map_err(db_internal)? != "ready" {
        return Err(ApiError::Conflict("Medya henüz hazır değil."));
    }

    let storage_key = row.text("storage_key").map_err(db_internal)?;
    Reply::json(
        200,
        &MediaUrlDto {
            url: media.presigned_get(&storage_key, Duration::from_secs(DOWNLOAD_URL_TTL_SECONDS)),
            expires_in: DOWNLOAD_URL_TTL_SECONDS,
        },
    )
}

pub async fn delete_media(ctx: &Ctx<'_>, media_id: Uuid) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    let media = ctx.media()?;
    let row = load_media(ctx, media_id).await?;

    if row.owner_id != user_id {
        return Err(ApiError::NotFound("Medya bulunamadı."));
    }
    if row.status == "removed" {
        return Reply::json(
            200,
            &asset_dto(media_id, row.status, row.mime_type, row.byte_size),
        );
    }

    let attached = ctx
        .db
        .exists(
            r#"
        select exists(
            select 1
            from post_media pm
            join posts p on p.id = pm.post_id
            where pm.media_id = $1::uuid and p.status <> 'removed'
        ) as exists
        "#,
            &[Param::from(media_id)],
        )
        .await
        .map_err(db_internal)?;
    if attached {
        return Err(ApiError::Conflict(
            "Yayındaki bir gönderiye bağlı medya silinemez.",
        ));
    }

    media.delete(&row.storage_key).await.map_err(unavailable)?;

    ctx.db
        .query(
            "update media_assets set status = 'removed' where id = $1::uuid and owner_id = $2::uuid",
            &[Param::from(media_id), Param::from(user_id)],
        )
        .await
        .map_err(db_internal)?;

    Reply::json(
        200,
        &asset_dto(
            media_id,
            "removed".to_string(),
            row.mime_type,
            row.byte_size,
        ),
    )
}

/// Şifre sıfırlama kodu ister. Adres kayıtlı değilse de aynı yanıt döner:
/// yanıt farkı, hangi adreslerin kayıtlı olduğunu sızdırırdı.
pub async fn request_password_code(
    ctx: &Ctx<'_>,
    payload: PasswordCodeRequest,
) -> Result<Reply, ApiError> {
    let email = validation::normalize_email(&payload.email)?;
    let config = ctx.email.ok_or(ApiError::Unavailable)?;
    match config.send_reset_code(&email).await {
        Ok(()) => {}
        // Kayıtsız adres: yanıt değişmez, böylece hesap varlığı sızmaz.
        Err(EmailError::UnknownUser) => {}
        Err(EmailError::Failed(error)) => {
            log_error(&format!("password reset email failed: {error}"));
            return Err(ApiError::Internal);
        }
    }
    Reply::json(202, &PasswordCodeResponse { status: "sent" })
}

/// Kodu doğrular ve kısa ömürlü oturumu döner. Oturum yalnızca geçerli bir
/// kodla alınır; şifre yazma yetkisi bu yanıtla istemciye geçer.
pub async fn verify_password_code(
    ctx: &Ctx<'_>,
    payload: PasswordVerifyRequest,
) -> Result<Reply, ApiError> {
    let email = validation::normalize_email(&payload.email)?;
    let code = payload.code.trim();
    let valid_code =
        (4..=12).contains(&code.len()) && code.bytes().all(|byte| byte.is_ascii_digit());
    if !valid_code {
        return Err(ApiError::Validation("Doğrulama kodu geçersiz."));
    }
    let config = ctx.email.ok_or(ApiError::Unavailable)?;
    let (access_token, refresh_token) =
        config.verify_code(&email, code).await.map_err(|error| {
            log_warn(&format!("password reset verification failed: {error}"));
            ApiError::Validation("Kod geçersiz veya süresi dolmuş.")
        })?;
    Reply::json(
        200,
        &PasswordVerifyResponse {
            access_token,
            refresh_token,
        },
    )
}

/// Kayıt: hesabı doğrulanmamış olarak oluşturur ve doğrulama kodunu kendi
/// e-posta kanalımızdan (`support@websachat.com`) gönderir.
pub async fn request_signup_code(ctx: &Ctx<'_>, payload: SignupRequest) -> Result<Reply, ApiError> {
    let email = validation::normalize_email(&payload.email)?;
    if !(8..=72).contains(&payload.password.chars().count()) {
        return Err(ApiError::Validation("Parola 8-72 karakter olmalı."));
    }
    let config = ctx.email.ok_or(ApiError::Unavailable)?;
    match config.send_signup_code(&email, &payload.password).await {
        Ok(()) => Reply::json(202, &PasswordCodeResponse { status: "sent" }),
        Err(EmailError::UnknownUser) => Err(ApiError::Validation(
            "Bu e-posta ile bir hesap zaten var. Giriş yapmayı dene.",
        )),
        Err(EmailError::Failed(error)) => {
            log_error(&format!("signup email failed: {error}"));
            Err(ApiError::Internal)
        }
    }
}

/// Doğrulanmamış hesap için yeni kod gönderir. Adres kayıtlı değilse de
/// aynı yanıt döner.
pub async fn resend_signup_code(
    ctx: &Ctx<'_>,
    payload: SignupResendRequest,
) -> Result<Reply, ApiError> {
    let email = validation::normalize_email(&payload.email)?;
    let config = ctx.email.ok_or(ApiError::Unavailable)?;
    match config.resend_signup_code(&email).await {
        Ok(()) | Err(EmailError::UnknownUser) => {}
        Err(EmailError::Failed(error)) => {
            log_error(&format!("signup resend failed: {error}"));
            return Err(ApiError::Internal);
        }
    }
    Reply::json(202, &PasswordCodeResponse { status: "sent" })
}

/// Kayıt kodunu doğrular, e-postayı onaylar ve oturumu döner.
pub async fn verify_signup_code(
    ctx: &Ctx<'_>,
    payload: PasswordVerifyRequest,
) -> Result<Reply, ApiError> {
    let email = validation::normalize_email(&payload.email)?;
    let code = payload.code.trim();
    let valid_code =
        (4..=12).contains(&code.len()) && code.bytes().all(|byte| byte.is_ascii_digit());
    if !valid_code {
        return Err(ApiError::Validation("Doğrulama kodu geçersiz."));
    }
    let config = ctx.email.ok_or(ApiError::Unavailable)?;
    let session = config.verify_signup(&email, code).await.map_err(|error| {
        log_warn(&format!("signup verification failed: {error}"));
        ApiError::Validation("Kod geçersiz veya süresi dolmuş.")
    })?;
    Reply::json(
        200,
        &SignupVerifyResponse {
            access_token: session.access_token,
            refresh_token: session.refresh_token,
            expires_in: session.expires_in,
            user: SignupUser {
                id: session.user_id,
            },
        },
    )
}

/// Yönetim panelinden gelen push isteği. `Authorization: Bearer <ADMIN_INGEST_SECRET>`.
pub async fn admin_push(
    ctx: &Ctx<'_>,
    payload: websachat_core::dto::AdminPushRequest,
) -> Result<Reply, ApiError> {
    let expected = ctx.admin_secret.as_deref().ok_or(ApiError::Unavailable)?;
    let given = ctx
        .authorization
        .as_deref()
        .and_then(|value| value.strip_prefix("Bearer "))
        .unwrap_or("");
    let same = given.len() == expected.len()
        && given
            .bytes()
            .zip(expected.bytes())
            .fold(0u8, |acc, (a, b)| acc | (a ^ b))
            == 0;
    if !same {
        return Err(ApiError::Unauthorized);
    }
    let title = payload.title.trim();
    let body = payload.body.trim();
    if title.is_empty()
        || body.is_empty()
        || title.chars().count() > 65
        || body.chars().count() > 180
    {
        return Err(ApiError::Validation(
            "Başlık ve mesaj zorunlu, kısa olmalı.",
        ));
    }
    let push = ctx.push.ok_or(ApiError::Unavailable)?;
    let result = if payload.audience.as_deref() == Some("user") {
        let handle = payload
            .handle
            .as_deref()
            .unwrap_or("")
            .trim()
            .trim_start_matches('@')
            .to_ascii_lowercase();
        let row = ctx
            .db
            .query_opt(
                "select id::text as id from profiles where handle = $1::text",
                &[Param::from(handle)],
            )
            .await
            .map_err(db_internal)?
            .ok_or(ApiError::NotFound("Kullanıcı bulunamadı."))?;
        let id = row.text("id").map_err(db_internal)?;
        push.send_push(&[id], title, body).await
    } else {
        push.send_to_all(title, body).await
    };
    match result {
        Ok(detail) => Reply::json(
            200,
            &websachat_core::dto::AdminPushResponse { ok: true, detail },
        ),
        Err(detail) => {
            log_warn(&format!("admin push failed: {detail}"));
            Reply::json(
                502,
                &websachat_core::dto::AdminPushResponse { ok: false, detail },
            )
        }
    }
}
