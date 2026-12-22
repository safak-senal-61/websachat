//! Request pipeline: routing, CORS, security headers, rate limiting, body limits.
//!
//! Behaviour matches the previous container edge (`services/api/edge`) and the
//! Axum router, so clients only need a new base URL.

use serde::de::DeserializeOwned;
use worker::{Env, Headers, Request, Response, Result};

use websachat_core::{
    dto::{
        AdminPushRequest, CreatePostRequest, CreateUploadRequest, PasswordCodeRequest,
        PasswordVerifyRequest, SendMessageRequest, SignupRequest, SignupResendRequest,
        UpsertProfileRequest,
    },
    error::ApiError,
};

use crate::{
    app_rpc,
    auth::SupabaseAuth,
    calls::{self, CallsConfig},
    config::{self, Config},
    cors,
    db::Db,
    email_auth::EmailAuth,
    handlers::{self, Ctx, Reply},
    neon::NeonTarget,
    platform::{log_error, log_warn},
    push::PushConfig,
    r2::Media,
    route::{self, Resolved, Route},
};

/// Matches the previous edge limit; JSON bodies here are tiny.
const MAX_REQUEST_BYTES: usize = 2 * 1024 * 1024;

/// Failure modes of a handler. `Plain` mirrors Axum's text rejections
/// (bad path, bad query, bad JSON), which have no JSON error body.
enum Fail {
    Api(ApiError),
    Plain(u16, &'static str),
}

impl From<ApiError> for Fail {
    fn from(error: ApiError) -> Self {
        Self::Api(error)
    }
}

pub async fn handle(mut req: Request, env: Env) -> Result<Response> {
    let url = req.url()?;
    let path = url.path().to_string();
    let method = req.method().to_string().to_ascii_uppercase();

    if !route::is_api_path(&path) {
        return Response::error("Not found", 404);
    }

    let origin = req.headers().get("origin")?;
    let request_id = req
        .headers()
        .get("x-request-id")?
        .filter(|value| !value.is_empty() && value.len() <= 128)
        .unwrap_or_else(|| crate::platform::random_uuid().to_string());

    let config = match Config::from_env(&env) {
        Ok(config) => config,
        Err(message) => {
            log_error(&format!("worker misconfigured: {message}"));
            let base = Base::new(&request_id, None, &[]);
            return base.finish(Fail::Api(ApiError::Unavailable).into_response()?);
        }
    };
    let allowed_origin = cors::allowed_origin(origin.as_deref(), &config.cors_origins);
    let base = Base::new(&request_id, allowed_origin, &config.cors_origins);

    if method == "OPTIONS" {
        let status = if allowed_origin.is_some() { 204 } else { 403 };
        let response = Response::empty()?.with_status(status);
        return base.finish(response);
    }

    if path.starts_with("/v1/") {
        let ip = req
            .headers()
            .get("cf-connecting-ip")?
            .unwrap_or_else(|| "unknown".to_string());
        if !rate_limit_allows(&env, &format!("{ip}:{path}")).await {
            let response = Response::error("Too many requests", 429)?;
            response.headers().set("Retry-After", "60")?;
            return base.finish(response);
        }
    }

    let routed = route::resolve(&method, &path);
    let reply = match routed {
        Resolved::NotFound => return base.finish(Response::empty()?.with_status(404)),
        Resolved::MethodNotAllowed(allow) => {
            let response = Response::empty()?.with_status(405);
            response.headers().set("Allow", allow)?;
            return base.finish(response);
        }
        Resolved::Matched(Route::Realtime) => {
            return realtime(&req, &env, &config, &base).await;
        }
        Resolved::Matched(route) => {
            let body = match read_body(&mut req).await {
                Ok(body) => body,
                Err(too_large) => return base.finish(too_large),
            };
            let content_type = req.headers().get("content-type")?;
            let authorization = req.headers().get("authorization")?;

            let db = match NeonTarget::from_database_url(
                &config.database_url,
                config.neon_http_endpoint.as_deref(),
            ) {
                Ok(target) => Db::new(target),
                Err(message) => {
                    log_error(&format!("worker misconfigured: {message}"));
                    return base.finish(Fail::Api(ApiError::Unavailable).into_response()?);
                }
            };
            let auth = SupabaseAuth::new(
                &config.supabase_url,
                config.jwt_issuer.clone(),
                config.jwt_audience.clone(),
            );
            let media = build_media(&env);
            let calls_config = CallsConfig::from_env(&env);
            let push_config = PushConfig::from_env(&env);
            let email_config = EmailAuth::from_env(&env);
            let ctx = Ctx {
                calls: &calls_config,
                db: &db,
                auth: &auth,
                media: media.as_ref(),
                authorization,
                message_key: &config.message_key,
                push: push_config.as_ref(),
                email: email_config.as_ref(),
                admin_secret: config::read(&env, "ADMIN_INGEST_SECRET"),
            };
            dispatch(route, &ctx, &url, content_type.as_deref(), &body).await
        }
    };

    let mut response = match reply {
        Ok(reply) => reply.into_response()?,
        Err(fail) => fail.into_response()?,
    };
    if method == "HEAD" {
        response = Response::empty()?
            .with_status(response.status_code())
            .with_headers(response.headers().clone());
    }
    base.finish(response)
}

async fn dispatch(
    route: Route,
    ctx: &Ctx<'_>,
    url: &worker::Url,
    content_type: Option<&str>,
    body: &[u8],
) -> std::result::Result<Reply, Fail> {
    const BAD_URL: Fail = Fail::Plain(400, "Invalid URL");
    Ok(match route {
        Route::Health => handlers::health(ctx).await?,
        Route::Feed => handlers::get_feed(ctx, feed_limit(url)?).await?,
        Route::CallStatus => calls::call_status(ctx).await?,
        Route::CreateCall => calls::create_call(ctx).await?,
        Route::JoinCall(id) => calls::join_call(ctx, id.map_err(|_| BAD_URL)?).await?,
        Route::EndCall(id) => calls::end_call(ctx, id.map_err(|_| BAD_URL)?).await?,
        Route::Realtime => Fail::Plain(404, "Not found").into_err()?,
        Route::AppRpc(name) => {
            let args: serde_json::Value = if body.is_empty() {
                serde_json::Value::Null
            } else {
                parse_json(content_type, body)?
            };
            app_rpc::app_rpc(ctx, &name, args).await?
        }
        Route::GetMe => handlers::get_me(ctx).await?,
        Route::UpsertMe => {
            let payload: UpsertProfileRequest = parse_json(content_type, body)?;
            handlers::upsert_me(ctx, payload).await?
        }
        Route::GetProfile(raw) => {
            let handle = percent_encoding::percent_decode_str(&raw)
                .decode_utf8()
                .map_err(|_| BAD_URL)?;
            handlers::get_profile(ctx, &handle).await?
        }
        Route::CreatePost => {
            let payload: CreatePostRequest = parse_json(content_type, body)?;
            handlers::create_post(ctx, payload).await?
        }
        Route::PasswordCode => {
            let payload: PasswordCodeRequest = parse_json(content_type, body)?;
            handlers::request_password_code(ctx, payload).await?
        }
        Route::PasswordVerify => {
            let payload: PasswordVerifyRequest = parse_json(content_type, body)?;
            handlers::verify_password_code(ctx, payload).await?
        }
        Route::AdminPush => {
            let payload: AdminPushRequest = parse_json(content_type, body)?;
            handlers::admin_push(ctx, payload).await?
        }
        Route::SignupCode => {
            let payload: SignupRequest = parse_json(content_type, body)?;
            handlers::request_signup_code(ctx, payload).await?
        }
        Route::SignupResend => {
            let payload: SignupResendRequest = parse_json(content_type, body)?;
            handlers::resend_signup_code(ctx, payload).await?
        }
        Route::SignupVerify => {
            let payload: PasswordVerifyRequest = parse_json(content_type, body)?;
            handlers::verify_signup_code(ctx, payload).await?
        }
        Route::Conversations => handlers::get_conversations(ctx).await?,
        Route::Conversation(id) => {
            handlers::get_conversation(ctx, id.map_err(|_| BAD_URL)?).await?
        }
        Route::SendMessage(id) => {
            let payload: SendMessageRequest = parse_json(content_type, body)?;
            handlers::send_message(ctx, id.map_err(|_| BAD_URL)?, payload).await?
        }
        Route::MarkConversationRead(id) => {
            handlers::mark_conversation_read(ctx, id.map_err(|_| BAD_URL)?).await?
        }
        Route::CreateUploadUrl => {
            let payload: CreateUploadRequest = parse_json(content_type, body)?;
            handlers::create_upload_url(ctx, payload).await?
        }
        Route::CompleteUpload(id) => {
            handlers::complete_upload(ctx, id.map_err(|_| BAD_URL)?).await?
        }
        Route::MediaUrl(id) => handlers::media_url(ctx, id.map_err(|_| BAD_URL)?).await?,
        Route::DeleteMedia(id) => handlers::delete_media(ctx, id.map_err(|_| BAD_URL)?).await?,
    })
}

fn feed_limit(url: &worker::Url) -> std::result::Result<Option<i64>, Fail> {
    for (name, value) in url.query_pairs() {
        if name == "limit" {
            return value
                .parse::<i64>()
                .map(Some)
                .map_err(|_| Fail::Plain(400, "Failed to deserialize query string"));
        }
    }
    Ok(None)
}

fn parse_json<T: DeserializeOwned>(
    content_type: Option<&str>,
    body: &[u8],
) -> std::result::Result<T, Fail> {
    let is_json = content_type
        .map(|value| {
            value
                .split(';')
                .next()
                .unwrap_or_default()
                .trim()
                .to_ascii_lowercase()
        })
        .is_some_and(|mime| mime == "application/json" || mime.ends_with("+json"));
    if !is_json {
        return Err(Fail::Plain(
            415,
            "Expected request with `Content-Type: application/json`",
        ));
    }
    serde_json::from_slice(body).map_err(|error| {
        if error.is_data() {
            Fail::Plain(
                422,
                "Failed to deserialize the JSON body into the target type",
            )
        } else {
            Fail::Plain(400, "Failed to parse the request body as JSON")
        }
    })
}

/// Reads at most [`MAX_REQUEST_BYTES`]; larger bodies get a 413.
async fn read_body(req: &mut Request) -> std::result::Result<Vec<u8>, Response> {
    let too_large = || {
        Response::error("Request body too large", 413)
            .unwrap_or_else(|_| Response::empty().expect("empty response").with_status(413))
    };
    if !matches!(
        req.method().to_string().to_ascii_uppercase().as_str(),
        "POST" | "PUT" | "PATCH"
    ) {
        return Ok(Vec::new());
    }
    if req
        .headers()
        .get("content-length")
        .ok()
        .flatten()
        .and_then(|value| value.parse::<usize>().ok())
        .is_some_and(|length| length > MAX_REQUEST_BYTES)
    {
        return Err(too_large());
    }
    match req.bytes().await {
        Ok(bytes) if bytes.len() <= MAX_REQUEST_BYTES => Ok(bytes),
        Ok(_) => Err(too_large()),
        Err(_) => Ok(Vec::new()),
    }
}

/// Fails open when the binding is absent (local dev) but never when it says no.
async fn rate_limit_allows(env: &Env, key: &str) -> bool {
    match env.rate_limiter("API_RATE_LIMITER") {
        Ok(limiter) => match limiter.limit(key.to_string()).await {
            Ok(outcome) => outcome.success,
            Err(error) => {
                log_warn(&format!("rate limiter error: {error}"));
                true
            }
        },
        Err(_) => true,
    }
}

fn build_media(env: &Env) -> Option<Media> {
    let signer = config::r2_signer(env)?;
    let bucket = env.bucket("MEDIA_BUCKET").ok()?;
    Some(Media { bucket, signer })
}

impl Fail {
    fn into_err<T>(self) -> std::result::Result<T, Fail> {
        Err(self)
    }

