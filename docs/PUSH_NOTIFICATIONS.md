# Push bildirimleri (OneSignal REST API)

`services/workers-api` içindeki `push.rs`, OneSignal REST API'sini
(`POST https://api.onesignal.com/notifications`) doğrudan çağırır. SDK veya ek
bağımlılık yoktur; istek Worker'ın kendi `fetch`'i ile gider.

## Mimari: veritabanı olayları → kuyruk → OneSignal

Uygulama sosyal olayları `app_rpc` üzerinden SQL fonksiyonlarıyla işliyor ve
mesajları `app_rpc('dm_send')` ile gönderiyor. Bu yüzden bildirimler HTTP
uçlarında değil, veritabanı satırlarında yakalanır:

| Kaynak | Tetikleyici | Bildirim |
|---|---|---|
| `notifications` tablosu | `push_outbox_notification` | takip, beğeni, yorum, arkadaşlık isteği/kabulü, hediye |
| `messages` tablosu | `push_outbox_message` | sohbetin diğer üyelerine "yeni mesaj" |

Tetikleyiciler satırları `push_outbox` kuyruğuna kopyalar. Worker, `app_rpc`
yanıtından ve `POST /v1/conversations/{id}/messages` işleminden sonra kuyruğu
boşaltır: aynı başlık ve gövdeyi paylaşan alıcılar tek OneSignal isteğinde
toplanır, `external_id` olarak Supabase kullanıcı kimliği kullanılır.

## Davranış ve sınırlar

- En fazla 10 bildirim tek istekte boşaltılır; aynı isolate'te iki boşaltma
  arası en az 5 saniyedir (Neon sorgu bütçesini korur).
- En iyi çaba: OneSignal hata dönerse satır yine işaretlenir, böylece eski bir
  bildirim yeni bildirimleri sonsuza kadar engellemez. Gönderilemeyen bildirim
  kaybolur, mesaj/aksiyon isteği bozulmaz.
- Mesaj metni bildirime konmaz; yalnızca "<gönderen> yeni bir mesaj gönderdi."
  gider. Mesaj gövdeleri veritabanında şifreli kalır.
- Kuyruk tablosu ve tetikleyiciler ilk kullanımda `push.rs` içindeki DDL ile
  oluşturulur. Oluşturma başarısız olursa yalnızca `push outbox setup failed`
  uyarısı loglanır; uygulamanın diğer uçları çalışmaya devam eder. Bu nesneler
  `services/api/migrations` zincirine eklenmedi; kalıcı hale getirmek
  istendiğinde ayrı bir migration olarak taşınabilir.
- Aynı olay iki kaynaktan gelebilir (ör. sohbete gönderilen hediye hem `gift`
  hem `message` satırı üretir); bu durumda iki bildirim gidebilir.
- Web push / tarayıcı bildirimi kapsam dışı; yalnızca mobil uygulama hedeflenir.

## Gerekli ayarlar

| Ad | Tür | Açıklama |
|---|---|---|
| `ONESIGNAL_APP_ID` | var (gizli değil) | `wrangler.jsonc` içindeki `vars` bloğunda |
| `ONESIGNAL_REST_API_KEY` | secret | OneSignal Settings > Keys & IDs, App API key |
| `ONESIGNAL_API_URL` | opsiyonel var | Varsayılan `https://api.onesignal.com/notifications` |

`ONESIGNAL_APP_ID` veya `ONESIGNAL_REST_API_KEY` boşsa push tamamen devre dışı
kalır; tetikleyiciler yine satır yazar ama Worker kuyruğu boşaltmaz.

Secret ekleme:

```bash
cd services/workers-api
npx wrangler secret put ONESIGNAL_REST_API_KEY
```

veya Cloudflare panelinde **Workers & Pages > websachat-api > Settings >
Variables and Secrets > Add > Secret**.

## Mobil uygulama tarafı

Sunucu kullanıcıyı OneSignal `external_id` ile hedefler; bu değer Supabase
kullanıcı kimliğidir. `main` dalında OneSignal SDK'sı yok; `onesignal-integration`
dalında `OneSignal.login(session.userId)` şeklinde hazır duruyor. O kod
birleşmezse cihaz kaydı oluşmaz ve bildirim kimseye ulaşmaz.

## Test

1. OneSignal panelinden **Test Users** segmentine test bildirimi gönder.
2. İki hesapla takip/beğeni/mesaj üret; diğer hesabın cihazına bildirim düşmeli.
3. Worker loglarında `push notification failed` veya `push outbox setup failed`
   satırı varsa hata nedeni oradadır; anahtar loglanmaz.
4. Kuyruk kontrolü (Neon SQL): `select kind, count(*) from push_outbox
   where sent_at is null group by kind;`

## Kapsam dışı

- `services/api` (Axum) hedefi bu değişiklikte push göndermiyor.
- Uygulama içi bildirim merkezi ekranı ve okundu durumu bu değişiklikte
  düzenlenmedi; `notifications` tablosundaki veri hazır.
- Arama bildirimleri (gelen arama / cevapsız arama) henüz bağlı değil.
