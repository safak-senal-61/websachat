//! Call signalling credentials. Audio and video never pass through this API:
//! clients connect straight to Agora or Cloudflare RealtimeKit with the
//! short-lived credentials issued here.
//!
//! Each channel is bound to one provider when it is created, so every
//! participant of a call uses the same service. New channels go to the primary
//! provider until its monthly free-minute limit, then to the other one. When
//! both are used up, no new credentials are issued (no surprise charges).

use chrono::Duration;
use serde::Serialize;
use uuid::Uuid;
use websachat_core::{
    agora,
    calls::{
        self, DEFAULT_MONTHLY_LIMIT_MINUTES, MAX_SESSION_MINUTES, Provider, TOKEN_TTL_SECONDS,
        Usage,
    },
    error::ApiError,
};
use worker::{Env, Fetch, Headers, Method, Request, RequestInit};

use crate::{
    config::read,
    handlers::{Ctx, Reply, db_internal, internal, unavailable},
    neon::Param,
    platform::{log_warn, now_ms, now_utc, random_uuid},
};

#[derive(Clone)]
pub struct RealtimeKitConfig {
    account_id: String,
    app_id: String,
    api_token: String,
    preset: String,
}

#[derive(Clone)]
pub struct CallsConfig {
    agora: Option<(String, String)>,
    realtimekit: Option<RealtimeKitConfig>,
    primary: Provider,
    monthly_limit: i64,
}

impl CallsConfig {
    pub fn from_env(env: &Env) -> Self {
        let agora = read(env, "AGORA_APP_ID")
            .zip(read(env, "AGORA_APP_CERTIFICATE"))
            .filter(|(id, cert)| !id.is_empty() && !cert.is_empty());
        let realtimekit = match (
            read(env, "R2_ACCOUNT_ID").or_else(|| read(env, "CLOUDFLARE_ACCOUNT_ID")),
            read(env, "RTK_APP_ID"),
            read(env, "RTK_API_TOKEN"),
        ) {
            (Some(account_id), Some(app_id), Some(api_token)) => Some(RealtimeKitConfig {
                account_id,
                app_id,
                api_token,
                preset: read(env, "RTK_PRESET").unwrap_or_else(|| "group_call_participant".into()),
            }),
            _ => None,
        };
        let primary = read(env, "CALL_PRIMARY_PROVIDER")
            .and_then(|value| Provider::parse(&value))
            .unwrap_or_else(|| {
                if agora.is_some() {
                    Provider::Agora
                } else {
                    Provider::RealtimeKit
                }
            });
        let monthly_limit = read(env, "CALL_MONTHLY_LIMIT_MINUTES")
            .and_then(|value| value.parse::<i64>().ok())
            .filter(|value| *value > 0)
            .unwrap_or(DEFAULT_MONTHLY_LIMIT_MINUTES);
        Self {
            agora,
            realtimekit,
            primary,
            monthly_limit,
        }
    }

    fn configured(&self, provider: Provider) -> bool {
        match provider {
            Provider::Agora => self.agora.is_some(),
            Provider::RealtimeKit => self.realtimekit.is_some(),
        }
    }
}

#[derive(Serialize)]
struct AgoraCredentials {
    app_id: String,
    uid: u32,
    token: String,
}

#[derive(Serialize)]
struct RealtimeKitCredentials {
    meeting_id: String,
    auth_token: String,
}

#[derive(Serialize)]
struct CallCredentials {
    channel: String,
    provider: Provider,
    expires_in: u32,
    #[serde(skip_serializing_if = "Option::is_none")]
    agora: Option<AgoraCredentials>,
    #[serde(skip_serializing_if = "Option::is_none")]
    realtimekit: Option<RealtimeKitCredentials>,
}

#[derive(Serialize)]
struct EndedCall {
    ended: bool,
    minutes: i64,
}

async fn usage(ctx: &Ctx<'_>, config: &CallsConfig) -> Result<(Usage, Usage), ApiError> {
    let rows = ctx
        .db
        .query(
            r#"
        select provider,
               coalesce(sum(coalesce(
                   minutes,
                   least(ceil(extract(epoch from (now() - started_at)) / 60.0), $1::int)
               )), 0)::bigint as used
        from call_sessions
        where started_at >= date_trunc('month', now())
        group by provider
        "#,
            &[Param::from(MAX_SESSION_MINUTES)],
        )
        .await
        .map_err(db_internal)?;
    let (mut agora_used, mut rtk_used) = (0, 0);
    for row in rows {
        match Provider::parse(&row.text("provider").map_err(db_internal)?) {
            Some(Provider::Agora) => agora_used = row.i64("used").map_err(db_internal)?,
            Some(Provider::RealtimeKit) => rtk_used = row.i64("used").map_err(db_internal)?,
            None => {}
        }
    }
    Ok((
        Usage {
            used_minutes: agora_used,
            configured: config.configured(Provider::Agora),
        },
        Usage {
            used_minutes: rtk_used,
            configured: config.configured(Provider::RealtimeKit),
        },
    ))
}

