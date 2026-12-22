//! Şifre sıfırlama kodları.
//!
//! Supabase Auth kullanıcı deposu olarak kalıyor, ancak e-postanın kendi
//! alan adımızdan (`support@websachat.com`) ve kendi şablonumuzla gitmesi
//! gerekiyor. Bu yüzden kod Supabase'in e-posta göndermeyen
//! `POST /auth/v1/admin/generate_link` ucuyla üretilir, OneSignal e-posta
//! kanalıyla gönderilir. Doğrulamada kod GoTrue'ya iletilir ve karşılığında
//! kısa ömürlü bir oturum döner; uygulama yeni şifreyi o oturumla yazar.
//!
//! Servis anahtarı yalnızca secret olarak okunur ve hiçbir zaman loglanmaz.

use serde_json::{Value, json};
use worker::{Env, Fetch, Headers, Method, Request, RequestInit};

const CODE_TEMPLATE: &str = include_str!("../templates/password-reset-code.html");
const ONESIGNAL_BASE: &str = "https://api.onesignal.com";
const SUBJECT: &str = "Websachat şifre sıfırlama kodun";
const MAX_ERROR_CHARS: usize = 200;

/// E-posta gönderimi ve kod doğrulaması için gereken ayarlar. Dördü de
/// tanımlı değilse özellik devre dışı kalır ve uçlar 503 döner.
pub struct EmailAuth {
    supabase_url: String,
    service_role: String,
    app_id: String,
    rest_api_key: String,
}

impl EmailAuth {
    pub fn from_env(env: &Env) -> Option<Self> {
        Some(Self {
            supabase_url: crate::config::read(env, "SUPABASE_URL")?
                .trim_end_matches('/')
                .to_string(),
            service_role: crate::config::read(env, "SUPABASE_SERVICE_ROLE_KEY")?,
            app_id: crate::config::read(env, "ONESIGNAL_APP_ID")?,
            rest_api_key: crate::config::read(env, "ONESIGNAL_REST_API_KEY")?,
        })
    }

    /// Şifre sıfırlama kodu üretir ve e-posta ile gönderir. Adres kayıtlı
    /// değilse Supabase hata döner; çağıran taraf bunu dışarıya sızdırmaz.
    pub async fn send_reset_code(&self, email: &str) -> Result<(), String> {
        let code = self.recovery_code(email).await?;
        let body = CODE_TEMPLATE.replace("{{code}}", &code);
        self.send_email(email, SUBJECT, &body).await
    }

    /// Kodu GoTrue'ya doğrular ve kısa ömürlü oturumu döner. Oturum, şifre
    /// yazma yetkisini taşıdığı için istemciye yalnızca bu yanıtla verilir.
    pub async fn verify_code(&self, email: &str, code: &str) -> Result<(String, String), String> {
        let url = format!("{}/auth/v1/verify", self.supabase_url);
        let payload = json!({
            "type": "recovery",
            "email": email,
            "token": code,
        })
        .to_string();
        let (status, text) = self.post_admin(&url, &payload).await?;
        if !(200..300).contains(&status) {
            return Err(format!("Supabase HTTP {status}: {}", excerpt(&text)));
        }
        let value: Value = serde_json::from_str(&text).map_err(|error| error.to_string())?;
        let access_token = value
            .get("access_token")
            .and_then(Value::as_str)
            .ok_or_else(|| "Supabase yanıtında oturum yok".to_string())?;
        let refresh_token = value
            .get("refresh_token")
            .and_then(Value::as_str)
            .ok_or_else(|| "Supabase yanıtında oturum yok".to_string())?;
        Ok((access_token.to_string(), refresh_token.to_string()))
    }

    async fn recovery_code(&self, email: &str) -> Result<String, String> {
        let url = format!("{}/auth/v1/admin/generate_link", self.supabase_url);
        let payload = json!({
            "type": "recovery",
            "email": email,
        })
        .to_string();
        let (status, text) = self.post_admin(&url, &payload).await?;
        if !(200..300).contains(&status) {
            return Err(format!("Supabase HTTP {status}: {}", excerpt(&text)));
        }
        let value: Value = serde_json::from_str(&text).map_err(|error| error.to_string())?;
        value
            .get("email_otp")
            .and_then(Value::as_str)
            .map(str::to_string)
            .ok_or_else(|| "Supabase yanıtında kod yok".to_string())
    }

    async fn post_admin(&self, url: &str, payload: &str) -> Result<(u16, String), String> {
        post(
            url,
            payload,
            vec![
                ("Content-Type", "application/json".to_string()),
                ("apikey", self.service_role.clone()),
                ("Authorization", format!("Bearer {}", self.service_role)),
            ],
        )
        .await
    }

    async fn send_email(&self, email: &str, subject: &str, html: &str) -> Result<(), String> {
        self.ensure_subscription(email).await?;
        let payload = json!({
            "app_id": self.app_id,
            "include_aliases": { "external_id": [email] },
            "target_channel": "email",
            "email_subject": subject,
            "email_body": html,
        })
        .to_string();
        let (status, text) = post(
            &format!("{ONESIGNAL_BASE}/notifications"),
            &payload,
            vec![
                ("Content-Type", "application/json".to_string()),
                ("Authorization", format!("Key {}", self.rest_api_key)),
            ],
        )
        .await?;
        if !(200..300).contains(&status) {
            return Err(format!("OneSignal HTTP {status}: {}", excerpt(&text)));
        }
        Ok(())
    }

    /// OneSignal'da e-posta aboneliği yoksa oluşturur. `external_id` olarak
    /// adresin kendisi kullanılır: deterministik, ek tablo gerektirmez ve
    /// uygulama içi oturumdan bağımsızdır. Abonelik zaten varsa OneSignal
    /// 409 dönebilir; bu durum hata sayılmaz.
    async fn ensure_subscription(&self, email: &str) -> Result<(), String> {
        let payload = json!({
            "identity": { "external_id": email },
            "subscriptions": [{ "type": "Email", "token": email, "enabled": true }],
        })
        .to_string();
        let (status, text) = post(
            &format!("{ONESIGNAL_BASE}/apps/{}/users", self.app_id),
            &payload,
            vec![
                ("Content-Type", "application/json".to_string()),
                ("Authorization", format!("Key {}", self.rest_api_key)),
            ],
        )
        .await?;
        if !(200..300).contains(&status) && status != 409 {
            return Err(format!("OneSignal HTTP {status}: {}", excerpt(&text)));
        }
        Ok(())
    }
}

async fn post(
    url: &str,
    payload: &str,
    headers: Vec<(&str, String)>,
) -> Result<(u16, String), String> {
    let outgoing = Headers::new();
    for (name, value) in headers {
        outgoing
            .set(name, &value)
            .map_err(|error| error.to_string())?;
    }
    let mut init = RequestInit::new();
    init.with_method(Method::Post)
        .with_headers(outgoing)
        .with_body(Some(payload.to_string().into()));
    let request = Request::new_with_init(url, &init).map_err(|error| error.to_string())?;
    let mut response = Fetch::Request(request)
        .send()
        .await
        .map_err(|error| error.to_string())?;
    let status = response.status_code();
    let text = response.text().await.unwrap_or_default();
    Ok((status, text))
}

/// Hata gövdeleri loga kısa haliyle girer.
fn excerpt(text: &str) -> String {
    let trimmed = text.trim();
    let mut out: String = trimmed.chars().take(MAX_ERROR_CHARS).collect();
    if trimmed.chars().count() > MAX_ERROR_CHARS {
        out.push('…');
    }
    out
}