    fn into_response(self) -> Result<Response> {
        match self {
            Self::Api(error) => api_error_response(&error),
            Self::Plain(status, text) => Response::error(text, status),
        }
    }
}

impl Reply {
    fn into_response(self) -> Result<Response> {
        let headers = Headers::new();
        headers.set("Content-Type", "application/json")?;
        if let Some(cache_control) = self.cache_control {
            headers.set("Cache-Control", cache_control)?;
        }
        Ok(Response::builder()
            .with_status(self.status)
            .with_headers(headers)
            .fixed(self.body.into_bytes()))
    }
}

fn api_error_response(error: &ApiError) -> Result<Response> {
    let headers = Headers::new();
    headers.set("Content-Type", "application/json")?;
    Ok(Response::builder()
        .with_status(error.status())
        .with_headers(headers)
        .fixed(error.body().to_string().into_bytes()))
}

/// Headers added to every API response.
struct Base<'a> {
    request_id: &'a str,
    allowed_origin: Option<&'a str>,
    cors_configured: bool,
}

impl<'a> Base<'a> {
    fn new(request_id: &'a str, allowed_origin: Option<&'a str>, origins: &[String]) -> Self {
        Self {
            request_id,
            allowed_origin,
            cors_configured: !origins.is_empty(),
        }
    }

