# Websachat

Websachat için Flutter mobil uygulaması ve Rust backend için monorepo temeli.

Depo boş bir GitHub deposu olarak başladı. Bu ilk kilometre taşı tasarım sistemini, onboarding akışını ve çalışan bir feed önizlemesini kurar. Backend, gerçek kimlik doğrulama ve gerçek zamanlı özellikler henüz yok.

## Şu an çalışanlar

- Açık, koyu ve sistem teması; seçim cihazda kalıcı.
- Sıcak kâğıt, mürekkep ve kiremit paleti; Manrope + Fraunces tipografisi.
- Üç sayfalı onboarding ve akışa geçiş.
- Feed: önizleme gönderileri, beğeni, kaydetme, yorum listesi ve yorum ekleme.
- Pull-to-refresh, yükleme iskeleti, hata ve yeniden deneme durumu.
- Küçük telefon ve tablet genişliği için düzen; en az 48 dp dokunma hedefi.
- 15 Flutter testi: tema kalıcılığı, controller davranışı, onboarding, feed, tema değişimi ve dar ekran.

Feed içeriği `InMemoryFeedRepository` içindeki önizleme verisidir; gerçek kullanıcı veya sunucu verisi değildir. Beğeni, kaydetme ve yorumlar yalnızca uygulama oturumunda tutulur.

## Henüz olmayanlar

- Gerçek kimlik doğrulama, profil ve hesap akışları.
- Rust API, PostgreSQL, Redis, R2, WebSocket.
- Mesajlaşma, bildirimler, hikâyeler, reels, arama, keşfet.
- Agora veya Cloudflare RealtimeKit görüntülü görüşme.
- FCM, Sentry, analitik.
- Mağaza derlemesi ve fiziksel cihaz testi.

Ayrıntılı sıra `docs/ROADMAP.md`, mimari `docs/ARCHITECTURE.md`, görsel dil `docs/DESIGN.md` içinde.

## Yapı

```text
apps/mobile/       Flutter uygulaması
services/api/      Rust API için ayrılmış alan (henüz kod yok)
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
- `services/api` henüz boş; Rust servisi bir sonraki backend aşamasında oluşturulacak.
