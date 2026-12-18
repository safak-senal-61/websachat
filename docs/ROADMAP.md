# Websachat Master Roadmap

> Son güncelleme: 18 Aralık 2026
> Son uygulama dilimi: premium kayan navigasyon, Türkçe UTF-8 düzeltmeleri ve backend bağlantı iskeleti
> Bu belge, mevcut çalışan kodun envanterini ve master ürün brief'indeki hedefe giden sırayı kaydeder.

## Durum işaretleri

- `[x]` Mevcut kod, test veya CI ile doğrulanmış, çalışan dilim.
- `[ ]` Başlanmadı veya yalnızca kısmi temel var. Kısmi parçalar açıkça belirtilir.
- Bir ekran, yalnızca tasarımı değil; gerçek veri, hata durumu ve navigasyonu ile çalışıyorsa tamamlandı sayılır.

## 1. Yönetici özeti

Websachat bugün çalışan bir monorepo temeline sahip: Flutter uygulamasında onboarding, Supabase e-posta/parola girişi, kayıt ve şifre sıfırlama ekranları, sekme durumunu koruyan beş bölümlü shell navigasyonu, premium kayan cam alt menü, önizleme feed'i, keşfet ekranı, yerel gönderi/mesaj/profil dilimleri, Agora/RealtimeKit tabanlı sesli-görüntülü görüşme akışı ve gelen arama katmanı var. Rust tarafında Cloudflare Worker üzerinde health, feed, profil, gönderi, R2 medya ve çağrı uçları çalışıyor; Axum servisi yedek yol olarak duruyor. Android release APK/AAB build'i GitHub Actions üzerinde başarıyla üretiliyor.

Master brief'teki 148 ekranlık ürün, sosyal grafik, DM, canlı yayın, sesli odalar, eşleştirme, cüzdan/VIP/hediye, moderasyon ve admin paneli henüz yok. Mevcut uygulama bir ürün iskeleti ve çalışan görüşme dilimidir; production-ready sosyal platform değildir.

## 2. Koruma ilkeleri

- [x] Mevcut onboarding, giriş, feed ve görüşme akışları korunuyor.
- [x] Türkçe kullanıcı metinleri UTF-8 olarak düzeltildi; REST yanıtları UTF-8 gövde üzerinden çözümleniyor.
- [x] Mevcut marka varlıkları, fontlar ve görsel dil korunuyor; bu roadmap sırasında tema değiştirilmedi.
- [x] Mevcut Android build düzeltmeleri korunuyor: compileSdk 37, Agora kök ayarı, RealtimeKit desugaring ve R8 kuralı.
- [x] Çalışan backend uçları, Cloudflare Worker yapılandırması, R2 ve Supabase kimlik doğrulaması korunuyor.
- [x] Paket adı, imzalama yapılandırması ve mevcut API sözleşmeleri korunuyor.
- [x] Gizli anahtar ve tokenlar repoya yazılmıyor.

## 3. Mevcut çalışan taban

### Mobil

- [x] Üç sayfalı tanıtım/onboarding ve atlama akışı.
- [x] Supabase e-posta/parola giriş ekranı ve oturum saklama.
- [ ] Kayıt ve şifre sıfırlama ekranları — kısmi: Supabase signup/recover çağrıları bağlı; canlı doğrulama bekliyor.
- [x] Erişim tokenı yenileme ve korumalı API istemcisi.
- [x] Önizleme feed'i: beğeni, kaydetme, yorum listesi ve yorum ekleme (yerel veri).
- [x] Ana sayfa, keşfet, mesajlar ve profil için `StatefulShellRoute.indexedStack`; sekme ve scroll durumu korunuyor.
- [x] `flutter_floating_bottom_bar` ile SafeArea uyumlu kayan cam menü, seçili pill göstergesi, merkez oluştur eylemi, haptic feedback ve mesaj rozeti.
- [x] Gönderi oluşturma ekranı; bağlantısız önizlemede hesap bazlı yerel saklama.
- [x] Mesaj listesi, birebir sohbet ve profil düzenleme ekranlarının yerel önizleme dilimleri.
- [x] Feed, profil ve gönderi için mevcut backend sözleşmesine uygun opt-in API repository adaptörleri.
- [x] Açık/koyu/sistem teması ve tema tercihinin kalıcılığı.
- [x] Agora ve RealtimeKit sağlayıcı adaptörleri.
- [x] Sesli oda, görüntülü görüşme ve görüntülü yayın başlatma.
- [x] Oda koduyla katılma, mikrofon/kamera kontrolü ve görüşme sonlandırma.
- [x] WebSocket üzerinden gelen arama ve arama daveti gönderme temeli.
- [x] Android/iOS izin isteme katmanı.
- [x] Görüşme kota ve hata durumları için kullanıcı metinleri.
- [x] 38 Flutter test tanımı; `flutter analyze` temiz ve `flutter test` tamamen geçti (18 Aralık 2026).
- [x] V2109 Android 13 fiziksel cihazına debug APK kuruldu; cihaz kontrolü kilit ekranı nedeniyle sınırlı kaldı.

