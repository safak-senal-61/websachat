# Push bildirimleri (OneSignal REST API)

`services/workers-api` içindeki `push.rs`, OneSignal REST API'sini
(`POST https://api.onesignal.com/notifications`) doğrudan çağırır. SDK veya ek
bağımlılık yoktur; istek Worker'ın kendi `fetch`'i ile gider.

## Ne zaman bildirim gider

- Bir sohbete mesaj gönderildiğinde (`POST /v1/conversations/{id}/messages`),
  o sohbetin diğer üyelerine "Yeni mesaj" bildirimi gönderilir.
- Bildirim en iyi çaba esaslıdır: OneSignal hata dönerse mesaj gönderimi yine
  `201` döner, hata yalnızca loglanır.
- Gizlilik: bildirimde mesaj metni yer almaz, yalnızca
  "<gönderen> yeni bir mesaj gönderdi." yazısı gider. Mesaj gövdeleri zaten
  veritabanında şifreli tutulur.

## Gerekli ayarlar

| Ad | Tür | Açıklama |
|---|---|---|
| `ONESIGNAL_APP_ID` | var (gizli değil) | OneSignal panelinde Settings > Keys & IDs |
| `ONESIGNAL_REST_API_KEY` | secret | Aynı ekrandaki App API key; `Authorization: Key <anahtar>` olarak kullanılır |
| `ONESIGNAL_API_URL` | opsiyonel var | Varsayılan `https://api.onesignal.com/notifications` |

`ONESIGNAL_APP_ID` veya `ONESIGNAL_REST_API_KEY` boşsa push tamamen devre dışı
kalır; Worker'ın geri kalanı aynı çalışır.

### App ID

`services/workers-api/wrangler.jsonc` içindeki `vars` bloğuna eklenebilir
(gizli bilgi değildir) ya da Cloudflare panelinden değişken olarak tanımlanır.

### REST API anahtarı (secret)

Anahtar düz metin olarak repoya yazılmaz. İki yol var:

```bash
# Repo kökünde, wrangler oturumu açıkken:
cd services/workers-api
npx wrangler secret put ONESIGNAL_REST_API_KEY
```

veya Cloudflare panelinde **Workers & Pages > websachat-api > Settings >
Variables and Secrets > Add > Secret** ile `ONESIGNAL_REST_API_KEY` eklenir.

Secret eklendikten sonra yeni bir deploy gerekmez; Worker bir sonraki istekte
değeri okur.

## Mobil uygulama tarafı

Sunucu, kullanıcıyı OneSignal `external_id` ile hedefler ve bu değer Supabase
kullanıcı kimliğidir (`auth.users.id`). Bu eşleşme olmadan bildirim kimseye
ulaşmaz; uygulamanın OneSignal SDK'sı ile oturum açması gerekir.

`apps/mobile/pubspec.yaml`:

```yaml
dependencies:
  onesignal_flutter: ^5.3.0
```

Uygulama açılışında (Supabase oturumu kurulduktan sonra):

```dart
import 'package:onesignal_flutter/onesignal_flutter.dart';

Future<void> initPush(String supabaseUserId) async {
  OneSignal.initialize('ONESIGNAL_APP_ID');
  // Sunucu bu kimliği external_id olarak hedefliyor.
  await OneSignal.login(supabaseUserId);
  await OneSignal.Notifications.requestPermission(true);
}

// Oturum kapanırken:
// OneSignal.logout();
```

Android tarafında OneSignal için `google-services.json` ve FCM yapılandırması,
iOS tarafında APNs anahtarı OneSignal panelinde tanımlanmalıdır. Bu adımlar
uygulama derlemesi gerektirdiği için bu değişiklikte uygulanmadı.

## Test

1. OneSignal panelinde **Test Users** segmentine test bildirimi göndererek
   uygulamanın cihaza ulaştığını doğrula.
2. `ONESIGNAL_APP_ID` ve secret tanımlıyken iki hesapla bir sohbette mesaj
   gönder; diğer hesabın cihazına "Yeni mesaj" bildirimi düşmeli.
3. Worker loglarında `push notification failed` satırı varsa OneSignal yanıt
   kodu ve kısa hata metni oradadır; anahtar loglanmaz.

## Kapsam dışı

- `services/api` (Axum) hedefi bu değişiklikte push göndermiyor; yalnızca
  Cloudflare Workers hedefi güncellendi.
- Arama, takip ve beğeni bildirimleri henüz bağlı değil. Aynı `PushConfig`
  üzerinden eklenebilir.
