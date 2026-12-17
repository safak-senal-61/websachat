# Altyapı Bağlantıları

Bu belge bağlı altyapı servislerinin rolünü ve mevcut sınırları kaydeder. Bağlantı dizesi, parola, özel anahtar veya servis rolü anahtarı burada tutulmaz.

## Servis sorumlulukları

| Servis | Kaynak | Rol | Durum |
| --- | --- | --- | --- |
| Neon | `fragrant-sea-20192693`, `production` branch, `aws-eu-central-1`, PostgreSQL 18 | Uygulama verisinin birincil PostgreSQL veritabanı | Çekirdek şema uygulandı |
| Supabase | `ryyjcevrlossytntfajk`, `eu-central-1`, PostgreSQL 17 | Kimlik doğrulama sağlayıcısı; parola, e-posta/telefon doğrulama ve oturum yönetimi | Yerleşik auth şeması mevcut; API JWKS/JWT doğrulaması kodlandı; mobil giriş akışı henüz yok |
| Cloudflare | Hesap `71c7e2624f6066f7f357a0006c88120b` | CDN, R2 medya ve RealtimeKit | R2 etkin; `websachat-media` bucket'ı `EEUR` konumunda; Workers/Pages/zone yok; abonelik yalnızca `R2 Paid` |

## Veri sahipliği

- Supabase Auth, kullanıcı kimliğinin ve oturumların tek kaynağıdır.
- Neon'daki `profiles.id`, Supabase Auth kullanıcı UUID'si ile aynı değeri taşır. İki veritabanı arasında foreign key kurulmaz; bu yüzden kimlik doğrulama katmanı JWT içindeki `sub` değerini doğrulamadan profil işlemi yapılmamalıdır.
- Neon uygulama verisinin tek kaynağıdır: profil, medya üst verisi, gönderi, yorum, beğeni, kaydetme ve takip.
- Supabase veritabanına uygulama tablosu eklenmedi; yalnızca yerleşik auth şeması mevcut.

## Uygulanan Neon şeması

`services/api/migrations/0001_core_schema.sql` aşağıdaki tabloları oluşturur:

- `profiles`
- `media_assets`
- `posts`
- `post_media`
- `comments`
- `post_likes`
- `post_saves`
- `follows`

Şema boş `public` alanına tek transaction içinde uygulandı. Yabancı anahtarlar, benzersizlik ve temel içerik kısıtları veritabanı tarafında doğrulandı. Tablolara doğrudan dış yazma açılmadı; yazma işlemleri API üzerinden yapılacak.

## Güvenlik sınırları

- Mobil uygulama yalnızca Supabase'in yayımlanabilir anahtarını kullanacak; veritabanı bağlantısı ve servis rolü anahtarı istemciye verilmeyecek.
- Rust API, Supabase JWT'sini JWKS üzerinden doğrular. `profiles.id` yalnızca doğrulanmış `sub` değerinden alınır.
- Neon bağlantı dizesi yalnızca API çalışma ortamında `DATABASE_URL` olarak bulunacak; repoya veya mobil uygulamaya yazılmayacak.
- R2 erişim anahtarları yalnızca API ortamında tutulacak; yükleme istemciye presigned URL ile verilecek.
- Supabase publishable anahtarı istemci için tasarlanmıştır; service role anahtarı asla mobil uygulamada kullanılmayacak.

## Cloudflare durumu

Hesap durumu 17 Aralık 2026'da Cloudflare API üzerinden doğrulandı: `websachat-media` bucket'ı `EEUR`/Standard olarak duruyor, public erişim (r2.dev) kapalı, özel alan adı yok. Worker script, Pages projesi, zone ve `workers.dev` alt alan adı bulunmuyor; aboneliklerde yalnızca `R2 Paid` görünüyor, Workers Paid yok.

Medya API'si (presigned yükleme/indirme, `media_assets` kaydı, sahiplik kontrolü) kodlandı ve birim testleri CI'da geçiyor. Canlı R2 çağrısı ve deployment yapılmadı; adımlar `docs/DEPLOYMENT.md` içinde.

## Bilinen altyapı sınırları

- Rust API'nin ilk dilimi yazıldı ve derlendi; health, feed, profil ve metin gönderisi uçları var. Yerel API canlı Neon'e bağlanarak health ve feed istekleri doğrulandı; production deployment yok.
- Redis yönetilen bir servis olarak bağlı değil.
- R2 bucket'ı hazır; medya API'si kodlandı, canlı R2 doğrulaması erişim anahtarı eklenince yapılacak.
- Workers Paid aboneliği yok ve gerekmiyor: API, Workers Free üzerinde Rust/WASM olarak çalışıyor (`websachat-api.websachat.workers.dev`). Ayrıntı: `docs/WORKERS_MIGRATION.md`.
- Supabase Auth ile gerçek token kullanılarak Worker üzerinde uçtan uca test edildi (test kullanıcısı silindi).
- Supabase Auth ile mobil giriş akışı yok; API tarafında JWKS/JWT doğrulaması kodlandı ancak projede auth kullanıcısı olmadığı için gerçek token ile uçtan uca test edilmedi.
- Neon şeması SQLx migration geçmişiyle işaretlenmedi; migration runner eklenirken mevcut şemayı bozmadan uygulama yöntemi netleştirilecek. Şema dosyası kaynak kabul edilerek ilerlenmeli, körlemesine yeniden çalıştırılmamalı.