### Backend ve altyapı

- [x] Cloudflare Worker üzerinde health, feed, profil, gönderi ve medya uçları.
- [x] Supabase JWKS/JWT doğrulaması ve korumalı uçlar.
- [x] R2 presigned upload, tamamlama, indirme URL'i ve silme akışı.
- [x] Agora/RealtimeKit çağrı oluşturma, katılma, bitirme ve kota muhasebesi.
- [x] Kullanıcıya özel WebSocket hub, presence ve genel mesaj iletimi.
- [x] Neon üzerinde çekirdek şema: profil, medya, gönderi, yorum, beğeni, kaydetme, takip ve çağrı tabloları.
- [x] Axum + Tokio + SQLx yedek servisi ve ortak `services/core` crate'i.
- [x] Cloudflare R2 bucket'ı ve CORS politikası.
- [x] Worker smoke testleri ve route testleri için mevcut test altyapısı.

### CI ve build

- [x] GitHub Actions üzerinde Flutter analyze.
- [x] Android SDK 37.0 kurulumu ve lisans kabulü.
- [x] Release APK üretimi.
- [x] Release AAB üretimi.
- [x] APK/AAB artifact yüklemesi.
- [ ] Mobil testleri ve Rust testlerini aynı zorunlu CI hattında çalıştırma.
- [ ] Production imzalama ve mağaza dağıtım hattı.

## 4. Açık kararlar

Bu kararlar verilmeden geniş ekran geliştirmesine başlanmamalı:

1. **Tasarım yönü:** Mevcut sıcak kâğıt/mürekkep/kiremit teması korunacak mı, yoksa master brief'teki `#101216` merkezli premium dark palete mi geçilecek? Mevcut kod ve testler sıcak paleti doğruluyor; iki yön aynı anda uygulanamaz.
2. **Backend kanonu:** Üretimde Cloudflare Worker + Neon HTTP mı, yoksa master brief'teki Axum + SQLx + PostgreSQL + Redis mi kanonik olacak? İki hattı paralel ürünleştirmek bakım ve test yükünü ikiye katlar.
3. **Kimlik doğrulama:** Kayıt akışı şimdilik e-posta kodu göndermeden çalışacak. Kod gönderimi ve doğrulama, özellik bayrağı arkasında sonraki faza bırakılmalı.
4. **İmzalama:** Release build şu anda debug anahtarıyla imzalanıyor. Mağaza öncesi gerçek keystore ve CI secret akışı kurulmalı; mevcut yapılandırma ezilmemeli.
5. **Admin paneli:** Flutter uygulamasına gömülü admin mi, ayrı web paneli mi olacağı belirlenmeli. Master brief web tabanlı panel istiyor; repo içinde henüz web uygulaması yok.

## 5. Faz planı

### Faz 0 — Envanter ve koruma

- [x] Mevcut mobil, backend ve CI envanteri.
- [x] Çalışan özelliklerin ve kısmi akışların ayrıştırılması.
- [x] Android release build'inin yeşile alınması.
- [x] Roadmap ve README'nin güncellenmesi.
- [ ] Test ve build durumunu tek komutla raporlayan doğrulama betiği.
- [ ] Bilinen açık kararların ürün sahibi tarafından onaylanması.

### Faz 1 — Ürün ve teknik temel

