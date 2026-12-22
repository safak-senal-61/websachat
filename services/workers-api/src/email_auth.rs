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

use crate::platform::log_warn;
use serde_json::{Value, json};
use worker::{Env, Fetch, Headers, Method, Request, RequestInit};

const CODE_TEMPLATE: &str = include_str!("../templates/password-reset-code.html");
const SIGNUP_TEMPLATE: &str = include_str!("../templates/signup-code.html");
const FROM_ADDRESS: &str = "support@websachat.com";
const FROM_NAME: &str = "Websachat";
const ONESIGNAL_BASE: &str = "https://api.onesignal.com";
const SUBJECT: &str = "Websachat şifre sıfırlama kodun";
const SIGNUP_SUBJECT: &str = "Websachat doğrulama kodun";
const MAX_ERROR_CHARS: usize = 200;

/// Hata türü: kayıtsız/çakışan kullanıcı ile gerçek arıza ayrılır.
#[derive(Debug)]
pub enum EmailError {
    UnknownUser,
    Failed(String),
}

impl From<String> for EmailError {
    fn from(value: String) -> Self {
        Self::Failed(value)
    }
}

/// Doğrulama sonrası Supabase oturumu.
pub struct VerifiedSession {
    pub access_token: String,
    pub refresh_token: String,
    pub expires_in: i64,
    pub user_id: String,
}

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
    pub async fn send_reset_code(&self, email: &str) -> Result<(), EmailError> {
        let code = match self.generate_code("recovery", email, None).await {
            Ok(code) => code,
            Err((status, text)) if (400..500).contains(&status) => {
                log_warn(&format!(
                    "recovery link skipped (HTTP {status}): {}",
                    excerpt(&text)
                ));
                return Err(EmailError::UnknownUser);
            }
            Err((status, text)) => {
                return Err(EmailError::Failed(format!(
                    "Supabase HTTP {status}: {}",
                    excerpt(&text)
                )));
            }
        };
        let body = CODE_TEMPLATE.replace("{{code}}", &code);
        self.send_email(email, SUBJECT, &body).await?;
        Ok(())
    }

    /// Hesabı doğrulanmamış olarak oluşturur (Supabase e-posta göndermez) ve
    /// kodu kendi kanalımızdan yollar. Adres zaten kayıtlıysa `UnknownUser`.
    pub async fn send_signup_code(&self, email: &str, password: &str) -> Result<(), EmailError> {
        match self.generate_code("signup", email, Some(password)).await {
            Ok(code) => {
                let body = SIGNUP_TEMPLATE.replace("{{code}}", &code);
                self.send_email(email, SIGNUP_SUBJECT, &body).await?;
                Ok(())
            }
            Err((status, text)) if status == 422 || status == 409 => {
                log_warn(&format!(
                    "signup link refused (HTTP {status}): {}",
                    excerpt(&text)
                ));
                Err(EmailError::UnknownUser)
            }
            Err((status, text)) => Err(EmailError::Failed(format!(
                "Supabase HTTP {status}: {}",
                excerpt(&text)
            ))),
        }
    }

    /// Doğrulanmamış hesap için yeni kod: `magiclink` mevcut kullanıcı için
    /// kod üretir ve doğrulandığında e-postayı onaylar.
    pub async fn resend_signup_code(&self, email: &str) -> Result<(), EmailError> {
        match self.generate_code("magiclink", email, None).await {
            Ok(code) => {
                let body = SIGNUP_TEMPLATE.replace("{{code}}", &code);
                self.send_email(email, SIGNUP_SUBJECT, &body).await?;
                Ok(())
            }
            Err((status, _)) if (400..500).contains(&status) => Err(EmailError::UnknownUser),
            Err((status, text)) => Err(EmailError::Failed(format!(
                "Supabase HTTP {status}: {}",
                excerpt(&text)
            ))),
        }
    }

    /// Kayıt kodunu doğrular. Yeni hesap `signup`, yeniden gönderilen kod
    /// `magiclink`/`email` türüyle doğrulanır; ilk başarılı olan geçerlidir.
    pub async fn verify_signup(&self, email: &str, code: &str) -> Result<VerifiedSession, String> {
        let mut last = String::new();
        for kind in ["signup", "magiclink", "email"] {
            match self.verify_with(kind, email, code).await {
                Ok(session) => return Ok(session),
                Err(error) => last = error,
            }
        }
        Err(last)
    }

    async fn verify_with(
        &self,
        kind: &str,
        email: &str,
        code: &str,
    ) -> Result<VerifiedSession, String> {
        let url = format!("{}/auth/v1/verify", self.supabase_url);
        let payload = json!({ "type": kind, "email": email, "token": code }).to_string();
        let (status, text) = self.post_admin(&url, &payload).await?;
        if !(200..300).contains(&status) {
            return Err(format!("Supabase HTTP {status}: {}", excerpt(&text)));
        }
        let value: Value = serde_json::from_str(&text).map_err(|error| error.to_string())?;
        let field = |name: &str| {
            value
                .get(name)
                .and_then(Value::as_str)
                .map(str::to_string)
                .ok_or_else(|| "Supabase yanıtında oturum yok".to_string())
        };
        Ok(VerifiedSession {
            access_token: field("access_token")?,
            refresh_token: field("refresh_token")?,
            expires_in: value
                .get("expires_in")
                .and_then(Value::as_i64)
                .unwrap_or(3600),
            user_id: value
                .get("user")
                .and_then(|user| user.get("id"))
                .and_then(Value::as_str)
                .map(str::to_string)
                .ok_or_else(|| "Supabase yanıtında kullanıcı yok".to_string())?,
        })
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

    /// `generate_link` ile e-posta göndermeden tek kullanımlık kod üretir.
    async fn generate_code(
        &self,
        kind: &str,
        email: &str,
        password: Option<&str>,
    ) -> Result<String, (u16, String)> {
        let url = format!("{}/auth/v1/admin/generate_link", self.supabase_url);
        let mut payload = json!({ "type": kind, "email": email });
        if let Some(password) = password {
            payload["password"] = json!(password);
        }
        let (status, text) = self
            .post_admin(&url, &payload.to_string())
            .await
            .map_err(|error| (599, error))?;
        if !(200..300).contains(&status) {
            return Err((status, text));
        }
        let value: Value = serde_json::from_str(&text).map_err(|error| (599, error.to_string()))?;
        value
            .get("email_otp")
            .and_then(Value::as_str)
            .map(str::to_string)
            .ok_or_else(|| (599, "Supabase yanıtında kod yok".to_string()))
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
            "email_from_name": FROM_NAME,
            "email_from_address": FROM_ADDRESS,
            "email_reply_to_address": FROM_ADDRESS,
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
