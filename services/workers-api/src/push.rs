//! OneSignal REST API üzerinden push bildirimi gönderimi.
//!
//! Bildirimler veritabanı olaylarından üretilir: `notifications` tablosuna
//! yazılan sosyal olaylar (takip, beğeni, yorum, arkadaşlık, hediye) ve
//! `messages` tablosuna yazılan yeni mesajlar `push_outbox` kuyruğuna kopyalanır.
//! Worker kuyruğu boşaltırken OneSignal'a tek tek gönderir.
//!
//! Kuyruk nesneleri ilk kullanımda oluşturulur; oluşturma başarısız olursa
//! yalnızca uyarı loglanır ve uygulamanın geri kalanı etkilenmez.

use std::cell::Cell;
use std::collections::BTreeMap;

use serde_json::{Value, json};
use worker::{Env, Fetch, Headers, Method, Request, RequestInit};

use crate::db::Db;
use crate::platform::log_warn;

const DEFAULT_ENDPOINT: &str = "https://api.onesignal.com/notifications";
const MAX_ERROR_CHARS: usize = 200;
/// Tek istekte boşaltılan en fazla bildirim sayısı; gecikmeyi sınırlar.
const DRAIN_LIMIT: i64 = 10;
/// Aynı isolate'te boşaltmalar arası en kısa süre; Neon sorgu bütçesini korur.
const DRAIN_INTERVAL_MS: i64 = 1_000;

/// OneSignal uygulama ayarları. App ID gizli değildir, REST API anahtarı
/// yalnızca secret olarak tutulur ve hiçbir zaman loglanmaz.
pub struct PushConfig {
    app_id: String,
    rest_api_key: String,
    endpoint: String,
}

thread_local! {
    static OUTBOX_READY: Cell<bool> = const { Cell::new(false) };
    static LAST_DRAIN_MS: Cell<i64> = const { Cell::new(0) };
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

    /// Bekleyen kuyruk satırlarını OneSignal'a gönderir. En iyi çaba esaslıdır:
    /// hata olsa bile satırlar işaretlenir, böylece aynı bildirim sonsuza kadar
    /// yeniden denenip yeni bildirimleri engellemez.
    pub async fn drain(&self, db: &Db) {
        let now = crate::platform::now_ms();
        if now.saturating_sub(LAST_DRAIN_MS.with(Cell::get)) < DRAIN_INTERVAL_MS {
            return;
        }
        LAST_DRAIN_MS.with(|last| last.set(now));
        ensure_outbox(db).await;
        let sql = format!(
            "select id, user_id::text as user_id, kind, body
             from push_outbox
             where sent_at is null
             order by id asc
             limit {DRAIN_LIMIT}"
        );
        let rows = match db.query(&sql, &[]).await {
            Ok(rows) => rows,
            Err(error) => {
                log_warn(&format!("push outbox read failed: {error}"));
                return;
            }
        };
        if rows.is_empty() {
            return;
        }

        // Aynı başlık ve gövdeyi paylaşan alıcılar tek istekte toplanır.
        let mut groups: BTreeMap<(String, String), Vec<String>> = BTreeMap::new();
        let mut attempted: Vec<String> = Vec::with_capacity(rows.len());
        for row in &rows {
            let Ok(id) = row.i64("id") else { continue };
            let Ok(user_id) = row.text("user_id") else {
                continue;
            };
            let Ok(kind) = row.text("kind") else { continue };
            let Ok(body) = row.text("body") else { continue };
            attempted.push(id.to_string());
            groups.entry((kind, body)).or_default().push(user_id);
        }

        for ((kind, body), recipients) in groups {
            let heading = title_for(&kind);
            if let Err(error) = self.send_push(&recipients, heading, &body).await {
                log_warn(&format!("push notification failed ({kind}): {error}"));
            }
        }

        if attempted.is_empty() {
            return;
        }
        let id_list = attempted.join(",");
        let sql = format!("update push_outbox set sent_at = now() where id in ({id_list})");
        if let Err(error) = db.query(&sql, &[]).await {
            log_warn(&format!("push outbox mark failed: {error}"));
        }
    }

    /// `external_ids` OneSignal tarafındaki `external_id` değerleridir; mobil
    /// uygulama oturum açınca Supabase kullanıcı kimliğini bu alana yazar.
    /// Mesaj içeriği gizlilik gereği gönderilmez.
    pub async fn send_push(
        &self,
        external_ids: &[String],
        heading: &str,
        body: &str,
    ) -> Result<String, String> {
        if external_ids.is_empty() {
            return Ok(String::new());
        }
        let payload = build_payload(&self.app_id, external_ids, heading, body);
        self.post(payload).await
    }

    /// Bildirimi tüm abonelere gönderir (yönetim paneli).
    pub async fn send_to_all(&self, heading: &str, body: &str) -> Result<String, String> {
        let payload = json!({
            "app_id": self.app_id,
            "target_channel": "push",
            "included_segments": ["Subscribed Users"],
            "headings": { "en": heading },
            "contents": { "en": body },
        });
        self.post(payload).await
    }

    async fn post(&self, payload: Value) -> Result<String, String> {
        let payload = payload.to_string();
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
        let text = response.text().await.unwrap_or_default();
        if !(200..300).contains(&status) {
            return Err(format!("OneSignal HTTP {status}: {}", error_excerpt(&text)));
        }
        // OneSignal bazı hataları 200 ile `errors` alanında döner.
        if let Ok(value) = serde_json::from_str::<Value>(&text)
            && let Some(errors) = value.get("errors")
            && !errors.is_null()
        {
            return Err(format!("OneSignal: {}", error_excerpt(&errors.to_string())));
        }
        Ok(error_excerpt(&text))
    }
}