- [ ] Tasarım yönü kararının uygulanması.
- [ ] AppColors, AppTypography, AppSpacing, AppRadius, AppShadows, AppMotion ve AppIcons'un tek kaynaktan yönetilmesi.
- [ ] Ortak buton, avatar, kart, badge, boş durum, hata durumu ve bottom sheet bileşenleri.
- [x] Beşli ana navigasyon kabuğu: Ana sayfa, Keşfet, Oluştur, Mesajlar, Profil. Oluştur merkezi eylem olarak açılır; canlı görüşmeler `/calls` altında tutulur.
- [ ] Feature-first klasör sınırlarının ve dependency injection düzeninin netleştirilmesi.
- [ ] Freezed/JSON Serializable kullanımının gerçek veri modellerine uygulanması.
- [ ] Erişilebilirlik, küçük ekran ve tablet temelleri.
- [x] Ortak kayan menü motion sistemi, reduced-motion desteği, haptic feedback ve erişilebilir dokunma hedefleri.
- [ ] Canlı, sohbet ve profil sosyal grafik hedeflerinin gerçek backend ekranlarına genişletilmesi.

### Faz 2 — Kimlik, kayıt ve onboarding

- [ ] Kayıt ekranı ve Supabase kayıt akışı — kısmi: ekran ve signup çağrısı var; canlı oturum doğrulaması bekliyor.
- [ ] E-posta kodu göndermeden çalışan kayıt; doğrulama sonraki faza bayraklı.
- [ ] Şifremi unuttum ve şifre sıfırlama — kısmi: ekran ve recover çağrısı var; e-posta teslimi Supabase ayarına bağlı.
- [ ] Kullanıcı adı, doğum tarihi, ilgi alanları, cinsiyet/tercih adımları.
- [ ] Profil fotoğrafı ve izin onboarding'i.
- [ ] Kayıt sonrası oturumun güvenli saklanması ve yönlendirme.
- [ ] Giriş ekranının onboarding ve ana navigasyona bağlanması.
- [ ] Hesap silme ve çıkış akışları.
- [ ] Auth hata, yükleme ve doğrulama durumları — kısmi: giriş/kayıt/sıfırlama formlarında temel doğrulama ve hata gösterimi var.

### Faz 3 — Keşfet, profil ve sosyal grafik

- [x] Keşfet ekranı ve kategori filtreleri için Figma tabanlı önizleme.
- [ ] Ana keşfet, takip akışı, trend içerik ve kategorilerin gerçek veriyle tamamlanması.
- [ ] Kullanıcı arama ve popüler/yeni kullanıcı listeleri.
- [x] Kendi profil ve profil düzenleme ekranının yerel önizleme dilimi.
- [ ] Başka kullanıcı profili ve profil düzenlemenin gerçek API doğrulaması.
- [ ] Takipçi, takip edilen, arkadaş ve istek listeleri.
- [ ] Takip et/bırak ve arkadaşlık isteği backend'i.
- [ ] Profil gönderileri, rozetler ve seviye gösterimi.
- [ ] Profil ziyaretçileri ve gizlilik kontrolleri.
- [x] Feed için mevcut `/v1/feed` JSON dizisine bağlanan opt-in `ApiFeedRepository`.
- [ ] Feed pagination, medya URL çözümleme ve beğeni/yorum/kaydetme kalıcılığı.

### Faz 4 — Mesajlaşma, bildirim ve gerçek zamanlı sosyal

- [x] Yerel önizleme sohbet listesi, mesaj okundu durumu ve birebir sohbet ekranı.
- [ ] Sunucu tarafı mesajlaşma uçları ve gerçek zamanlı teslimat.
- [ ] Grup sohbeti ve grup üyeleri.
- [ ] Metin, görsel, video, dosya ve sesli mesaj.
- [ ] Yanıtlama, tepki, düzenleme, silme ve okundu bilgisi.
- [ ] Yazıyor, çevrimiçi/çevrimdışı ve mesaj sıralama eventleri.
- [ ] Bildirim merkezi ve bildirim tercihleri.
- [ ] FCM/APNs ve uygulama içi bildirimler.
- [ ] WebSocket auth, heartbeat, yeniden bağlanma ve duplicate koruması.

### Faz 5 — Sesli odalar ve görüntülü görüşmeler

