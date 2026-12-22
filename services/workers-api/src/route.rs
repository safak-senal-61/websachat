//! Pure routing table. Mirrors the Axum router in `services/api`.

use uuid::Uuid;

#[derive(Debug, PartialEq)]
pub enum Route {
    Health,
    Feed,
    GetMe,
    UpsertMe,
    GetProfile(String),
    CreatePost,
    Conversations,
    Conversation(Result<Uuid, ()>),
    SendMessage(Result<Uuid, ()>),
    MarkConversationRead(Result<Uuid, ()>),
    CreateUploadUrl,
    CompleteUpload(Result<Uuid, ()>),
    MediaUrl(Result<Uuid, ()>),
    DeleteMedia(Result<Uuid, ()>),
    CreateCall,
    CallStatus,
    PasswordCode,
    PasswordVerify,
    SignupCode,
    SignupResend,
    SignupVerify,
    AdminPush,
    Realtime,
    JoinCall(Result<Uuid, ()>),
    EndCall(Result<Uuid, ()>),
    AppRpc(String),
}

#[derive(Debug, PartialEq)]
pub enum Resolved {
    Matched(Route),
    /// Path exists but not for this method; carries the `Allow` header value.
    MethodNotAllowed(&'static str),
    NotFound,
}

pub fn is_api_path(path: &str) -> bool {
    path == "/health" || path.starts_with("/v1/")
}

fn uuid_segment(segment: &str) -> Result<Uuid, ()> {
    Uuid::parse_str(segment).map_err(|_| ())
}

/// `method` must already be upper-case. HEAD is resolved like GET.
pub fn resolve(method: &str, path: &str) -> Resolved {
    use Resolved::{Matched, MethodNotAllowed};
    let method = if method == "HEAD" { "GET" } else { method };
    let segments: Vec<&str> = path.trim_start_matches('/').split('/').collect();

    match segments.as_slice() {
        ["health"] => match method {
            "GET" => Matched(Route::Health),
            _ => MethodNotAllowed("GET,HEAD"),
        },
        ["v1", "feed"] => match method {
            "GET" => Matched(Route::Feed),
            _ => MethodNotAllowed("GET,HEAD"),
        },
        ["v1", "profiles", "me"] => match method {
            "GET" => Matched(Route::GetMe),
            "PUT" => Matched(Route::UpsertMe),
            _ => MethodNotAllowed("GET,HEAD,PUT"),
        },
        ["v1", "profiles", handle] if !handle.is_empty() => match method {
            "GET" => Matched(Route::GetProfile((*handle).to_string())),
            _ => MethodNotAllowed("GET,HEAD"),
        },
        ["v1", "posts"] => match method {
            "POST" => Matched(Route::CreatePost),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "conversations"] => match method {
            "GET" => Matched(Route::Conversations),
            _ => MethodNotAllowed("GET,HEAD"),
        },
        ["v1", "conversations", id] => match method {
            "GET" => Matched(Route::Conversation(uuid_segment(id))),
            _ => MethodNotAllowed("GET,HEAD"),
        },
        ["v1", "conversations", id, "messages"] => match method {
            "POST" => Matched(Route::SendMessage(uuid_segment(id))),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "conversations", id, "read"] => match method {
            "POST" => Matched(Route::MarkConversationRead(uuid_segment(id))),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "media", "upload-url"] => match method {
            "POST" => Matched(Route::CreateUploadUrl),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "media", id, "complete"] => match method {
            "POST" => Matched(Route::CompleteUpload(uuid_segment(id))),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "media", id, "url"] => match method {
            "GET" => Matched(Route::MediaUrl(uuid_segment(id))),
            _ => MethodNotAllowed("GET,HEAD"),
        },
        ["v1", "media", id] if !id.is_empty() => match method {
            "DELETE" => Matched(Route::DeleteMedia(uuid_segment(id))),
            _ => MethodNotAllowed("DELETE"),
        },
        ["v1", "auth", "password", "code"] => match method {
            "POST" => Matched(Route::PasswordCode),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "auth", "password", "verify"] => match method {
            "POST" => Matched(Route::PasswordVerify),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "auth", "signup", "code"] => match method {
            "POST" => Matched(Route::SignupCode),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "auth", "signup", "resend"] => match method {
            "POST" => Matched(Route::SignupResend),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "auth", "signup", "verify"] => match method {
            "POST" => Matched(Route::SignupVerify),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "admin", "push"] => match method {
            "POST" => Matched(Route::AdminPush),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "app", name] => match method {
            "POST" => Matched(Route::AppRpc((*name).to_string())),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "realtime"] => match method {
            "GET" => Matched(Route::Realtime),
            _ => MethodNotAllowed("GET"),
        },
        ["v1", "calls"] => match method {
            "POST" => Matched(Route::CreateCall),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "calls", "status"] => match method {
            "GET" => Matched(Route::CallStatus),
            _ => MethodNotAllowed("GET"),
        },
        ["v1", "calls", id, "token"] => match method {
            "POST" => Matched(Route::JoinCall(uuid_segment(id))),
            _ => MethodNotAllowed("POST"),
        },
        ["v1", "calls", id, "end"] => match method {
            "POST" => Matched(Route::EndCall(uuid_segment(id))),
            _ => MethodNotAllowed("POST"),
        },
        _ => Resolved::NotFound,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const ID: &str = "6f1c1b0e-6a52-4b43-9f5d-5d0f5f4f9a11";

    #[test]
    fn resolves_signup_code_routes() {
        assert_eq!(
            resolve("POST", "/v1/auth/signup/code"),
            Resolved::Matched(Route::SignupCode)
        );
        assert_eq!(
            resolve("POST", "/v1/auth/signup/resend"),
            Resolved::Matched(Route::SignupResend)
        );
        assert_eq!(
            resolve("POST", "/v1/auth/signup/verify"),
            Resolved::Matched(Route::SignupVerify)
        );
    }

    #[test]
    fn resolves_every_axum_route() {
        assert_eq!(resolve("GET", "/health"), Resolved::Matched(Route::Health));
        assert_eq!(resolve("HEAD", "/health"), Resolved::Matched(Route::Health));
        assert_eq!(resolve("GET", "/v1/feed"), Resolved::Matched(Route::Feed));
        assert_eq!(
            resolve("GET", "/v1/profiles/me"),
            Resolved::Matched(Route::GetMe)
        );
        assert_eq!(
            resolve("PUT", "/v1/profiles/me"),
            Resolved::Matched(Route::UpsertMe)
        );
        assert_eq!(
            resolve("GET", "/v1/profiles/deniz_42"),
            Resolved::Matched(Route::GetProfile("deniz_42".into()))
        );
        assert_eq!(
            resolve("POST", "/v1/posts"),
            Resolved::Matched(Route::CreatePost)
        );
        assert_eq!(
            resolve("POST", "/v1/media/upload-url"),
            Resolved::Matched(Route::CreateUploadUrl)
        );
        let id = Uuid::parse_str(ID).unwrap();
        assert_eq!(
            resolve("POST", &format!("/v1/media/{ID}/complete")),
            Resolved::Matched(Route::CompleteUpload(Ok(id)))
        );
        assert_eq!(
            resolve("GET", &format!("/v1/media/{ID}/url")),
            Resolved::Matched(Route::MediaUrl(Ok(id)))
        );
        assert_eq!(
            resolve("DELETE", &format!("/v1/media/{ID}")),
            Resolved::Matched(Route::DeleteMedia(Ok(id)))
        );
    }

    #[test]
    fn reports_wrong_methods_and_unknown_paths() {
        assert!(matches!(
            resolve("POST", "/health"),
            Resolved::MethodNotAllowed(_)
        ));
        assert!(matches!(
            resolve("GET", "/v1/posts"),
            Resolved::MethodNotAllowed(_)
        ));
        assert!(matches!(
            resolve("GET", "/v1/media/upload-url"),
            Resolved::MethodNotAllowed(_)
        ));
        assert_eq!(
            resolve("POST", "/v1/calls"),
            Resolved::Matched(Route::CreateCall)
        );
        assert_eq!(
            resolve("POST", &format!("/v1/calls/{ID}/token")),
            Resolved::Matched(Route::JoinCall(Ok(Uuid::parse_str(ID).unwrap())))
        );
        assert_eq!(
            resolve("POST", &format!("/v1/calls/{ID}/end")),
            Resolved::Matched(Route::EndCall(Ok(Uuid::parse_str(ID).unwrap())))
        );
        assert_eq!(
            resolve("GET", "/v1/calls"),
            Resolved::MethodNotAllowed("POST")
        );
        assert_eq!(resolve("GET", "/v1/unknown"), Resolved::NotFound);
        assert_eq!(resolve("GET", "/v1/feed/"), Resolved::NotFound);
        assert_eq!(resolve("GET", "/v1/profiles/"), Resolved::NotFound);
    }

    #[test]
    fn invalid_uuid_is_kept_for_a_400_response() {
        assert_eq!(
            resolve("POST", "/v1/media/nope/complete"),
            Resolved::Matched(Route::CompleteUpload(Err(())))
        );
    }

    #[test]
    fn only_health_and_v1_are_api_paths() {
        assert!(is_api_path("/health"));
        assert!(is_api_path("/v1/feed"));
        assert!(!is_api_path("/"));
        assert!(!is_api_path("/healthz"));
        assert!(!is_api_path("/admin"));
    }
}
