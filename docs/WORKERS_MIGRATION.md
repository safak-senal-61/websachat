# Workers (Rust + WASM) geçişi: uyumluluk raporu ve sonuçlar

## Önceki mimari

Axum 0.8 + Tokio + SQLx (TCP Postgres) + `jsonwebtoken` + `aws-sigv4` ile R2 presigned URL. Workers'ta SQLx/Tokio/TCP çalışmaz; bu nedenle HTTP katmanı, veritabanı ve JWT katmanı Workers'a uygun yeniden yazıldı, iş mantığı ortak crate'e taşındı.

## Uç noktalar (repodaki gerçek router)

| Yöntem | Yol | Kimlik | Davranış |
|---|---|---|---|
| GET | `/health` | yok | `{"status":"ok","database":"up"}`, DB yoksa 503 |
| GET | `/v1/feed?limit=` | yok | herkese açık yayınlanmış gönderiler, varsayılan 20, üst sınır 50 |
| GET | `/v1/profiles/me` | JWT | profil, yoksa 404 |
| PUT | `/v1/profiles/me` | JWT | profil oluştur/güncelle; 422 doğrulama, 409 çakışan handle |
| GET | `/v1/profiles/{handle}` | yok | genel profil, yoksa 404 |
| POST | `/v1/posts` | JWT | gönderi oluştur, 200 |
| POST | `/v1/media/upload-url` | JWT | 201, presigned PUT (600 sn) |
| POST | `/v1/media/{id}/complete` | JWT | R2'de boyut ve içerik türü doğrulanır |
| GET | `/v1/media/{id}/url` | JWT | presigned GET (300 sn) |
| DELETE | `/v1/media/{id}` | JWT | 409 gönderiye bağlıysa |

Hata gövdesi her yerde `{"error":{"code","message"}}`. Yollar, yöntemler, durum kodları, mesajlar, zaman damgası biçimi (`2026-12-17T15:53:55.556123Z`) korunmuştur. Flutter tarafında yalnızca taban URL değişir.

## Kod yapısı

- `services/core`: platformdan bağımsız doğrulama, DTO, hata sözleşmesi, SigV4 imzalama. Birim testli.
- `services/api`: Axum (yedek, Docker). Core'u kullanır.
- `services/workers-api`: Workers sürümü (`worker` 0.9, wasm-bindgen).

Değişiklikler: SQLx yerine Neon HTTP `/sql` (aynı SQL, parametreler metin olarak, `$n::uuid` dönüşümleri), `jsonwebtoken` yerine WebCrypto ES256, R2 için Worker binding (HEAD/delete) ve presigned URL (yükleme/indirme).

## Gerçek ortam test sonuçları

Dağıtılmış Worker (Workers Free), gerçek Neon, gerçek Supabase token'ı ve gerçek R2 ile `tests/smoke.sh`: 37 kontrolün tamamı geçti (sağlık, feed, JWT geçerli/süresi dolmuş/yanlış aud/iss/sahte imza, profil, gönderi, doğrulama, R2 yükleme-tamamlama-indirme-silme, CORS izinli/reddedilen/preflight, 413, güvenlik başlıkları). Test kullanıcısı ve verileri sonra silindi. Hız sınırı canlıda doğrulandı (60 istekten sonra 429).

## Free plan sınırları

- 100.000 istek/gün, istek başına 10 ms CPU, 128 MB bellek, paket 3 MB (sıkıştırılmış). Mevcut paket yaklaşık 0,6 MB.
- Her istek için Neon ve (yetkili uçlarda) JWKS çağrısı yapılır; JWKS izolat içinde önbelleğe alınır.
- Ücretli özellik açılmadı: Containers, Durable Objects, Queues, Workers Paid yok. Kota aşılırsa Free planda istekler hata döner, ücret oluşmaz.
- R2 ücretsiz katman dışında kullanıma göre ücretlenir (hesapta R2 abonelik tanımlı).

## Gerçek zamanlı özellikler (değerlendirme, uygulanmadı)

- WebSocket mesajlaşma, varlık ve bildirim: Durable Objects gerekir. Free planda yalnızca SQLite tabanlı DO kullanılabilir; günlük 100.000 DO isteği ve 13.000 GB-sn süre sınırı var, aşınca hata döner. WebSocket mesajları 20:1 oranında istek sayılır. Başlangıç için uygun, ama sürekli bağlı çok kullanıcıda süre kotası hızlı dolar.
- Görüntülü/sesli görüşme: medya Rust API'den geçmemeli. Agora (bulut) veya Cloudflare RealtimeKit; Worker yalnızca token üretir. Ücretsiz dakika kotaları sağlayıcıya göre değişir ve aşımda ücretlenir.
- Öneri: bildirim için FCM, canlı sohbet için ayrı bir onayla DO tabanlı oda.

## Eksikler

- Gerçek web CORS kaynağı verilmedi; boş bırakıldı.
- Presigned PUT, Content-Length sınırını sunucuda zorlamaz; boyut `complete` adımında doğrulanır, uyuşmazlıkta kayıt `failed` olur.
- Docker imajı bu ortamda derlenmedi; CI derler.
- Gerçek zamanlı özellikler yok.
- Flutter uygulamasıyla uçtan uca deneme yapılmadı; JSON sözleşmesi Axum ile aynı tutuldu.