- [ ] Oda keşfet, kategoriler, oda oluşturma ve davetler.
- [ ] Konuşmacı koltukları, mikrofon kontrolü ve oda yönetimi.
- [ ] Oda sohbeti, hediyeleri ve etkinlikleri.
- [ ] Rastgele eşleştirme kuyruğu ve eşleşme ekranı.
- [ ] Grup görüntülü görüşme ve grup araması oluşturma.
- [ ] Gelen arama, kabul/ret, bağlantı sorunu ve görüşme sonrası.
- [ ] Mevcut Agora/RealtimeKit adaptörlerinin yeni akışlara bağlanması.
- [ ] Çağrı kaydı ve rıza politikası.

### Faz 6 — Canlı yayın ve eğlence

- [ ] Canlı yayın keşfet, kategoriler ve izleme.
- [ ] Yayın başlatma, kamera önizleme, ayarlar ve kontrol paneli.
- [ ] Canlı sohbet, hediye, izleyici sayısı ve yayıncı profili.
- [ ] PK yayınları ve skor animasyonları.
- [ ] Yayın tekrarları, paylaşma, raporlama ve yayın sonu.
- [ ] Mini oyunlar: bilgi yarışması, kelime ve tahmin oyunu.
- [ ] Etkinlikler, sıralamalar ve yayıncı yarışmaları.

### Faz 7 — Ekonomi, seviye ve aidiyet

- [ ] Cüzdan, coin satın alma ve işlem geçmişi.
- [ ] Hediye mağazası, envanter ve hediye gönderme.
- [ ] VIP üyelik, satın alma ve VIP avantajları.
- [ ] Kullanıcı seviyeleri, XP ve seviye yükselme.
- [ ] Günlük görevler, başarılar ve ödül merkezi.
- [ ] Yayıncı kazançları ve para çekme.
- [ ] Aile/kulüp sistemi ve üyelik yönetimi.
- [ ] Ödeme güvenliği, makbuz ve şüpheli işlem kontrolleri.

### Faz 8 — Güvenlik, moderasyon ve admin

- [ ] Kullanıcı engelleme ve şikâyet etme.
- [ ] Yayın, oda ve DM raporlama.
- [ ] Moderasyon kuyruğu ve moderatör yetkileri.
- [ ] Admin girişi, dashboard ve kullanıcı yönetimi.
- [ ] Yayın/oda/şikâyet/coin/VIP/hediye/etkinlik yönetimi.
- [ ] RBAC, audit log ve sistem ayarları.
- [ ] Spam, bot ve rate-limit sertleştirmesi.
- [ ] KVKK, hesap silme ve veri saklama politikaları.

### Faz 9 — Test, performans ve release

- [x] Mobil unit/widget testleri; 38 test geçti.
- [ ] Unit, integration, API ve WebSocket kapsamının genişletilmesi.
- [ ] Auth, eşleştirme, sesli oda, cüzdan ve ödeme testleri.
- [ ] Yeniden bağlanma ve animasyon yaşam döngüsü testleri.
- [ ] Performans profili, bellek ve ağ testleri.
- [ ] Erişilebilirlik ve reduced-motion denetimi.
- [ ] Fiziksel Android/iOS cihaz testleri.
- [ ] Production imzalama, mağaza metadata ve dağıtım.
- [ ] Sentry/analitik ve gizlilik akışları.

## 6. 148 ekran envanteri

### A. Onboarding ve hesap

- [ ] 1 Splash — kısmi: platform launch ekranı var, markalı Flutter splash yok.
- [x] 2 Tanıtım — üç sayfalı onboarding çalışıyor.
- [ ] 3 Kayıt — kısmi: Supabase kayıt ekranı ve signup çağrısı var; canlı doğrulama bekliyor.
- [x] 4 Giriş — Supabase e-posta/parola girişi var; auth gate ve onboarding bağlantısı yok.
- [ ] 5 Telefon doğrulama
- [ ] 6 E-posta doğrulama
- [ ] 7 Şifre oluşturma
- [ ] 8 Şifremi unuttum — kısmi: ekran ve recover çağrısı var; e-posta teslimi yapılandırılmalı.
- [ ] 9 Doğum tarihi
- [ ] 10 Kullanıcı adı
- [ ] 11 Profil fotoğrafı
- [ ] 12 İlgi alanları
- [ ] 13 Cinsiyet ve tercihler
- [ ] 14 İzinler — kısmi: görüşme mikrofon/kamera izni var, onboarding izin ekranı yok.
- [ ] 15 Kişi bulma

