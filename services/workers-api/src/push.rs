//! OneSignal REST API üzerinden push bildirimi gönderimi.
//!
//! `ONESIGNAL_APP_ID` ve `ONESIGNAL_REST_API_KEY` tanımlı değilse bildirim
//! gönderimi devre dışı kalır; mesajlaşma akışı OneSignal olmadan da aynı
//! şekilde çalışmaya devam eder.

use serde_json::{Value, json};
use worker::{Env, Fetch, Headers, Method, Request, RequestInit};

const DEFAULT_ENDPOINT: &str = "https://api.onesignal.com/notifications";
const MAX_ERROR_CHARS: usize = 200;

/// OneSignal uygulama ayarları. App ID gizli değildir, REST API anahtarı
/// yalnızca secret olarak tutulur ve hiçbir zaman loglanmaz.
pub struct PushConfig {
    app_id: String,
    rest_api_key: String,
    endpoint: String,
}

impl PushConfig {
    pub fn from_env(env: &Env) -> Option<Self> {
        let app_id = crate::config::read(env, "ONESIGNAL_APP_ID")?;
        let rest_api_key = crate::config::read(env, "ONESIGNAL_REST_API_KEY")?;
        let endpoint = crate::config::read(env, "ONESIGNAL_API_URL")
            .unwrap_or_else(|| DEFAULT_ENDPOINT.to_string());
        Some(Self {
            app_id,
            rest_api_key,
            endpoint,
        })
    }

    /// `external_ids` OneSignal tarafındaki `external_id` değerleridir; mobil
    /// uygulama oturum açınca Supabase kullanıcı kimliğini bu alana yazar.
    /// Mesaj içeriği gizlilik gereği gönderilmez.
    pub async fn send_push(
        &self,
        external_ids: &[String],
        heading: &str,
        body: &str,
    ) -> Result<(), String> {
        if external_ids.is_empty() {
            return Ok(());
        }
        let payload = build_payload(&self.app_id, external_ids, heading, body).to_string();
        let headers = Headers::new();
        headers
            .set("Content-Type", "application/json")
            .map_err(|error| error.to_string())?;
        headers
            .set("Authorization", &format!("Key {}", self.rest_api_key))
            .map_err(|error| error.to_string())?;

        let mut init = RequestInit::new();
        init.with_method(Method::Post)
            .with_headers(headers)
            .with_body(Some(payload.into()));
        let request =
            Request::new_with_init(&self.endpoint, &init).map_err(|error| error.to_string())?;
        let mut response = Fetch::Request(request)
            .send()
            .await
            .map_err(|error| error.to_string())?;

        let status = response.status_code();
        if !(200..300).contains(&status) {
            let text = response.text().await.unwrap_or_default();
            return Err(format!("OneSignal HTTP {status}: {}", error_excerpt(&text)));
        }
        Ok(())
    }
}

fn build_payload(app_id: &str, external_ids: &[String], heading: &str, body: &str) -> Value {
    json!({
        "app_id": app_id,
        "target_channel": "push",
        "include_aliases": { "external_id": external_ids },
        "headings": { "en": heading },
        "contents": { "en": body },
    })
}

/// Hata gövdesi kısaltılır; yanıt anahtar sızdırmaz ama log boyutu sınırlı kalır.
fn error_excerpt(text: &str) -> String {
    text.chars().take(MAX_ERROR_CHARS).collect()
}

#[cfg(test)]
mod tests {
    use super::build_payload;

    #[test]
    fn payload_targets_external_ids() {
        let value = build_payload(
            "app-id",
            &["user-1".to_string(), "user-2".to_string()],
            "Yeni mesaj",
            "Yeni bir mesajın var.",
        );
        assert_eq!(value["app_id"], "app-id");
        assert_eq!(value["target_channel"], "push");
        assert_eq!(value["include_aliases"]["external_id"][0], "user-1");
        assert_eq!(value["include_aliases"]["external_id"][1], "user-2");
        assert_eq!(value["headings"]["en"], "Yeni mesaj");
        assert_eq!(value["contents"]["en"], "Yeni bir mesajın var.");
    }

    #[test]
    fn payload_without_recipients_still_builds() {
        let value = build_payload("app-id", &[], "Yeni mesaj", "gövde");
        assert!(value["include_aliases"]["external_id"].is_array());
    }
}
