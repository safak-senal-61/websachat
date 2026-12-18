# Websachat

Websachat; Flutter mobil uygulaması, Rust tabanlı API servisleri ve ortak çekirdek crate'inden oluşan bir monorepo. Ürün hedefi; sosyal keşfet, canlı yayın, sesli odalar, görüntülü görüşme, mesajlaşma, arkadaşlık ve ekonomi özelliklerini tek platformda birleştirmek.

Bu depo şu anda production-ready bir sosyal platform değil. Çalışan bir temel, gerçek görüşme altyapısı ve genişleyen bir backend dilimi var; 148 ekranlık ürün kapsamının büyük bölümü henüz başlamadı. Ayrıntılı durum ve sıra için [docs/ROADMAP.md](docs/ROADMAP.md) okunmalı.

## Mevcut durum

| Alan | Durum | Not |
| --- | --- | --- |
| Flutter temel ve tema | Çalışıyor | Açık/koyu/sistem teması, kalıcı tercih, Manrope + Fraunces |
| Onboarding | Çalışıyor | Üç sayfalı tanıtım ve atlama |
| Giriş | Kısmi | Supabase e-posta/parola girişi ve feed yönlendirmesi var; auth gate yok |
| Kayıt / şifre sıfırlama | Kısmi | Supabase kayıt ve sıfırlama istekleri bağlı; canlı e-posta/oturum doğrulaması bekliyor |
| Feed | Kısmi | Önizleme akışı; `/v1/feed` için opt-in adapter, yerel gönderi desteği ve beğeni/kaydetme/yorum UI |
| Görüşmeler | Kısmi | Agora/RealtimeKit, sesli/görüntülü/yayın, oda kodu, gelen arama |
| Mesajlaşma / sosyal grafik | Kısmi | Yerel önizleme mesajlar/profil; mesaj backend uçları bekliyor |
| Canlı yayın / sesli odalar / eşleştirme | Yok | Roadmap'te Faz 5-6 |
| Cüzdan / VIP / hediye | Yok | Roadmap'te Faz 7 |
| Admin ve moderasyon | Yok | Roadmap'te Faz 8 |
| Android release build | Çalışıyor | GitHub Actions üzerinde APK + AAB üretiliyor |

## Çalışanlar

### Mobil

- Üç sayfalı onboarding ve atlama.
- Supabase e-posta/parola girişi, oturum saklama ve token yenileme.
- Kayıt ve şifre sıfırlama ekranları; Supabase signup ve recover çağrıları.
- Önizleme feed'i: beğeni, kaydetme, yorum listesi ve yorum ekleme.
- Ana sayfa, keşfet, oluştur, mesajlar ve profil için sekme durumunu koruyan kayan cam navigasyon.
- Gönderi oluşturma, mesajlaşma ve profil düzenleme için hesap bazlı yerel önizleme.
- Türkçe metinler ve REST gövdeleri UTF-8 işlenir.
- Tema seçimi ve cihazda kalıcılık.
- Agora ve Cloudflare RealtimeKit sağlayıcı adaptörleri.
- Sesli oda, görüntülü görüşme ve görüntülü yayın başlatma.
- Oda koduyla katılma, mikrofon/kamera kontrolü ve görüşme bitirme.
- WebSocket üzerinden gelen arama ve kullanıcı adıyla arama daveti.
- Görüşme izinleri, kota ve hata metinleri.

### Backend

Cloudflare Worker üretim yolu `services/workers-api` altında; Axum + Tokio + SQLx servisi `services/api` altında yedek hat olarak duruyor. Ortak doğrulama, DTO ve hata sözleşmeleri `services/core` içinde.

Çalışan uçlar:

- `GET /health`
- `GET /v1/feed`
- `GET /v1/profiles/me`, `PUT /v1/profiles/me`
- `GET /v1/profiles/{handle}`
- `POST /v1/posts`
- `POST /v1/media/upload-url`, `POST /v1/media/{id}/complete`, `GET /v1/media/{id}/url`, `DELETE /v1/media/{id}`
- `POST /v1/calls`, `GET /v1/calls/status`, `POST /v1/calls/{id}/token`, `POST /v1/calls/{id}/end`
- `GET /v1/realtime` WebSocket hub'ı

Supabase JWKS/JWT doğrulaması, R2 presigned medya akışı ve Agora/RealtimeKit çağrı kota muhasebesi kodlanmış durumda. Gerçek ortam smoke testleri ve route testleri mevcut; yeni özellikler için kapsam genişletilmeli.

## Henüz olmayanlar

- E-posta doğrulama, şifre yenileme sonrası ekran ve onboarding hesap adımları.
- Gerçek takip, arkadaşlık, arama ve profil sosyal grafiği API'leri.
- Mesajlaşma sunucu uçları, gerçek zamanlı teslimat ve bildirimler.
- DM, grup sohbeti, bildirimler ve FCM/APNs.
- Canlı yayın, sesli oda keşfi, rastgele eşleştirme ve grup görüntülü görüşme.
- Coin, VIP, hediye, seviye, görev ve ödeme sistemleri.
- Admin paneli, RBAC, audit log ve moderasyon.
- Production imzalama, mağaza dağıtımı ve fiziksel cihaz testleri.

## Mimari

