# Websachat

Websachat için Flutter mobil uygulaması ve Rust backend için monorepo temeli.

Depo boş bir GitHub deposu olarak başladı. Bu ilk kilometre taşı tasarım sistemini, onboarding akışını ve çalışan bir feed önizlemesini kurar. Neon üzerinde çekirdek PostgreSQL şeması ve Supabase Auth projesi mevcut; Rust API, gerçek kimlik doğrulama entegrasyonu ve gerçek zamanlı özellikler henüz yok.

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
- Supabase Auth projesi kimlik doğrulama için ayrıldı; mobil ve API entegrasyonu henüz yapılmadı.
- Cloudflare hesabı bağlı ancak R2 etkin değil; medya yükleme ve CDN yapılandırması henüz kurulmadı.
- Ayrıntılar ve güvenlik sınırları `docs/INFRASTRUCTURE.md` içinde.

## Henüz olmayanlar

- Gerçek kimlik doğrulama, profil ve hesap akışları; Supabase Auth ve API JWT doğrulaması dahil.
- Rust API servisi, Redis, R2, WebSocket.
- Mesajlaşma, bildirimler, hikâyeler, reels, arama, keşfet.
- Agora veya Cloudflare RealtimeKit görüntülü görüşme.
- FCM, Sentry, analitik.
- Mağaza derlemesi ve fiziksel cihaz testi.

Ayrıntılı sıra `docs/ROADMAP.md`, mimari `docs/ARCHITECTURE.md`, görsel dil `docs/DESIGN.md` içinde.

## Yapı

```text
apps/mobile/       Flutter uygulaması
services/api/      Rust API alanı ve PostgreSQL migration'ları (servis henüz yok)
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
- `services/api` içinde çekirdek PostgreSQL migration'ı var; çalışan Rust servisi bir sonraki backend aşamasında oluşturulacak.
- Neon şeması SQLx migration geçmişine işlenmedi; ilk servis eklenirken mevcut şemayı bozmadan migration yöntemi belirlenecek.
