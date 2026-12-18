# Websachat ürün yol haritası

> Güncelleme: 18 Aralık 2026
> Marka: Kullanıcı tarafından sağlanan camgöbeği/mavi/lacivert Websachat logosu uygulandı.
> Tasarım kaynağı: [Figma dosyası](https://www.figma.com/design/iLSNvuqSu6f3r2px2Sf5Db/Untitled?node-id=0-1)

## Durum anahtarı

- `[x]` Depoda uygulanmış kod veya doğrulanmış yapılandırma var.
- `[~]` Kısmi, yerel önizleme veya yalnızca istemci adaptörü var.
- `[ ]` Uygulanmadı.
- Bir ekran ancak tasarım, navigasyon, gerçek veri, yükleniyor/boş/hata durumları ve erişim kuralları tamamlanınca biter.

## Mevcut temel

### Mobil uygulama

- [x] Flutter uygulaması `apps/mobile` altında; Riverpod ve GoRouter kullanıyor.
- [x] Logo, wordmark, Android/iOS uygulama simgeleri, açılış ekranı ve camgöbeği/mavi/lacivert tema Websachat markasına uyarlandı.
- [x] Onboarding, giriş, kayıt ve parola sıfırlama ekranları var; üretim Supabase ayarları ayrıca doğrulanmalı.
- [x] Feed, keşfet, oluştur, mesajlar ve profil için sekmeli uygulama kabuğu var.
- [~] Feed, oluşturma, profil ve mesaj ekranları yerel önizleme ve sınırlı API adaptörlerini bir arada kullanıyor.
- [x] Sesli/görüntülü görüşme, oda koduyla katılma, arama daveti ve Agora/RealtimeKit adaptörleri var.
- [ ] Figma dosyasındaki 30 ekranın katman adı, görsel hedefi, durum varyantı ve Flutter rotası eşlemesi çıkarılmadı. Figma MCP, Starter plan araç çağrı sınırını bildirdi; ekran adı/tasarımı tahmin edilmedi.

### API ve veri

Üretim hedefi Cloudflare Worker (`services/workers-api`), Neon PostgreSQL, Supabase Auth ve Cloudflare R2'dir. `services/api` içindeki Axum servisi yedek/yerel yoldur; iki servis aynı API sözleşmesini izlemelidir.

Mevcut Worker/Axum uçları:

- [x] `GET /health`
- [~] `GET /v1/feed` — genel yayımlanmış gönderiler ve limit; sayfalama ile oturum sahibinin beğeni/kaydetme durumu eksik.
- [x] `GET /v1/profiles/me`, `PUT /v1/profiles/me`, `GET /v1/profiles/{handle}`
- [~] `POST /v1/posts` — metin gönderisi; medya bağlama, düzenleme/silme ve moderasyon eksik.
- [x] `POST /v1/media/upload-url`, `POST /v1/media/{id}/complete`, `GET /v1/media/{id}/url`, `DELETE /v1/media/{id}`
- [x] `POST /v1/calls`, `GET /v1/calls/status`, `POST /v1/calls/{id}/token`, `POST /v1/calls/{id}/end`
- [~] `GET /v1/realtime` WebSocket hub'ı; olay aktarımı var, kalıcı sohbet deposu ve üyelik denetimli teslimat yok.
- [ ] Yorum/beğeni/kaydetme/takip API'si, kalıcı DM/grup mesajı, bildirim, yayın/oda keşfi, cüzdan ve moderasyon/admin API'leri.

Neon çekirdek şemasında profil, medya, gönderi, yorum, beğeni, kaydetme, takip ve görüşme tabloları var. Tablonun bulunması, ilgili API veya mobil ekranın tamamlandığı anlamına gelmez.

## Figma'daki 30 ekranın uygulama planı

Figma içeriği açılınca bu bölümü gerçek ekran adları/node ID'leriyle doldur:

1. Figma MCP hesabının çağrı kotasını yükselt veya yenilenmesini bekle.
2. Dosya/sayfa ve tüm 30 ekranın adını, node ID'sini, ölçüsünü, bileşenlerini ve screenshot'ını çıkar. Ekranları kullanıcı akışlarına göre grupla; adından işlev uydurma.
3. `docs/SCREEN_IMPLEMENTATION_MATRIX.md` oluştur. Her satırda Figma node, ekran adı, Flutter route/widget, mevcut/yeni durumu, API uçları, DB varlığı, auth/rol, durum varyantları, uygulama durumu ve görsel kontrol bulunsun.
4. Prototip bağlantılarını incele; ortak token ve bileşenleri mevcut mobil tasarımla karşılaştır.
5. Ekranları veri bağımlılığına göre uygula; yükleniyor, boş, hata, çevrimdışı ve yetki yok durumlarını ekle.
6. Figma frame ile cihaz/emülatör görüntüsünü karşılaştır ve matriste kanıtla.

## Faz 0 — Tasarım ve ürün envanteri

- [x] Mobil uygulama, Rust servisleri, Worker, veri tabanı ve CI incelendi.
- [x] Websachat logosu mobil wordmark ve launcher ikonlarına uygulandı.
- [ ] Figma erişimini aç ve gerçek 30 ekran envanterini çıkar.
- [ ] 30 ekran–rota–API–şema eşlemesini matrise kaydet.
- [ ] Ekran prototip bağlantılarını ve kullanıcı akışlarını çıkar.

## Faz 1 — Tasarım sistemi ve uygulama kabuğu

- [x] Marka rengi ve logo uygulandı.
- [~] Tema tokenları var; Figma ölçüleri/tokenlarıyla karşılaştırılmalı.
- [ ] Ortak buton, kart, avatar, durum, form ve dialog bileşenlerini matris ihtiyacına göre tamamla.
- [ ] Erişilebilirlik, küçük ekran, klavye, tablet ve hareket azaltmayı kontrol et.

## Faz 2 — Kimlik ve profil

- [~] Supabase e-posta/parola giriş, kayıt ve parola kurtarma istemcisi var.
- [ ] Kayıt sonrası profil oluşturma ve kullanıcı adı uygunluk kontrolünü uçtan uca tamamla.
- [ ] E-posta doğrulama, parola yenileme ve deep link'i gerçek Supabase projesinde doğrula.
- [ ] Oturum kapatma, hesap silme, profil gizliliği ve veri dışa aktarma.
- [ ] Profil fotoğrafı ve profil istatistiklerini API'ye bağla.

## Faz 3 — Sosyal keşif ve içerik

- [~] Feed, keşfet, gönderi oluşturma ve profil için ekran/repository temeli var.
- [ ] Feed/keşfet ekranlarını Figma tasarımına göre güncelle.
- [ ] API: cursor pagination, takip akışı, arama, filtreler ve önerilen profiller.
- [ ] API: gönderiye medya bağlama, düzenleme/silme, beğeni aç/kapat, yorum ve kaydetme.
- [ ] API: takip/arkadaşlık isteği, takipçi listesi, gizli profil erişimi ve sunucu taraflı sayaç.
- [ ] İçerik raporu, görünürlük ve medya moderasyonu.

## Faz 4 — Mesajlar ve bildirimler

- [~] Yerel mesaj önizlemesi, bekleyen `ApiMessagesRepository` ve WebSocket hub'ı var.
- [ ] Konuşma/üyelik/mesaj/okundu şeması ve erişim kontrolleri.
- [ ] Kalıcı DM/grup REST API'si, sayfalama, idempotency, silme politikası.
- [ ] Üye denetimli WebSocket teslimatı, presence, yeniden bağlanma ve mesaj sıralaması.
- [ ] Bildirim kutusu, cihaz token kaydı, FCM/APNs bağlantısı.
- [ ] Engelleme, sessize alma, mesaj isteği ve spam sınırı.

## Faz 5 — Canlı yayın ve odalar

- [~] Görüşme tokenı/kotası API'si ve Agora/RealtimeKit adaptörleri var.
- [ ] Figma matrisindeki yayın, oda, davet ve katılımcı ekranlarını uygula.
- [ ] Yayın/oda metaverisi, keşif, katılımcı rolü ve moderatör yetkisi.
- [ ] Sağlayıcı webhook'ları ve beklenmeyen bağlantı sonlanması.
- [ ] Fiziksel cihazda kamera/mikrofon, arka plan ve ağ değişimi doğrulaması.

## Faz 6 — Cüzdan ve mağaza

- [ ] Coin/cüzdan defteri, mağaza makbuzu doğrulama ve geri ödeme.
- [ ] Hediye kataloğu, gönderim/alım, bakiye mutabakatı ve kötüye kullanım kontrolleri.
- [ ] VIP/abonelik, seviye, görev ve ödül; Apple/Google ödeme doğrulaması.
- [ ] Fiyat, ülke/para birimi ve iade politikasını ürün sahibi belirlesin.

## Faz 7 — Güvenlik, moderasyon ve yönetim

- [ ] İçerik/kullanıcı raporu, engelleme, itiraz ve moderasyon kuyruğu.
- [ ] Ayrı web admin paneli, RBAC, audit log ve yönetici oturumu.
- [ ] Rate limit, abuse kontrolleri, veri saklama/silme ve gizlilik metinleri.
- [ ] Güvenlik incelemesi, yedek geri yükleme denemesi ve olay müdahale kılavuzu.

## Faz 8 — CI ve canlıya geçiş

- [ ] GitHub Actions: Flutter analyze/test, Rust format/test, Worker derleme/doğrulama.
- [ ] Gerçek Android imzalama, AAB ve iOS imzalı dağıtım.
- [ ] Worker, Neon migration, Supabase redirect/SMTP ve R2 üretim ayarları.
- [ ] İzleme, hata raporu, sağlık alarmı ve rollback denemesi.
- [ ] Play Console/App Store Connect gizlilik, yaş derecesi, ekran görüntüsü ve mağaza metni.

## Tamamlanma ölçütü

30 ekranın her birinin gerçek Figma node ID'si ve Flutter rotası matriste bulunur. Ekran görsel karşılaştırmadan geçer. API kullanan ekran doğru auth ve hata davranışıyla entegre doğrulanır. Migration ve dağıtım ayarları belgelenir. Mock/yerel veriye dayanan ekran bitmiş sayılmaz.
