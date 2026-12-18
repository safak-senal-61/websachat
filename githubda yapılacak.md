# Figma ekranları ve GitHub yapılacaklar listesi

Figma dosyası: https://www.figma.com/design/iLSNvuqSu6f3r2px2Sf5Db/Untitled
Son alınan tasarım görüntüsünde 6 satır x 5 sütun halinde yaklaşık 30 mobil ekran bulunuyor. Figma katman metadata erişimi limit nedeniyle alınamadığı için adlar, ekrandaki başlıklar ve akışlara göre aşağıdaki şekilde sınıflandırıldı.

## Tespit edilen 30 ekran

| # | Ekran | Durum | Mobil rota / iş |
|---:|---|---|---|
| 1 | Yankı açılış / logo | mevcut | /onboarding görsel güncellemesi |
| 2 | E-posta ile giriş | mevcut | /login |
| 3 | Hesap oluşturma | mevcut | /register |
| 4 | İlgi alanları seçimi | yeni | onboarding adımı ve profil API |
| 5 | Profil oluşturma | mevcut | /profile + PUT /v1/profiles/me |
| 6 | Ana akış | mevcut | /feed |
| 7 | Akış gönderisi ayrıntısı | yeni | gönderi ayrıntı rotası |
| 8 | Gönderi oluşturma | mevcut | /create + medya uçları |
| 9 | Keşfet | mevcut | /explore |
| 10 | Keşfet kategori/arama | yeni | arama ve kategori filtresi |
| 11 | Popüler sesler | yeni | ses içerik sorgusu |
| 12 | Ses içeriği ayrıntısı | yeni | içerik ve yorum akışı |
| 13 | Kullanıcı profili | mevcut | /profile ve profil lookup |
| 14 | Profil gönderileri | güncellenecek | profil feed sorgusu |
| 15 | Takipçiler | yeni | takipçi listesi |
| 16 | Takip edilenler | yeni | takip edilen listesi |
| 17 | Mesaj kutusu | mevcut | /messages |
| 18 | Sohbet ayrıntısı | mevcut | /messages/:id |
| 19 | Yeni sohbet / kullanıcı seçimi | yeni | conversation oluşturma uç noktası |
| 20 | Sesli arama listesi | mevcut | /calls |
| 21 | Canlı oda | mevcut | /room |
| 22 | Oda katılımcıları | güncellenecek | presence ve oda üyeleri |
| 23 | Hediye seçimi | yeni | hediye kataloğu ve gönderim |
| 24 | Hediye gönderim onayı | yeni | bakiye düşümü ve işlem kaydı |
| 25 | Arama/görüşme geçmişi | yeni | call history sorgusu |
| 26 | Profil düzenleme | güncellenecek | /profile + profil PUT |
| 27 | Bildirimler | yeni | bildirim listesi ve okundu durumu |
| 28 | Ayarlar | yeni | hesap, görünüm ve bildirim tercihleri |
| 29 | Cüzdan/kazanç | yeni | bakiye ve işlem geçmişi |
| 30 | Yardım/güvenlik/çıkış | yeni | hesap ve güvenlik işlemleri |

## Bu committe eklenen backend sözleşmesi

Mesajlaşma ekranlarının canlı backend'e bağlanması için 0003_messaging.sql migration'ı ve iki Rust API hedefinde aynı uçlar eklendi:

| Method | Uç | Açıklama |
|---|---|---|
| GET | /v1/conversations | Kullanıcının üye olduğu sohbetleri ve son 200 mesajı döndürür |
| GET | /v1/conversations/{id} | Üyelik kontrolüyle sohbet ayrıntısını döndürür |
| POST | /v1/conversations/{id}/messages | {"text":"..."} ile mesaj gönderir |
| POST | /v1/conversations/{id}/read | Kullanıcının okuma zamanını günceller |

Mesaj uçları Supabase bearer token ister. Sohbet oluşturma ekranı için sonraki adım POST /v1/conversations ve kullanıcı arama uçlarının eklenmesidir.

## Sonraki backend işleri

- follows için takip et/bırak, takipçi ve takip edilen listesi uçları.
- notifications tablosu ve bildirim listesi/okundu uçları.
- Arama için profil ve içerik sorgusu; sayfalama ve rate limit.
- Hediye kataloğu, cüzdan bakiyesi ve atomik hediye işlemi tabloları.
- Kullanıcı profilindeki gönderiler için /v1/profiles/{handle}/posts.
- Çağrı geçmişi ve oda katılımcıları için mevcut call_sessions verisinin okunabilir uçları.
- Gerçek zamanlı mesaj/presence olaylarının /v1/realtime hub'ına bağlanması.

## Mobil entegrasyon işleri

- MESSAGING_BACKEND_ENABLED=true verildikten sonra mesaj ekranını staging API ile doğrula.
- Yeni ilgi alanı, bildirim, cüzdan ve hediye ekranları için route ve Riverpod repository ekle.
- Feed/profil/keşfet ekranlarında loading, empty ve hata durumlarını tasarım ile eşleştir.
- Medya upload tamamlandıktan sonra gönderi oluşturma akışını uçtan uca test et.
- Android ve iOS ikon/splash güncellemelerini gerçek cihazda kontrol et.

## Ortam ve GitHub ayarları

- Cloudflare Worker secret'ları: DATABASE_URL, SUPABASE_URL, SUPABASE_JWT_ISSUER, SUPABASE_JWT_AUDIENCE.
- R2 gerekiyorsa MEDIA_BUCKET, R2_ACCOUNT_ID, R2_ACCESS_KEY_ID, R2_SECRET_ACCESS_KEY.
- Figma tasarımındaki çağrı akışı için kullanılan sağlayıcı secret'ları sadece GitHub Actions/Cloudflare secret olarak eklenmeli.
- SUPABASE_PUBLISHABLE_KEY ve API host değerleri mobil build secret'larında tutulmalı; service-role anahtarı mobil uygulamaya konulmamalı.
- Migration'lar Neon veritabanında sırasıyla 0001, 0002, 0003 olarak çalıştırılmalı.

## Doğrulama

- Rust: cargo check --manifest-path services/api/Cargo.toml ve Worker için CI wasm build.
- Flutter: flutter analyze ve flutter test.
- GitHub Actions'ta migration kontrolü, Rust check ve Flutter test adımları zorunlu hale getirilmeli.