#[derive(Serialize)]
struct ProviderStatus {
    configured: bool,
    used_minutes: i64,
}

#[derive(Serialize)]
struct CallStatus {
    primary: Provider,
    monthly_limit_minutes: i64,
    agora: ProviderStatus,
    realtimekit: ProviderStatus,
}

/// `GET /v1/calls/status`: which providers are configured and their usage.
pub async fn call_status(ctx: &Ctx<'_>) -> Result<Reply, ApiError> {
    ctx.user().await?;
    let (agora, rtk) = usage(ctx, ctx.calls).await?;
    Reply::json_pub(
        200,
        &CallStatus {
            primary: ctx.calls.primary,
            monthly_limit_minutes: ctx.calls.monthly_limit,
            agora: ProviderStatus {
                configured: agora.configured,
                used_minutes: agora.used_minutes,
            },
            realtimekit: ProviderStatus {
                configured: rtk.configured,
                used_minutes: rtk.used_minutes,
            },
        },
    )
}

/// `POST /v1/calls`: opens a new channel and returns the caller's credentials.
pub async fn create_call(ctx: &Ctx<'_>) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    let (agora_usage, rtk_usage) = usage(ctx, ctx.calls).await?;
    let provider = calls::choose_provider(
        ctx.calls.primary,
        agora_usage,
        rtk_usage,
        ctx.calls.monthly_limit,
    )
    .ok_or(ApiError::CallQuotaExhausted)?;

    let channel = random_uuid().to_string();
    let meeting_id = match provider {
        Provider::RealtimeKit => Some(rtk_create_meeting(ctx.calls, &channel).await?),
        Provider::Agora => None,
    };
    ctx.db
        .query(
            "insert into call_channels (channel, provider, rtk_meeting_id, created_by) \
             values ($1::text, $2::text, $3::text, $4::uuid)",
            &[
                Param::from(channel.as_str()),
                Param::from(provider.as_str()),
                Param::from(meeting_id.clone()),
                Param::from(user_id),
            ],
        )
        .await
        .map_err(db_internal)?;
    issue(ctx, user_id, &channel, provider, meeting_id, 201).await
}

/// `POST /v1/calls/{channel}/token`: credentials for joining an existing call.
pub async fn join_call(ctx: &Ctx<'_>, channel: Uuid) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    let channel = channel.to_string();
    let row = ctx
        .db
        .query_opt(
            "select provider, rtk_meeting_id from call_channels \
             where channel = $1::text and created_at > now() - interval '24 hours'",
            &[Param::from(channel.as_str())],
        )
        .await
        .map_err(db_internal)?
        .ok_or(ApiError::NotFound("Görüşme bulunamadı."))?;
    let provider = Provider::parse(&row.text("provider").map_err(db_internal)?)
        .ok_or_else(|| internal("unknown provider in call_channels"))?;
    let meeting_id = row.opt_text("rtk_meeting_id").map_err(db_internal)?;

    let (agora_usage, rtk_usage) = usage(ctx, ctx.calls).await?;
    let current = match provider {
        Provider::Agora => agora_usage,
        Provider::RealtimeKit => rtk_usage,
    };
    // Joining an existing call may use the provider up to the same limit.
    if !current.configured || current.used_minutes >= ctx.calls.monthly_limit {
        return Err(ApiError::CallQuotaExhausted);
    }
    issue(ctx, user_id, &channel, provider, meeting_id, 200).await
}

/// `POST /v1/calls/{channel}/end`: stops minute accounting for this user.
pub async fn end_call(ctx: &Ctx<'_>, channel: Uuid) -> Result<Reply, ApiError> {
    let user_id = ctx.user().await?;
    let rows = ctx
        .db
        .query(
            r#"
        update call_sessions
        set ended_at = now(),
            minutes = greatest(1, least(ceil(extract(epoch from (now() - started_at)) / 60.0), $3::int))
        where channel = $1::text and user_id = $2::uuid and ended_at is null
        returning minutes
        "#,
            &[
                Param::from(channel.to_string()),
                Param::from(user_id),
                Param::from(MAX_SESSION_MINUTES),
            ],
        )
        .await
        .map_err(db_internal)?;
    let mut total = 0;
    for row in &rows {
        total += row.i64("minutes").map_err(db_internal)?;
    }
    Reply::json_pub(
        200,
        &EndedCall {
            ended: !rows.is_empty(),
            minutes: total,
        },
    )
}

