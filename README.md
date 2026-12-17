# Websachat

Websachat için Flutter mobil uygulaması ve Rust backend için monorepo temeli.

Depo boş bir GitHub deposu olarak başladı. Bu kilometre taşı tasarım sistemini, onboarding akışını, feed önizlemesini, Neon şemasını, Supabase auth altyapısını ve Rust API'nin ilk dilimini kurar. Gerçek mobil kimlik doğrulama, medya yükleme, production deployment ve gerçek zamanlı özellikler henüz yok.

## Şu an çalışanlar

- Açık, koyu ve sistem teması; seçim cihazda kalıcı.
- Sıcak kâğıt, mürekkep ve kiremit paleti; Manrope + Fraunces tipografisi.
- Üç sayfalı onboarding ve akışa geçiş.
- Feed: önizleme gönderileri, beğeni, kaydetme, yorum listesi ve yorum ekleme.
- Pull-to-refresh, yükleme iskeleti, hata ve yeniden deneme durumu.
- Küçük telefon ve tablet genişliği için düzen; en az 48 dp dokunma hedefi.
- 15 Flutter testi: tema kalıcılığı, controller davranışı, onboarding, feed, tema değişimi ve dar ekran.

Feed içeriği `InMemoryFeedRepository` içindeki önizleme verisidir; gerçek kullanıcı veya sunucu verisi değildir. Beğeni, kaydetme ve yorumlar yalnızca uygulama oturumunda tutulur.

## Altyapı

- Neon `production` branch'inde çekirdek PostgreSQL şeması uygulandı: profil, medya, gönderi, yorum, beğeni, kaydetme ve takip.
- Supabase Auth projesi kimlik doğrulama için ayrıldı; API tarafında JWKS/JWT doğrulaması kodlandı, mobil giriş akışı henüz yok.
- Cloudflare R2 etkin; `websachat-media` bucket'ı `EEUR` konumunda oluşturuldu ve bucket CORS politikası eklendi. Presigned upload ve CDN bağlantısı henüz yok.
- Ayrıntılar ve güvenlik sınırları `docs/INFRASTRUCTURE.md` içinde.

## Backend

- `services/api` içinde Axum + Tokio tabanlı ilk Rust API dilimi var.
- `GET /health`, `GET /v1/feed`, profil okuma/oluşturma ve metin gönderisi oluşturma uçları kodlandı.
- Korumalı uçlar Supabase JWKS üzerinden ES256 JWT doğruluyor; profil kimliği token `sub` değerinden alınıyor.
- `cargo test` ile 3 test geçti. Yerel API canlı Neon'e bağlanarak health ve feed istekleri doğrulandı; Supabase auth kullanıcısı olmadığı için gerçek token ile uçtan uca test yapılmadı.

## Henüz olmayanlar

- Mobil kimlik doğrulama, profil ve hesap ekranları; Supabase Auth giriş/çıkış akışı dahil.
- Tam backend kapsamı: yorum, beğeni, takip, medya presigned upload, Redis, WebSocket.
- Production API deployment ve canlı entegrasyon testleri.
- Mesajlaşma, bildirimler, hikâyeler, reels, arama, keşfet.
- Agora veya Cloudflare RealtimeKit görüntülü görüşme.
- FCM, Sentry, analitik.
- Mağaza derlemesi ve fiziksel cihaz testi.

Ayrıntılı sıra `docs/ROADMAP.md`, mimari `docs/ARCHITECTURE.md`, görsel dil `docs/DESIGN.md` içinde.

## Yapı

```text
apps/mobile/       Flutter uygulaması
services/api/      Rust API ilk dilimi ve PostgreSQL migration'ları
docs/              Mimari, tasarım, yol haritası
```

Mobil uygulama feature-first düzen kullanır:

```text
lib/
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
  app.dart
  main.dart
```

## Çalıştırma

```bash
cd apps/mobile
flutter pub get
flutter run
```

Doğrulama:

```bash
cd apps/mobile
flutter analyze
flutter test
```

Bu ortamda Flutter 3.50.3 ile `flutter analyze` temiz ve 15 test geçti. Android SDK veya fiziksel cihaz olmadığı için mağaza/APK derlemesi ve gerçek cihaz performans testi yapılmadı.

Rust API doğrulaması:

```bash
cd services/api
cargo test
cargo fmt --check
```

## Bağımlılık gerekçeleri

- `flutter_riverpod`: test edilebilir durum yönetimi ve bağımlılık enjeksiyonu.
- `go_router`: tek navigasyon kaynağı; ileride derin bağlantı ve bildirim yönlendirmesi için.
- `shared_preferences`: yalnızca tema ve onboarding tercihi. Hassas veri için kullanılmaz.
- `material_ui`: Flutter'ın güncel Material kütüphanesi.
- `Manrope` + `Fraunces`: uygulama içinde paketli, çalışma anında indirilmez; Türkçe karakterler doğrulandı.

Dio, Freezed ve secure storage, gerçek API ve kimlik doğrulama geldiğinde eklenecek; şimdi kullanılmayan bağımlılık eklenmedi.

## Ortam notları

- Adı geçen Frontend Design, UI UX Pro Max, Impeccable, Taste, Magic UI, 21st ve React Bits becerileri bu ortamda kurulu değildi; varmış gibi davranılmadı.
- Görsel doğrulama widget testleri ve dar ekran kontrolüyle sınırlı. Cihaz üzerinde ekran görüntüsü alınmadı.
- `services/api` içinde çalışan ilk Rust API dilimi ve PostgreSQL migration'ı var; production deployment yok.
- Neon şeması SQLx migration geçmişine işlenmedi; mevcut şemayı bozmadan migration yöntemi belirlenecek.
- R2 bucket'ı ve CORS hazır; presigned upload ve medya API'si henüz uygulanmadı.
