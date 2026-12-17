# Websachat API

Rust/Axum API ve PostgreSQL migration alanı. Üretim API'si artık `services/workers-api` (Cloudflare Workers, WASM); bu sürüm Docker ile çalışan yedek yoldur. Ortak mantık `services/core` içindedir.

Neon üzerinde çekirdek uygulama şeması uygulandı. Kimlik doğrulama Supabase Auth tarafından yönetilir; API, Supabase JWKS üzerinden ES256 JWT doğrular. Cloudflare R2'de `websachat-media` bucket'ı ve bucket CORS politikası oluşturuldu, ancak medya presigned upload endpoint'i henüz yok.

## Mevcut uçlar

| Yöntem | Yol | Erişim | Durum |
| --- | --- | --- | --- |
| `GET` | `/health` | Herkese açık | Veritabanı bağlantısını kontrol eder |
| `GET` | `/v1/feed` | Herkese açık | Yalnızca yayımlanmış ve herkese açık gönderileri döndürür; `limit` en fazla 50 |
| `GET` | `/v1/profiles/{handle}` | Herkese açık | Profil getirir |
| `GET` | `/v1/profiles/me` | Bearer token | Oturum sahibinin profilini getirir |
| `PUT` | `/v1/profiles/me` | Bearer token | Profil oluşturur veya günceller |
| `POST` | `/v1/posts` | Bearer token | Metin gönderisi oluşturur; medya henüz yok |

Korumalı uçlar `Authorization: Bearer <supabase-access-token>` bekler. Profil kimliği istemciden alınmaz; doğrulanmış JWT `sub` değerinden türetilir. Feed şu an cursor pagination içermiyor; yalnızca limit uygular.

## Yapı

```text
Cargo.toml
.env.example
migrations/
  0001_core_schema.sql
src/
  auth.rs
  config.rs
  error.rs
  handlers.rs
  main.rs
```

`0001_core_schema.sql` profil, medya, gönderi, yorum, beğeni, kaydetme ve takip tablolarını oluşturur. `profiles.id` Supabase Auth kullanıcı UUID'sidir; iki veritabanı arasında foreign key yoktur.

Şema Neon `production` branch'ine uygulandı ve tablolar/kısıtlar doğrulandı. SQLx migration runner geçmişi henüz kurulmadı; mevcut şemayı bozmadan migration yöntemi belirlenecek. Migration dosyasını körlemesine yeniden çalıştırma.

## Çalıştırma

```bash
cd services/api
cp .env.example .env
# .env içindeki DATABASE_URL ve SUPABASE_URL değerlerini doldur
cargo run
```

Doğrulama:

```bash
cd services/api
cargo test
cargo fmt --check
```

Bu ortamda `cargo test` 3 test geçti; bunlar kullanıcı adı doğrulaması ve router çakışma kontrolüdür. Yerel API canlı Neon'e bağlanarak health ve feed istekleri doğrulandı. Supabase auth kullanıcısı olmadığı için gerçek JWT ile korumalı uç testi yapılmadı.

## Henüz olmayanlar

- Supabase Auth mobil giriş/çıkış akışı ve token yenileme entegrasyonu.
- R2 presigned upload ve medya doğrulama.
- Yorum, beğeni, takip ve mesajlaşma endpoint'leri.
- Feed cursor pagination, Redis rate limit, moderasyon ve WebSocket.
- Production deployment; bu ortamda API host'u seçilmedi.

Sırlar repoya yazılmaz. Neon bağlantısı `DATABASE_URL`, Supabase URL'si ve JWT ayarları yalnızca çalışma ortamında tutulacak. R2 erişim anahtarları da sunucu ortamında tutulmalı ve hiçbir zaman mobil uygulamaya verilmemelidir.