/// Kuyruk tablosu ve tetikleyicileri yoksa oluşturur. Hatalar yutulur: push
/// çalışmaz ama uygulamanın diğer uçları etkilenmez.
async fn ensure_outbox(db: &Db) {
    if OUTBOX_READY.with(Cell::get) {
        return;
    }
    let state = db
        .query_one(
            "select case when
                 to_regclass('public.push_outbox') is not null
                 and exists (select 1 from pg_trigger where tgname = 'push_outbox_notification')
                 and exists (select 1 from pg_trigger where tgname = 'push_outbox_message')
               then 'yes' else 'no' end as state",
            &[],
        )
        .await
        .ok()
        .and_then(|row| row.text("state").ok());
    if state.as_deref() != Some("yes")
        && let Err(error) = db.batch(&outbox_ddl()).await
    {
        log_warn(&format!("push outbox setup failed: {error}"));
    }
    OUTBOX_READY.with(|ready| ready.set(true));
}

fn outbox_ddl() -> Vec<String> {
    [
        "create table if not exists push_outbox (
             id bigserial primary key,
             user_id uuid not null,
             kind text not null,
             body text not null,
             ref text,
             created_at timestamptz not null default now(),
             sent_at timestamptz
         )",
        "create index if not exists push_outbox_pending_idx
             on push_outbox (id) where sent_at is null",
        r#"create or replace function push_outbox_from_notification() returns trigger
           language plpgsql as $$
           begin
             insert into push_outbox (user_id, kind, body, ref)
             values (new.user_id, new.kind, new.body, new.ref);
             return new;
           end
           $$"#,
        r#"create or replace function push_outbox_from_message() returns trigger
           language plpgsql as $$
           declare
             sender_name text;
             recipient uuid;
           begin
             select coalesce(p.display_name, 'Bir kullanıcı') into sender_name
             from profiles p where p.id = new.sender_id;
             for recipient in
               select cm.user_id from conversation_members cm
               where cm.conversation_id = new.conversation_id
                 and cm.user_id <> new.sender_id
             loop
               insert into push_outbox (user_id, kind, body, ref)
               values (
                 recipient,
                 'message',
                 coalesce(sender_name, 'Bir kullanıcı') || ' yeni bir mesaj gönderdi.',
                 new.conversation_id::text
               );
             end loop;
             return new;
           end
           $$"#,
        "drop trigger if exists push_outbox_notification on notifications",
        "create trigger push_outbox_notification
             after insert on notifications
             for each row execute function push_outbox_from_notification()",
        "drop trigger if exists push_outbox_message on messages",
        "create trigger push_outbox_message
             after insert on messages
             for each row execute function push_outbox_from_message()",
    ]
    .into_iter()
    .map(str::to_string)
    .collect()
}

/// Bildirim türüne göre başlık. Gövde metni veritabanından geldiği gibi kalır.
fn title_for(kind: &str) -> &'static str {
    match kind {
        "message" => "Yeni mesaj",
        "follow" => "Yeni takipçi",
        "like" => "Yeni beğeni",
        "comment" => "Yeni yorum",
        "friend" | "friend_request" => "Arkadaşlık",
        "gift" => "Hediye",
        _ => "Websachat",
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
    use super::{build_payload, outbox_ddl, title_for};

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
    fn titles_cover_known_kinds() {
        assert_eq!(title_for("message"), "Yeni mesaj");
        assert_eq!(title_for("follow"), "Yeni takipçi");
        assert_eq!(title_for("gift"), "Hediye");
        assert_eq!(title_for("unknown-kind"), "Websachat");
    }

    #[test]
    fn ddl_is_idempotent_and_covers_both_tables() {
        let statements = outbox_ddl();
        let joined = statements.join("\n");
        assert!(joined.contains("create table if not exists push_outbox"));
        assert!(joined.contains("after insert on notifications"));
        assert!(joined.contains("after insert on messages"));
        assert!(joined.contains("new.conversation_id::text"));
        assert_eq!(statements.len(), 8);
    }
}