### B. Keşfet

- [x] 16 Ana keşfet — Figma tabanlı önizleme ekranı.
- [ ] 17 Takip akışı — mevcut feed önizlemesi yerel veriyle çalışıyor, takip akışı değil.
- [ ] 18 Popüler kullanıcılar
- [ ] 19 Yeni arkadaşlar
- [ ] 20 Kullanıcı arama
- [ ] 21 Kategoriler
- [ ] 22 Trend içerikler
- [ ] 23 Kullanıcı öneri detayları

### C. Canlı yayın

- [ ] 24 Canlı yayın keşfet
- [ ] 25 Kategoriler
- [ ] 26 Yayın izleme
- [ ] 27 Yayın başlatma
- [ ] 28 Kamera önizleme
- [ ] 29 Yayın ayarları
- [ ] 30 Kontrol paneli
- [ ] 31 Canlı sohbet
- [ ] 32 Hediye gönderme
- [ ] 33 Yayıncı profil penceresi
- [ ] 34 Yayıncı sıralaması
- [ ] 35 Yayın paylaşma
- [ ] 36 Yayın sonu
- [ ] 37 Yayın tekrarları
- [ ] 38 Yayın raporlama

### D. Sesli odalar

- [ ] 39 Oda keşfet
- [ ] 40 Oda kategorileri
- [ ] 41 Oda oluşturma
- [ ] 42 Odaya giriş
- [ ] 43 Sesli sohbet
- [ ] 44 Mikrofon kontrolü
- [ ] 45 Konuşmacı daveti
- [ ] 46 Konuşmacı yönetimi
- [ ] 47 Oda yöneticisi
- [ ] 48 Oda sohbeti
- [ ] 49 Oda hediyeleri
- [ ] 50 Oda ayarları
- [ ] 51 Katılımcılar
- [ ] 52 Oda etkinlikleri
- [ ] 53 Oda davetleri
- [ ] 54 Oda kapatma

### E. Görüntülü görüşme

- [x] 55 Görüntülü sohbet ana sayfası — mevcut görüşmeler ekranı sesli/görüntülü/yayın ve kodla katılmayı sunuyor.
- [ ] 56 Rastgele eşleşme
- [ ] 57 Eşleşme tercihleri
- [ ] 58 Eşleşme animasyonu
- [ ] 59 Eşleşme bulundu
- [ ] 60 Birebir görüntülü arama — kısmi: kullanıcı adıyla ring ve oda akışı var, tam ürün akışı yok.
- [x] 61 Gelen arama — uygulama genelinde gelen arama katmanı var.
- [ ] 62 Grup görüntülü görüşme
- [ ] 63 Grup araması oluşturma
- [ ] 64 Görüşme kontrol paneli — kısmi: oda içinde mikrofon/kamera kontrolleri var.
- [ ] 65 Görüşme sonrası — kısmi: biten görüşme süresi gösteriliyor, tam özet akışı yok.
- [ ] 66 Bağlantı sorunu

### F. Mesajlaşma

- [x] 67 Mesajlar — yerel önizleme listesi ve unread badge.
- [ ] 68 Mesaj istekleri
- [x] 69 Birebir sohbet — yerel önizleme; gerçek API sözleşmesi bekliyor.
- [ ] 70 Grup sohbeti
- [ ] 71 Sesli mesaj
- [ ] 72 Görsel/video gönderme
- [ ] 73 Dosya gönderme
- [ ] 74 Mesaj yanıtlama
- [ ] 75 Emoji tepkileri
- [ ] 76 Mesaj düzenleme
- [ ] 77 Mesaj silme
- [ ] 78 Sohbet bilgileri
- [ ] 79 Sohbet arama
- [ ] 80 Sohbet sabitleme
- [ ] 81 Sohbet arşivleme
- [ ] 82 Okundu bilgisi

### G. Profil ve sosyal ağ

- [x] 83 Kendi profilim — yerel önizleme.
- [ ] 84 Başka kullanıcı profili
- [x] 85 Profil düzenleme — yerel önizleme ve opt-in API adaptörü.
- [ ] 86 Takipçiler
- [ ] 87 Takip edilenler
- [ ] 88 Arkadaşlar
- [ ] 89 Arkadaşlık istekleri
- [ ] 90 Profil ziyaretçileri
- [ ] 91 Profil gönderileri
- [ ] 92 Rozetler
- [ ] 93 Kullanıcı seviyesi
- [ ] 94 Başarılar
- [ ] 95 Gizlilik