async fn issue(
    ctx: &Ctx<'_>,
    user_id: Uuid,
    channel: &str,
    provider: Provider,
    meeting_id: Option<String>,
    status: u16,
) -> Result<Reply, ApiError> {
    // A rejoin closes the user's previous open session so minutes are not double counted.
    ctx.db
        .query(
            "update call_sessions set ended_at = now(), \
             minutes = greatest(1, least(ceil(extract(epoch from (now() - started_at)) / 60.0), $3::int)) \
             where channel = $1::text and user_id = $2::uuid and ended_at is null",
            &[
                Param::from(channel),
                Param::from(user_id),
                Param::from(MAX_SESSION_MINUTES),
            ],
        )
        .await
        .map_err(db_internal)?;

    let mut credentials = CallCredentials {
        channel: channel.to_string(),
        provider,
        expires_in: TOKEN_TTL_SECONDS,
        agora: None,
        realtimekit: None,
    };
    match provider {
        Provider::Agora => {
            let (app_id, certificate) = ctx.calls.agora.clone().ok_or(ApiError::Unavailable)?;
            let uid = agora::uid_for_user(&user_id);
            let salt =
                u32::from_be_bytes(random_uuid().as_bytes()[..4].try_into().unwrap_or([1; 4]));
            let token = agora::build_rtc_token(
                &app_id,
                &certificate,
                channel,
                uid,
                (now_ms() / 1000) as u32,
                TOKEN_TTL_SECONDS,
                salt,
            )
            .ok_or_else(|| internal("invalid Agora credentials"))?;
            credentials.agora = Some(AgoraCredentials { app_id, uid, token });
        }
        Provider::RealtimeKit => {
            let meeting_id =
                meeting_id.ok_or_else(|| internal("missing RealtimeKit meeting id"))?;
            let auth_token = rtk_add_participant(ctx.calls, &meeting_id, user_id).await?;
            credentials.realtimekit = Some(RealtimeKitCredentials {
                meeting_id,
                auth_token,
            });
        }
    }

    ctx.db
        .query(
            "insert into call_sessions (channel, user_id, provider) \
             values ($1::text, $2::uuid, $3::text)",
            &[
                Param::from(channel),
                Param::from(user_id),
                Param::from(provider.as_str()),
            ],
        )
        .await
        .map_err(db_internal)?;
    Reply::json_pub(status, &credentials)
}

fn rtk_base(config: &RealtimeKitConfig) -> String {
    format!(
        "https://api.cloudflare.com/client/v4/accounts/{}/realtime/kit/{}",
        config.account_id, config.app_id
    )
}

async fn rtk_post(
    config: &RealtimeKitConfig,
    path: &str,
    body: serde_json::Value,
) -> Result<serde_json::Value, ApiError> {
    let headers = Headers::new();
    let _ = headers.set("Authorization", &format!("Bearer {}", config.api_token));
    let _ = headers.set("Content-Type", "application/json");
    let mut init = RequestInit::new();
    init.with_method(Method::Post)
        .with_headers(headers)
        .with_body(Some(body.to_string().into()));
    let url = format!("{}{path}", rtk_base(config));
    let request = Request::new_with_init(&url, &init).map_err(unavailable)?;
    let mut response = Fetch::Request(request).send().await.map_err(unavailable)?;
    if !(200..300).contains(&response.status_code()) {
        log_warn(&format!(
            "RealtimeKit returned HTTP {}",
            response.status_code()
        ));
        return Err(ApiError::Unavailable);
    }
    response.json().await.map_err(unavailable)
}

async fn rtk_create_meeting(config: &CallsConfig, channel: &str) -> Result<String, ApiError> {
    let rtk = config.realtimekit.as_ref().ok_or(ApiError::Unavailable)?;
    let value = rtk_post(rtk, "/meetings", serde_json::json!({ "title": channel })).await?;
    value["data"]["id"]
        .as_str()
        .map(str::to_string)
        .ok_or_else(|| internal("RealtimeKit meeting response had no id"))
}

async fn rtk_add_participant(
    config: &CallsConfig,
    meeting_id: &str,
    user_id: Uuid,
) -> Result<String, ApiError> {
    let rtk = config.realtimekit.as_ref().ok_or(ApiError::Unavailable)?;
    let expires = (now_utc() + Duration::seconds(i64::from(TOKEN_TTL_SECONDS)))
        .format("%Y-%m-%dT%H:%M:%SZ")
        .to_string();
    let value = rtk_post(
        rtk,
        &format!("/meetings/{meeting_id}/participants"),
        serde_json::json!({
            "name": "Websachat",
            "preset_name": rtk.preset,
            "custom_participant_id": user_id.to_string(),
            "token": { "expires_on": expires },
        }),
    )
    .await?;
    value["data"]["token"]
        .as_str()
        .map(str::to_string)
        .ok_or_else(|| internal("RealtimeKit participant response had no token"))
}