    fn finish(&self, response: Response) -> Result<Response> {
        let headers = response.headers();
        headers.set("X-Content-Type-Options", "nosniff")?;
        headers.set("X-Frame-Options", "DENY")?;
        headers.set("Referrer-Policy", "no-referrer")?;
        headers.set("Cross-Origin-Resource-Policy", "same-site")?;
        headers.set("X-Request-Id", self.request_id)?;
        if !headers.has("Cache-Control")? {
            headers.set("Cache-Control", "no-store")?;
        }
        if self.cors_configured {
            headers.append("Vary", "Origin")?;
        }
        if let Some(origin) = self.allowed_origin {
            headers.set("Access-Control-Allow-Origin", origin)?;
            headers.set("Access-Control-Allow-Methods", cors::ALLOW_METHODS)?;
            headers.set("Access-Control-Allow-Headers", cors::ALLOW_HEADERS)?;
            headers.set("Access-Control-Max-Age", cors::MAX_AGE)?;
        }
        Ok(response)
    }
}

/// `GET /v1/realtime`: authenticated WebSocket, handled by the caller's hub.
async fn realtime(req: &Request, env: &Env, config: &Config, base: &Base<'_>) -> Result<Response> {
    // Browsers always send Origin on WebSocket upgrades; native apps do not.
    if let Some(origin) = req.headers().get("origin")?
        && cors::allowed_origin(Some(&origin), &config.cors_origins).is_none()
    {
        return base.finish(Response::error("Origin not allowed", 403)?);
    }
    let is_upgrade = req
        .headers()
        .get("upgrade")?
        .is_some_and(|value| value.eq_ignore_ascii_case("websocket"));
    if !is_upgrade {
        return base.finish(Response::error("Expected WebSocket upgrade", 426)?);
    }

    let auth = SupabaseAuth::new(
        &config.supabase_url,
        config.jwt_issuer.clone(),
        config.jwt_audience.clone(),
    );
    let authorization = req.headers().get("authorization")?;
    let user_id = match auth.verify_bearer(authorization.as_deref()).await {
        Ok(user_id) => user_id,
        Err(error) => return base.finish(api_error_response(&error)?),
    };

    let namespace = match env.durable_object("USER_HUB") {
        Ok(namespace) => namespace,
        Err(error) => {
            log_error(&format!("USER_HUB binding missing: {error}"));
            return base.finish(api_error_response(&ApiError::Unavailable)?);
        }
    };
    let stub = namespace.id_from_name(&user_id.to_string())?.get_stub()?;
    let headers = Headers::new();
    headers.set("Upgrade", "websocket")?;
    headers.set("x-user-id", &user_id.to_string())?;
    let mut init = worker::RequestInit::new();
    init.with_method(worker::Method::Get).with_headers(headers);
    let forwarded = Request::new_with_init("https://hub/connect", &init)?;
    let response = stub.fetch_with_request(forwarded).await?;
    if response.status_code() == 101 {
        // WebSocket responses carry immutable headers; return them untouched.
        return Ok(response);
    }
    base.finish(Response::error(
        "Realtime unavailable",
        response.status_code(),
    )?)
}