### H. Coin, hediye ve VIP

- [ ] 96 Cüzdan
- [ ] 97 Coin satın alma
- [ ] 98 İşlem geçmişi
- [ ] 99 Hediye mağazası
- [ ] 100 Hediye envanteri
- [ ] 101 VIP üyelik
- [ ] 102 VIP satın alma
- [ ] 103 Seviye sistemi
- [ ] 104 Görev merkezi
- [ ] 105 Ödül merkezi
- [ ] 106 Yayıncı kazançları
- [ ] 107 Para çekme
- [ ] 108 Sıralamalar

### I. Bildirim ve etkinlik

- [ ] 109 Bildirim merkezi
- [ ] 110 Takip bildirimleri
- [ ] 111 Arkadaşlık bildirimleri
- [ ] 112 Mesaj bildirimleri
- [ ] 113 Canlı yayın bildirimleri
- [ ] 114 Hediye bildirimleri
- [ ] 115 Etkinlik merkezi
- [ ] 116 Etkinlik detayları
- [ ] 117 Etkinlik sıralaması

### J. Ayarlar ve destek

- [ ] 118 Ayarlar
- [ ] 119 Hesap ayarları
- [ ] 120 Gizlilik
- [ ] 121 Güvenlik
- [ ] 122 Engellenenler
- [ ] 123 Bildirim ayarları
- [ ] 124 Ses ve görüntü ayarları
- [ ] 125 Dil ayarları
- [ ] 126 Tema — kısmi: tema seçici bottom sheet var, ayrı ayarlar ekranı yok.
- [ ] 127 Veri tasarrufu
- [ ] 128 Yardım merkezi
- [ ] 129 Destek talebi
- [ ] 130 Şikâyet merkezi
- [ ] 131 Topluluk kuralları
- [ ] 132 Kullanım şartları
- [ ] 133 Hesap dondurma
- [ ] 134 Hesap silme

### K. Admin paneli

- [ ] 135 Admin giriş
- [ ] 136 Dashboard
- [ ] 137 Kullanıcı yönetimi
- [ ] 138 Yayın yönetimi
- [ ] 139 Oda yönetimi
- [ ] 140 Şikâyet yönetimi
- [ ] 141 Moderatör yönetimi
- [ ] 142 Coin yönetimi
- [ ] 143 VIP yönetimi
- [ ] 144 Hediye yönetimi
- [ ] 145 Etkinlik yönetimi
- [ ] 146 Bildirim gönderme
- [ ] 147 Analitik
- [ ] 148 Sistem ayarları

## 7. Backend modülleri

- [ ] `auth` — kısmi: Supabase giriş, istemci kayıt/sıfırlama çağrıları ve JWT doğrulama var; backend auth modülü ve doğrulama yok.
- [ ] `users` — kısmi: profil okuma/yazma var; kullanıcı ve cihaz yönetimi yok.
- [ ] `profiles` — kısmi: mobil profil formu ve mevcut profil uçları var; sosyal alanlar eksik.
- [ ] `friends` — yok.
- [ ] `follows` — kısmi: veritabanı tablosu var, API yok.
- [ ] `discovery` — kısmi: public feed var; keşfet, arama ve öneri yok.
- [ ] `messaging` — kısmi: mobil yerel önizleme ve istemci adaptörü var; sunucu uçları henüz yok.
- [ ] `media` — kısmi: R2 presigned upload var; CDN, thumbnail ve optimizasyon yok.
- [ ] `notifications` — yok.
- [ ] `live_streaming` — yok.
- [ ] `voice_rooms` — yok.
- [ ] `video_calls` — kısmi: Agora/RealtimeKit çağrı ve kota akışı var.
- [ ] `matching` — yok.
- [ ] `gifts` — yok.
- [ ] `wallet` — yok.
- [ ] `payments` — yok.
- [ ] `vip` — yok.
- [ ] `levels` — yok.
- [ ] `tasks` — yok.
- [ ] `events` — yok.
- [ ] `families` — yok.
- [ ] `moderation` — yok.
- [ ] `reports` — yok.
- [ ] `admin` — yok.
- [ ] `analytics` — yok.

