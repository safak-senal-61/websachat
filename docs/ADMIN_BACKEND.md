# Yönetim paneli arka ucu

Panel verisi Cloudflare D1 (`websachat-admin`) üzerinde tutulur; uçlar Pages Functions olarak `site/functions` altındadır.

## Erişim
- `/admin*` ve `/v1/admin*` Cloudflare Access ile korunur (uygulama: "Websachat Yönetim"). İzinli e-postalar Access politikasından yönetilir.
- `/v1/admin/*` ayrıca sunucuda Access JWT'si (imza, aud, iss, exp) doğrulanır. Ortam değişkenleri: `ACCESS_TEAM`, `ACCESS_AUD`.

## Panele veri besleme (`/v1/ingest/*`)
`Authorization: Bearer <INGEST_SECRET>` gerekir (Pages gizli değişkeni; kopyası GitHub secret `ADMIN_INGEST_SECRET`).

| Uç | Gövde |
|---|---|
| `POST /v1/ingest/members` | `{ id, name, handle, email, status, role, joined, lastSeen, country, device, reports, posts, rooms }` (nesne veya dizi) |
| `POST /v1/ingest/reports` | `{ id, type, target, reason, severity, reporter, excerpt, status }` |
| `POST /v1/ingest/rooms` | `{ id, name, host, category, listeners, speakers, duration, status, reports }` |
| `POST /v1/ingest/transactions` | `{ id, user, type, amount, status }` |
| `POST /v1/ingest/stats` | `{ id: "YYYY-MM-DD", dau, signups, revenue, messages }` |
| `POST /v1/ingest/agora` | `{ memberId, seconds, quality? }` (oturum bitişi başına) |

## Herkese açık
- `GET /v1/flags` özellik bayrakları, `GET /v1/announcements` duyurular.

## Şema
`site/functions/schema.sql`