```text
apps/mobile/          Flutter uygulaması
services/workers-api/ Cloudflare Worker üretim API'si
services/api/         Axum + SQLx yedek API'si
services/core/        Ortak doğrulama, DTO ve hata sözleşmeleri
docs/                 Mimari, tasarım, altyapı ve roadmap
```

Mobil uygulama feature-first düzen kullanır:

```text
lib/
  core/
    auth/
    config/
    network/
    routing/
    theme/
    widgets/
  features/
    auth/
    calls/
    feed/
    navigation/
    onboarding/
    realtime/
    social/
  app.dart
  main.dart
```

Görüşmelerde sağlayıcı bağımsız adaptör kullanılır: Agora ve RealtimeKit aynı `CallEngine` sözleşmesinin arkasındadır. Sağlayıcı seçimi backend çağrı yanıtından gelir; mobil uygulama sağlayıcıya özel iş kuralı taşımaz.

## Android build

GitHub Actions iş akışı `.github/workflows/flutter-build.yml` içinde:

1. Depoyu checkout eder.
2. Java 17 ve Flutter stable kurar.
3. Android SDK `platforms;android-37.0` bileşenini kurar ve lisansları kabul eder.
4. `flutter pub get` ve `flutter analyze` çalıştırır.
5. Release APK ve release AAB üretir.
6. İki dosyayı `Flutter-Android-Release` artifact'ı olarak yükler.

CI, Supabase yayımlanabilir anahtarını `SUPABASE_PUBLISHABLE_KEY` secret veya repository variable üzerinden build'e geçirir; anahtar kaynak koda yazılmaz. Anahtar yoksa build uyarı verir ve uygulama giriş/kayıt ekranında yapılandırma hatası gösterir.

Android yapılandırmasında `compileSdk = 37`, Agora için kök `compileSdkVersion = 37`, RealtimeKit için core library desugaring ve Ktor kaynaklı R8 uyarıları için proguard kuralı bulunur. Release build mevcut yapılandırmada debug anahtarıyla imzalanır; mağaza öncesi gerçek imzalama kurulmalıdır.

## Çalıştırma

Mobil:

```bash
cd apps/mobile
flutter pub get
flutter run
```

API taban adresi ve Supabase yayımlanabilir anahtarı derleme zamanında `--dart-define` ile verilir; gizli anahtar repoya yazılmaz:

```bash
flutter run \
  --dart-define=API_BASE_URL=https://websachat-api.websachat.workers.dev \
  --dart-define=SUPABASE_URL=https://ryyjcevrlossytntfajk.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=...
```

Doğrulama:

```bash
cd apps/mobile
flutter analyze
flutter test
```

Depoda 38 Flutter test tanımı var; 18 Aralık 2026 tarihinde `flutter analyze` ve `flutter test` başarıyla geçti. Android debug APK oluşturulup V2109 cihaza kuruldu; son görsel kontrol cihaz kilidi açık olmadığı için sınırlı kaldı. Android CI hattı analyze ve release build'i doğruluyor; testleri zorunlu CI adımı yapmak roadmap'te açık.

Rust:

```bash
cd services/workers-api
cargo test

cd ../api
cargo test
cargo fmt --check
```

## Bağımlılık gerekçeleri

- `flutter_riverpod`: test edilebilir durum yönetimi ve bağımlılık enjeksiyonu.
- `go_router`: tek navigasyon kaynağı; derin bağlantı ve bildirim yönlendirmesi için.
- `http`: mevcut REST ve Supabase auth istekleri.
- `shared_preferences`: yalnızca tema ve onboarding tercihi; hassas veri için kullanılmaz.
- `agora_rtc_engine`: Agora tabanlı sesli/görüntülü görüşme sağlayıcısı.
- `realtimekit_core`: Cloudflare RealtimeKit sağlayıcısı.
- `permission_handler`: mikrofon/kamera izinleri.
- `flutter_floating_bottom_bar`: SafeArea uyumlu kayan cam navigasyon, seçili gösterge, haptic ve rozet altyapısı.
- `material_ui`: Flutter'ın güncel Material kütüphanesi.
- `Manrope` + `Fraunces`: uygulama içinde paketli; çalışma anında font indirmez.

Freezed, JSON Serializable ve güvenli depolama henüz eklenmedi; gerçek veri modelleri ve auth saklama genişlediğinde değerlendirilmeli. Kullanılmayan paket eklenmemeli.

## Dokümantasyon

- [Yol haritası](docs/ROADMAP.md)
- [Mimari plan](docs/ARCHITECTURE.md)
- [Tasarım sistemi](docs/DESIGN.md)
- [Altyapı bağlantıları](docs/INFRASTRUCTURE.md)
- [Workers dağıtımı](docs/DEPLOYMENT.md)

## Güvenlik sınırları

- Mobil uygulama yalnızca Supabase yayımlanabilir anahtarını kullanır; servis rolü anahtarı istemciye verilmez.
- Neon bağlantı dizesi, R2 erişim anahtarları ve sağlayıcı sırları yalnızca API ortamında tutulur.
- Profil kimliği doğrulanmış JWT `sub` değerinden alınır.
- R2 yüklemeleri presigned URL ile yapılır; Worker dosya taşımaz.
- Görüşmeler kullanıcıların açık rızası olmadan kaydedilmez.