## 8. Veri modeli

Mevcut çekirdek şema ve master hedefi arasında isim ve kapsam farkı var; mevcut tablolar silinmeden yeni migration'larla ilerlenmeli.

### Mevcut tablolar

- [x] `profiles`
- [x] `media_assets`
- [x] `posts`
- [x] `post_media`
- [x] `comments`
- [x] `post_likes`
- [x] `post_saves`
- [x] `follows`
- [x] `call_channels`
- [x] `call_sessions`

### Master hedefindeki eksik alanlar

- [ ] Kullanıcı ve oturum: `users`, `user_profiles`, `user_settings`, `user_sessions`, `user_devices`.
- [ ] Sosyal grafik: `friendships`, `friend_requests`, `profile_visitors`.
- [ ] Mesajlaşma: `conversations`, `conversation_members`, `messages`, `message_attachments`, `message_reactions`.
- [ ] Canlı yayın ve odalar: `live_streams`, `live_viewers`, `voice_rooms`, `room_members`, `room_speakers`, `room_messages`.
- [ ] Görüşme: `video_calls`, `call_participants`, `match_queue`.
- [ ] Bildirim: `notifications`.
- [ ] Ekonomi: `gifts`, `gift_transactions`, `wallets`, `wallet_transactions`, `coin_packages`, `purchases`, `vip_subscriptions`.
- [ ] Seviye ve görev: `user_levels`, `user_experience`, `achievements`, `user_achievements`, `daily_tasks`.
- [ ] Etkinlik ve aile: `events`, `event_participants`, `families`, `family_members`.
- [ ] Güvenlik ve yönetim: `reports`, `blocked_users`, `moderation_actions`, `admin_users`, `admin_roles`, `audit_logs`.

## 9. Gerçek zamanlı kapsam

- [x] Kullanıcıya özel WebSocket bağlantısı ve basit presence.
- [x] Genel `send`/`message` iletimi ve çevrimdışı `undelivered` yanıtı.
- [x] Çağrı daveti için `call_invite` kullanımı.
- [ ] `user_online` / `user_offline` kalıcı presence olayları.
- [ ] `user_typing`, `message_sent`, `message_read`, `message_deleted`.
- [ ] `friend_request`, `room_joined`, `room_left`, `speaker_invited`, `speaker_removed`.
- [ ] `microphone_changed`, `room_message`, `gift_sent`, `viewer_count_updated`.
- [ ] `live_started`, `live_ended`, `incoming_call`, `call_accepted`, `call_rejected`, `call_ended`.
- [ ] `match_found` ve `notification_received`.
- [ ] Heartbeat, yeniden bağlanma, sıralama, duplicate koruması ve event acknowledgment.

## 10. Test ve kalite kapıları

- [ ] Auth unit ve widget testleri.
- [ ] API sözleşme ve hata durumu testleri.
- [ ] WebSocket bağlantı, yeniden bağlanma ve duplicate testleri.
- [ ] Eşleştirme, sesli oda, cüzdan ve ödeme testleri.
- [ ] Animasyon yaşam döngüsü ve reduced-motion testleri.
- [ ] Performans, bellek ve büyük liste testleri.
- [ ] Erişilebilirlik ve klavye/ekran okuyucu testleri.
- [ ] Fiziksel cihaz ve mağaza öncesi duman testleri.

## 11. Sıradaki en küçük dilim

1. Gerçek backend ortam değişkenlerini (`API_BASE_URL`, `SUPABASE_PUBLISHABLE_KEY`) CI dışında yerel güvenli dosyayla verip opt-in feed/profil/gönderi adaptörlerini doğrula.
2. `/v1/profiles/me` ve `/v1/posts` için mobil API yanıtlarını gerçek ortamda smoke test et; medya URL çözümleme ve pagination ekle.
3. Sunucuda mesajlaşma uçlarını ve WebSocket olaylarını (`message_sent`, `message_read`, typing, reconnect) uygula; ardından `MESSAGING_BACKEND_ENABLED=true` aç.
4. Takip grafiği, bildirim merkezi ve gerçek profil gönderileri için migration + API + test dilimini tamamla.
5. Fiziksel cihazda kilit açık Android smoke testini çalıştırıp CI'da `flutter test` ve Rust testlerini zorunlu kapı yap.
