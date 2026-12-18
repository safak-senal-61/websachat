# Websachat — GitHub'da yapılması gerekenler

Bu belge `safak-senal-61/websachat` deposu için uygulama, backend, Figma aktarımı ve yayına alma işlerini sıralar. Kaynak depo: `https://github.com/safak-senal-61/websachat`.

> Durum: 18 Aralık 2026. Figma bağlantısı 30 ekran içeriyor. Bu oturumda Figma MCP bağlı Starter planın araç çağrı sınırını bildirdiği için ekran katmanları okunamadı. Ekran adları/görünümleri uydurulmadı; gerçek envanter olmadan 30 ekranın uygulandığı söylenemez.

## 1. Depoda hazır olanlar

- Flutter uygulaması `apps/mobile` altında.
- Üretim API hedefi Rust Cloudflare Worker `services/workers-api`; Axum + SQLx yedek/yerel API `services/api`; DTO/doğrulama `services/core`.
- Supabase Auth JWT doğrulaması, Neon HTTP erişimi, R2 presigned medya ve Agora/RealtimeKit görüşme temeli.
- Logo `apps/mobile/assets/images/websachat_logo.png` dosyasına eklendi. Wordmark, Android/iOS uygulama simgeleri, Android açılış ekranı ve mavi/camgöbeği/lacivert tema güncellendi.

## 2. Öncelik P0 — Figma'nın 30 ekranını envantere al

1. Figma hesabında MCP çağrı kotasını yükselt veya kota yenilenince bekle. Hata, Starter planın araç çağrı limitini açıkça belirtti.
2. Aynı tasarım dosyasında sayfa/alt frame listesini ve `0:1` düğümünü oku; gerçekten 30 ekranı doğrula.
3. Her ekranın Figma sayfası, node ID'si, adı, boyutu, bağlı bileşenleri, prototip giriş/çıkış bağlantıları ve durum varyantlarını çıkar.
4. `docs/SCREEN_IMPLEMENTATION_MATRIX.md` oluştur. Sütunlar: Figma node, ekran adı, Flutter route/widget, mevcut/yeni, API uçları, DB varlığı, auth/rol, durum varyantları, uygulama durumu, görsel kontrol.
5. Ekranları kullanıcı akışı ve veri bağımlılığına göre sırala. Figma'yı görsel kaynak, repo bileşenlerini yeniden kullanılabilir temel olarak kullan.
6. Ekranları sırayla uygula; her biri için Figma frame/device görüntüsü karşılaştırması ve navigasyon kontrolü yap.

Figma MCP yine kota hatası verirse okumaları tekrarlama. Figma hesabı planında araç kotasını açmak gerekir; alternatif olarak tasarım ekran adları ve export'ları erişilebilir hale getirilmelidir.

## 3. P1 — Marka ve mobil uygulama

1. Wordmark logosunu açık/koyu arka planda kontrol et; gerekiyorsa ayrı açık/koyu logo varyantı oluştur.
2. Android/iOS cihazında launcher ikonunu, splash ekranını, uygulama adını ve bildirim ikonunu doğrula.
3. Ekran envanterini çıkardıktan sonra eski marka adı/renk kullanan yerleri bul ve düzelt.
4. Logo kaynağının yüksek çözünürlüklü orijinalini marka asset'leriyle birlikte sakla.

## 4. P2 — Backend ve ekran bağlantıları

Şu an gerçekten bulunan route'lar:

| Uç | Mevcut davranış |
|---|---|
| `GET /health` | Servis/veri tabanı sağlık kontrolü |
| `GET /v1/feed` | Genel yayımlanmış feed ve limit; cursor ve viewer etkileşim durumu yok |
| `GET/PUT /v1/profiles/me` | Oturum sahibinin profilini oku/güncelle |
| `GET /v1/profiles/{handle}` | Handle ile profil oku |
| `POST /v1/posts` | Metin gönderisi oluştur |
| `/v1/media/*` | R2 upload URL, tamamlama, erişim URL'si, silme |
| `/v1/calls/*` | Görüşme oluşturma, durum, katılma tokenı, bitirme |
| `GET /v1/realtime` | WebSocket hub; kalıcı mesaj veri tabanı değildir |

Her yeni ekran backend'inde:

1. Figma ekranındaki gerçek veri ve eylemleri belirle.
2. Request/response/hata DTO'larını `services/core` içinde tanımla.
3. DB gerekiyorsa yeni numaralı migration ekle; canlı Neon şemasını yedekle ve migration geçmişini kontrol et.
4. Worker route/handler/validation ve route testlerini ekle.
5. Axum yedek uygulamasına aynı sözleşmeyi ekle veya desteklenmeyen davranışı açıkça belgele.
6. Kimliği doğrulanmış JWT `sub` kullan; kullanıcı ID'sini body'den yetki kaynağı olarak alma. Her nesne/konuşma için üyelik ve sahiplik kontrolü uygula.
7. Flutter model, repository, yükleniyor/boş/hata/çevrimdışı ve sayfalama davranışlarını bağla.
8. Ekran matrisini migration, endpoint ve doğrulama sonucu ile güncelle.

