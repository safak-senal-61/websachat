# Websachat Mimari Planı

## Kapsam ve mevcut durum

Depo boş bir GitHub deposu olarak başladı; korunacak mevcut özellik yok. İlk kilometre taşı tasarım sistemi, uygulama kabuğu ve çalışan bir feed önizlemesidir. Neon üzerinde çekirdek PostgreSQL şeması, Supabase Auth projesi ve Cloudflare R2 medya bucket'ı mevcut. Rust API'nin ilk dilimi health, feed, profil ve metin gönderisi uçlarıyla derlendi; production deployment, mobil auth entegrasyonu, medya yükleme, gerçek zamanlı mesajlaşma ve arama henüz yok. Altyapı sorumlulukları `docs/INFRASTRUCTURE.md` içinde.

Bu depo bir monorepo:

```text
apps/mobile/       Flutter uygulaması
services/api/      Rust API ve PostgreSQL migration'ları (servis planlandı)
docs/              Mimari, tasarım ve yol haritası
```

## Mobil mimari

Feature-first Clean Architecture kullanılır. Her özellik kendi `data`, `domain` ve `presentation` katmanına sahiptir. İlk dilimde yalnızca gerçekten kullanılan katmanlar açılır; boş klasör üretilmez.

```text
lib/
  app.dart
  main.dart
  core/
    routing/
    theme/
    widgets/
  features/
    feed/
      data/
      domain/
      presentation/
    onboarding/
      presentation/
  shared/
```

### Kararlar

- **Durum yönetimi:** Riverpod 3. Test edilebilir, derleme zamanı güvenli sağlayıcılar.
- **Navigasyon:** GoRouter. Derin bağlantı ve bildirim yönlendirmesi için tek kaynak.
- **Tema:** `ThemeData` + `ThemeExtension`. Renkler ekranlarda sabitlenmez.
- **Kalıcılık:** Şimdilik yalnızca tema ve onboarding tercihi `shared_preferences` ile. Token gibi hassas veriler ileride `flutter_secure_storage` ile saklanacak.
- **Ağ:** İlk dilimde gerçek API olmadığı için Dio eklenmedi. Backend sözleşmesi hazır olduğunda Dio tabanlı `ApiClient`, interceptor ve hata eşleme katmanı eklenecek.
- **Modeller:** İlk dilimde elle yazılmış değişmez modeller. API modellemesi başladığında `freezed` + `json_serializable` kullanılacak; şimdi kullanılmayan kod üretimi eklenmiyor.
- **Bağımlılık ilkesi:** Yalnızca kullanılan paket eklenir. Her paket için gerekçe README'de tutulur.

### Veri akışı

`Widget → Controller/Provider → Repository → Veri kaynağı`

İlk feed verisi `InMemoryFeedRepository` üzerinden gelir ve açıkça önizleme verisi olarak işaretlenir. Widget'lar repository'yi doğrudan çağırmaz. Gerçek API geldiğinde yalnızca veri kaynağı ve repository bağlanır; sunum katmanı korunur.

## Backend mimarisi (planlanan)

- Rust, Axum, Tokio.
- PostgreSQL + SQLx; uygulama verisi Neon üzerinde, derleme zamanı doğrulama yerine kontrollü runtime sorguları ve migration'lar.
- Kimlik doğrulama: Supabase Auth; parola, e-posta/telefon doğrulama ve oturum yönetimi Supabase'de. Rust API JWT'yi JWKS ile doğrular ve profil kimliğini doğrulanmış `sub` değerinden alır.
- Redis: rate limit, feed ve presence önbelleği; ileride mesajlaşma durumu.
- Cloudflare R2: presigned upload; API anahtarı istemcide tutulmaz.
- WebSocket: mesajlaşma, yazıyor göstergesi, okundu ve bildirim olayları.
- FCM: cihaz token'ları ve push.
- Sentry: API ve mobil hata takibi.

### Modüller

`auth`, `users`, `profiles`, `posts`, `media`, `feed`, `stories`, `reels`, `comments`, `likes`, `follows`, `messaging`, `notifications`, `calls`, `reports`, `moderation`.

### Güvenlik sınırları

- Erişim ve refresh token'ları Supabase Auth tarafından üretilir; mobil uygulama bunları secure storage'da tutar ve API'ye erişim token'ı gönderir.
- Rust API her korumalı istekte JWT imzasını, verenini, kitlesini ve süresini doğrular; istemcinin gönderdiği kullanıcı kimliğine güvenmez.
- Agora ve Cloudflare RealtimeKit anahtarları yalnızca sunucuda; istemci kısa ömürlü token alır.
- Medya yükleme doğrudan R2'ye presigned URL ile; içerik tipi ve boyut doğrulanır.
- Rate limit Redis üzerinden; auth, mesaj ve rapor uç noktalarında ayrı politikalar.
- Yetkilendirme her kaynak için sahiplik/üyelik kontrolü ile yapılır; yalnızca istemciye güvenilmez.
- Şikâyet ve engelleme ilişkileri feed, yorum ve mesaj sorgularında uygulanır.

## Görüntülü görüşme soyutlaması

Sağlayıcıdan bağımsız `CallProvider` arayüzü:

```text
initialize()
joinCall()
leaveCall()
muteMicrophone()
enableCamera()
switchCamera()
toggleSpeaker()
getConnectionState()
```

`AgoraCallProvider` ve `CloudflareCallProvider` bu arayüzü uygular. Backend kota ve sağlayıcı seçimini yönetir; kota azaldığında yeni görüşme alternatif sağlayıcıya yönlenir. Görüşme sırasında sağlayıcı değişimi kesintisiz aktarım garantisi vermez; kontrollü yeniden bağlanma olarak ele alınır ve kullanıcıya bildirilir.

## Medya ve video

- Reels için yalnızca görünür video oynatılır; ekran dışına çıkan controller durdurulur ve kaynakları bırakılır.
- Düşük ağda düşük çözünürlük; adaptif kalite.
- Liste görselleri boyutlandırılır, önbelleğe alınır ve `cacheWidth` ile çözülür.
- Yükleme akışı: izin → sıkıştırma → presigned URL → doğrudan R2 → API'ye medya kimliği.
- Transcoding ve thumbnail üretimi kuyruk işi olarak planlanır; API isteği içinde yapılmaz.

## Test stratejisi

- Birim: tema çözümleme, controller durum geçişleri, repository sözleşmeleri.
- Widget: onboarding, feed, tema değişimi, erişilebilirlik etiketleri, küçük ekran taşma kontrolü.
- Entegrasyon: auth, feed, mesajlaşma, medya yükleme (backend hazır olduğunda).
- API: sözleşme, yetkilendirme, rate limit, hata durumları.
- Performans: feed kaydırma, video açma/kapatma, bellek.
- Ağ kesintisi: timeout, yeniden deneme, offline durum.

Mock veri yalnızca önizleme/test bağlamında kullanılır ve üretim yapılandırmasında gerçek servislerle değiştirilir.

## Aşamalı teslim

Ayrıntılar `docs/ROADMAP.md` içinde. İlkeler: her aşama çalışır ve test edilmiş bir dilim bırakır; tamamlanmayan özellik tamamlanmış gibi gösterilmez.
