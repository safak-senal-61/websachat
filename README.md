# Websachat

Websachat, Flutter tabanlı sosyal iletişim uygulaması ve Rust API monoreposudur. Kullanıcının sağladığı logo uygulama içi marka, Android/iOS simgeleri ve açılış ekranına uygulandı; tema camgöbeği, mavi ve lacivert palete güncellendi.

> Figma tasarım dosyasında 30 ekran bulunuyor. Bu oturumda Figma MCP Starter çağrı kotası tasarım içeriğini okumayı engelledi. Ekran adları ve görsel özellikleri tahmin edilmedi. Envanter erişim açıldığında `docs/ROADMAP.md` içindeki sırayla çıkarılmalı; GitHub kurulum ve backend iş listesi `yapilmasi-gerekenler.md` içinde.

## Depo yapısı

```text
apps/mobile/          Flutter Android/iOS uygulaması
services/workers-api/ Cloudflare Workers üzerinde Rust/WASM API (üretim hedefi)
services/api/         Axum + SQLx API (yedek/yerel çalışma)
services/core/        Paylaşılan DTO, doğrulama ve hata sözleşmeleri
docs/                 Mimari, deployment ve ürün yol haritası
```

## Mevcut API kapsamı

Worker ve Axum API'de health, feed, profil, metin gönderisi, R2 medya yükleme/erişim/silme, görüşme ve WebSocket hub uçları bulunur. WebSocket hub kalıcı mesaj veritabanı değildir. Yorum/beğeni/takip, kalıcı DM, bildirim, canlı yayın keşfi, cüzdan ve yönetim API'leri tamamlanmamıştır. Ayrıntı ve sıra [`docs/ROADMAP.md`](docs/ROADMAP.md) içindedir.

## Mobil uygulamayı çalıştırma

```bash
cd apps/mobile
flutter pub get
flutter run \
  --dart-define=API_BASE_URL=https://websachat-api.websachat.workers.dev \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

Yalnızca Supabase publishable key mobil uygulamaya verilir. Service role key, Neon bağlantı dizesi, R2 anahtarı ve RealtimeKit/Agora sırları uygulama içine konmaz.

## Kontroller

```bash
cd apps/mobile
flutter analyze
flutter test

cd ../../services/workers-api
cargo fmt --check
cargo test
```

Flutter Android GitHub Actions dosyası `.github/workflows/flutter-build.yml` altındadır. Mevcut workflow analyze ve release APK üretir; test/AAB/Rust CI işleri için [`yapilmasi-gerekenler.md`](yapilmasi-gerekenler.md) listesini uygula.

## Belgeler

- [GitHub'da yapılması gerekenler](yapilmasi-gerekenler.md)
- [Master roadmap](docs/ROADMAP.md)
- [Dağıtım runbook'u](docs/DEPLOYMENT.md)
- [Altyapı](docs/INFRASTRUCTURE.md)
- [Mimari](docs/ARCHITECTURE.md)