Öncelikli backend işleri (Figma ekranındaki ihtiyaçları doğruladıktan sonra):

- Feed: cursor pagination, takip akışı, kullanıcının beğeni/kaydetme durumu, medya DTO'su.
- Etkileşim: beğeni aç/kapat, yorum listele/ekle/sil, kaydet/aç, içerik raporu.
- Profil/sosyal grafik: arama, takip/istek, takipçi listeleri, gizli hesap erişimi ve profil gönderileri.
- Mesaj: konuşma ve üyelik doğrulaması, sayfalı mesaj geçmişi, idempotent gönderim, okundu durumu, engelleme ve WebSocket teslimatı.
- Bildirim: inbox, okundu durumu, cihaz tokenı, FCM/APNs.
- Yayın/oda: oda metaverisi/keşif, katılımcı rolleri ve host izinleri. Görüşme API'si tek başına yayın özelliği değildir.
- Cüzdan/hediye/VIP: değiştirilemez hareket defteri ve mağaza makbuzu doğrulaması.
- Moderasyon/admin: rapor kuyruğu, RBAC, audit log ve ayrı web paneli.

Bu liste planlanan iş paketidir; tasarım ekranıyla eşleştirilmeden tamamlandı olarak işaretlenmemeli.

## 5. P3 — GitHub Actions ayarları

1. GitHub `Settings → Secrets and variables → Actions` içinde `SUPABASE_PUBLISHABLE_KEY` ekle (secret veya variable). `service_role` anahtarı kullanma.
2. Worker deploy workflow'u için `CLOUDFLARE_API_TOKEN` ve `CLOUDFLARE_ACCOUNT_ID` secret'larını ekle. Token'a yalnız gerekli deploy yetkilerini ver.
3. `.github/workflows/flutter-build.yml` şu an `flutter pub get`, `flutter analyze` ve release APK üretir. Flutter test, AAB, Rust fmt/test ve Worker build adımlarını CI'ya ekle.
4. `main` dalında branch protection ve gerekli status check'leri aç.
5. PR/issue şablonlarına Figma node ID, route, migration/backend etkisi ve doğrulama kanıtını ekle.
6. Mağaza dağıtımı öncesi gerçek imzalama keystore'unu GitHub secret'larıyla kur; debug key'i release için kullanma.
7. Dependency taraması ve secret scanning'i etkinleştir.

## 6. P4 — Cloudflare, Neon, Supabase ve R2

Worker secret'ları Cloudflare ortamında tutulur; GitHub dosyasına veya Flutter `--dart-define` içine eklenmez:

- `DATABASE_URL` — Neon bağlantı dizesi.
- `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY` — R2 S3 API anahtarı.
- `RTK_API_TOKEN` — RealtimeKit sunucu tokenı.
- `AGORA_APP_ID`, `AGORA_APP_CERTIFICATE` — yalnız Agora kullanılacaksa.

`wrangler.jsonc` içindeki secret olmayan `SUPABASE_URL`, `SUPABASE_JWT_AUDIENCE`, `R2_ACCOUNT_ID`, `RTK_APP_ID`, sağlayıcı/kota ve gerekiyorsa `CORS_ALLOWED_ORIGINS` değerlerini ortamına göre kontrol et. Neon/R2/provider sırlarını mobil uygulamaya koyma.

1. Neon production yedeğini al; migration durumunu mevcut şemayla karşılaştır.
2. Migration'ları önce staging veritabanında uygula; rollback yolunu yaz.
3. R2 bucket'ın private kaldığını, CORS ve presigned URL akışını doğrula.
4. Supabase redirect URL, e-posta SMTP, parola ilkeleri ve deep link'leri staging'de dene.
5. Worker secret'larını `wrangler secret put ...` ile ayarla ve staging deploy et.
6. `/health`, auth, medya ve ekranların API smoke senaryolarını çalıştır.
7. Staging doğrulanınca production deploy/rollback uygula.

## 7. Geliştirme ve PR kontrolü

Flutter çalıştırma:

```powershell
cd apps/mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=https://websachat-api.websachat.workers.dev --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

Worker kurulum adımları için `docs/DEPLOYMENT.md` ve `docs/WORKERS_MIGRATION.md` dosyalarını kullan. Gerçek secret değerlerini commit etme.

PR öncesi kontrol: Figma node/rota matriste yer alıyor; navigasyon ve loading/empty/error/offline/permission durumları tamam; backend değişikliğinde migration ve Worker/Axum sözleşmesi var; sahiplik kontrolü sunucu tarafında; Flutter analyze/test, `cargo fmt --check`, `cargo test` ve Worker build geçiyor; koda geçici Figma URL'si yazılmamış; README/roadmap gerçek durumu gösteriyor.

Faz takibi için [`docs/ROADMAP.md`](docs/ROADMAP.md), dağıtım için [`docs/DEPLOYMENT.md`](docs/DEPLOYMENT.md) dosyasına bak.
