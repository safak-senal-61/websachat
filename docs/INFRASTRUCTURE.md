# Altyapı Bağlantıları

Bu belge bağlı altyapı servislerinin rolünü ve mevcut sınırları kaydeder. Bağlantı dizesi, parola, özel anahtar veya servis rolü anahtarı burada tutulmaz.

## Servis sorumlulukları

| Servis | Kaynak | Rol | Durum |
| --- | --- | --- | --- |
| Neon | `fragrant-sea-20192693`, `production` branch, `aws-eu-central-1`, PostgreSQL 18 | Uygulama verisinin birincil PostgreSQL veritabanı | Çekirdek şema uygulandı |
| Supabase | `ryyjcevrlossytntfajk`, `eu-central-1`, PostgreSQL 17 | Kimlik doğrulama sağlayıcısı; parola, e-posta/telefon doğrulama ve oturum yönetimi | Yerleşik auth şeması mevcut; yapılandırma ve mobil/API entegrasyonu henüz doğrulanmadı |
| Cloudflare | Hesap `71c7e2624f6066f7f357a0006c88120b` | İleride CDN, R2 medya ve RealtimeKit | Hesap erişimi var; R2 etkin değil |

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

Şema boş `public` alanına tek transaction içinde uygulandı. Yabancı anahtarlar, benzersizlik ve temel içerik kısıtları veritabanı tarafında doğrulandı. Uygulama seviyesinde kimlik doğrulama ve yetkilendirme henüz olmadığı için tablolara dışarıdan yazma açılmadı.

## Güvenlik sınırları

- Mobil uygulama yalnızca Supabase'in yayımlanabilir anahtarını kullanacak; veritabanı bağlantısı ve servis rolü anahtarı istemciye verilmeyecek.
- Rust API, Supabase JWT'sini JWKS üzerinden doğrulayacak. `profiles.id` yalnızca doğrulanmış `sub` değerinden alınacak.
- Neon bağlantı dizesi yalnızca API çalışma ortamında `DATABASE_URL` olarak bulunacak; repoya veya mobil uygulamaya yazılmayacak.
- R2 erişim anahtarları yalnızca API ortamında tutulacak; yükleme istemciye presigned URL ile verilecek.
- Supabase publishable anahtarı istemci için tasarlanmıştır; service role anahtarı asla mobil uygulamada kullanılmayacak.

## Cloudflare durumu

Cloudflare hesabında Workers, Pages veya D1 kaynağı yok. R2 buckets isteği `R2 is not enabled` hatası döndürdü; R2'nin Cloudflare panelinden etkinleştirilmesi ve gerekli ödeme/hesap ayarının kullanıcı tarafından onaylanması gerekiyor. Bu nedenle medya yükleme henüz gerçek R2'ye bağlanmadı ve mevcut feed görselleri yerel önizleme olarak kalıyor.

## Bilinen altyapı sınırları

- Rust API servisi henüz yazılmadı; `services/api` içinde yalnızca migration var.
- Redis yönetilen bir servis olarak bağlı değil.
- Cloudflare R2 etkin değil; presigned yükleme ve CDN yapılandırması yapılamaz.
- Supabase Auth ile mobil giriş akışı ve API JWT doğrulaması henüz uygulanmadı.
- Neon şeması SQLx migration geçmişiyle işaretlenmedi; ilk Rust servisi eklenirken migration uygulama yöntemi netleştirilecek. Şema dosyası kaynak kabul edilerek ilerlenmeli, körlemesine yeniden çalıştırılmamalı.
