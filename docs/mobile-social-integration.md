# Mobil sosyal ekranlar ve bağlantı ayarları

Varsayılan olarak yeni sosyal ekranlar yerel önizleme modundadır. Gönderi,
profil ve örnek sohbetler SharedPreferences içinde hesap kimliğine göre ayrı
saklanır. Mesajların karşı tarafa iletildiği iddia edilmez. Önizleme verileri
sunucuya otomatik aktarılmaz. Mevcut kimlik doğrulama ve görüşme akışı korunur.

## Mevcut sunucuya hazır istemci adaptörleri

`ApiFeedRepository` ve `ApiSocialRepository`, `services/core/src/dto.rs` ile
aynı sözleşmeyi kullanır:

| İşlem | Uç | Yanıt |
|---|---|---|
| Akış | GET /v1/feed | FeedPostDto[] |
| Profil | GET /v1/profiles/me | ProfileDto |
| Profil kaydet | PUT /v1/profiles/me | ProfileDto |
| Gönderi oluştur | POST /v1/posts | PostDto |

Gönderi JSON: `{"caption":"Merhaba dünya","visibility":"public"}`.
Profil JSON: `{"handle":"omer","display_name":"Ömer Şener","bio":"İstanbul"}`.
HTTP istemcisi mevcut Supabase oturumunu ve token yenileme mekanizmasını kullanır.
İstek ve yanıt gövdeleri UTF-8 olarak işlenir. Servisin döndürmediği medya
URL'leri veya yorumlar üretilmez. Medya yükleme ekranı bu değişikliğin kapsamında değildir.

Bağlantılar hazır olduğunda yerel bir JSON dosyasında aşağıdaki değerleri verip
`flutter run --dart-define-from-file=<yerel-dosya.json>` kullanın:

```json
{
  "SOCIAL_BACKEND_ENABLED": "true",
  "API_BASE_URL": "https://YOUR_API_HOST",
  "SUPABASE_URL": "https://YOUR_PROJECT.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "YOUR_PUBLISHABLE_KEY",
  "MESSAGING_BACKEND_ENABLED": "false"
}
```

Service-role anahtarı kullanmayın. Anahtarları Git'e eklemeyin.
Mevcut ApiConfig varsayılanları önceki auth/calls davranışını korumak için
bırakılmıştır; yeni sosyal API adaptörleri yukarıdaki bayrak açılmadan çağrılmaz.
Giriş yapıp profil oluşturduktan sonra akış/gönderi işlemlerini doğrulayın.

## Mesajlaşma sözleşmesi: sunucu uygulaması bekleniyor

Depodaki sunucuda özel mesaj uçları henüz yoktur. `ApiMessagesRepository`
gelecekteki şu sözleşme için hazırlanmıştır. Yalnız uçları uyguladıktan sonra
`MESSAGING_BACKEND_ENABLED=true` verin; sosyal backend bayrağı da açık olmalıdır.

- GET /v1/conversations → Conversation[]
- GET /v1/conversations/{id} → Conversation
- POST /v1/conversations/{id}/messages, `{"text":"Merhaba"}` → JSON object
- POST /v1/conversations/{id}/read → JSON object veya 204

Conversation: `{"id":"uuid","name":"Görünen ad","unread_count":1,"messages":[{"id":"uuid","text":"Merhaba","is_mine":false}]}`.

Sunucunun üyelik/erişim denetimleri, sayfalama, idempotency ve gerçek zamanlı
mesaj olayları ayrıca uygulanmalıdır. Şimdiki istemci yenileme, sohbet açma ve
mesaj gönderme sonrasında listeyi günceller. Canlı push bildirimleri kurulmaz.
Akışın beğeni/kaydet/yorum işlemleri önceki yerel önizleme davranışını sürdürür;
sunucuda ilgili uçlar henüz bulunmadığından bu işlemler uzaktan kalıcı değildir.

## Navigasyon ve doğrulama

`/feed` korunur, `/home` ona yönlenir. `/explore`, `/messages`, `/profile`
StatefulShellRoute dallarıdır. Kaydırma konumu ve widget durumları korunur.
`/create`, `/messages/:id`, `/calls`, `/room` kök rotalardır; alt menü görünmez.
Oluştur ayrı bir sekme değildir; ortadaki eylem tek gönderi ekranını açar.
Ana sayfa dışındaki sekmelerde Android geri ana sayfaya döner; kök ekranlarda
önceki rota açılır. `websachat://app/explore` gibi mevcut şema bağlantıları kullanılabilir.

Cam yüzey küçük menü alanıyla sınırlıdır. Hareket azaltma ve yüksek kontrast
tercihleri paket tarafından uygulanır. Düşük donanım için `LOW_EFFECTS=true`
bulanıklığı kapatır. Kaydırırken menü sabit kalır; tüm eylemler erişilebilirdir.

Windows PowerShell'de dosya yazarken UTF-8 kullanın; Python'a boru ile metin
aktarırken `$OutputEncoding = [System.Text.UTF8Encoding]::new($false)` gerekir.
`flutter analyze`, `flutter test` ve Android cihaz doğrulamasını çalıştırın.
