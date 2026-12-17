# Yol Haritası

Her aşama çalışan, test edilmiş ve belgelenmiş bir dilim bırakır. Bir özellik ancak gerçek veriyle ve hata durumlarıyla çalışıyorsa tamamlandı sayılır.

## Aşama 1 — Temel ve tasarım sistemi

- [x] Monorepo yapısı
- [x] Flutter uygulama iskeleti
- [x] Renk, tipografi, boşluk ve hareket tokenları
- [x] Açık/koyu tema ve sistem teması
- [x] Tema tercihinin kalıcılığı
- [x] Temel bileşenler: buton, avatar, ikon buton, yükleme iskeleti ve hata durumu
- [x] Mimari ve tasarım belgeleri

## Aşama 2 — İlk kullanıcı deneyimi

- [x] Üç sayfalı onboarding
- [x] Feed görünümü (önizleme verisi)
- [x] Beğeni, kaydetme ve yorum etkileşimleri (yerel)
- [x] Tema seçimi
- [ ] Gerçek kimlik doğrulama ekranları ve backend bağlantısı
- [ ] Kayıt, giriş, şifre sıfırlama, e-posta/telefon doğrulama
- [ ] Profil oluşturma ve ilgi alanları
- [ ] Keşfet, arama, profil, bildirimler
- [ ] Hikâyeler ve reels

## Aşama 3 — Backend çekirdeği

- [x] Rust/Axum servis iskeleti ve health endpoint'i
- [x] PostgreSQL çekirdek şeması (Neon)
- [ ] SQLx migration runner ve sürüm geçmişi
- [ ] Supabase Auth entegrasyonu: kayıt, giriş, e-posta/telefon doğrulama ve JWT doğrulama
- [ ] Kullanıcı, profil, takip
- [ ] Gönderi, yorum, beğeni, kaydetme
- [x] Cloudflare R2 medya bucket'ı (`websachat-media`, `EEUR`)
- [x] R2 bucket CORS politikası
- [ ] R2 presigned medya yükleme
- [ ] Feed sorgusu ve pagination
- [ ] Rate limit ve moderasyon temelleri

## Aşama 4 — Gerçek zamanlı

- [ ] WebSocket mesajlaşma
- [ ] Yazıyor, çevrimiçi, okundu
- [ ] Kalıcı bildirimler ve FCM
- [ ] Görüntülü görüşme sağlayıcı soyutlaması
- [ ] Agora token servisi
- [ ] Cloudflare RealtimeKit token servisi ve kota yönlendirmesi

## Aşama 5 — Medya ve video

- [ ] Reels akışı ve controller yaşam döngüsü
- [ ] Video yükleme, transcoding kuyruğu, thumbnail
- [ ] Hikâye izleme ve süre yönetimi
- [ ] Adaptif kalite ve önbellekleme

## Aşama 6 — Sertleştirme

- [ ] Performans profili ve bellek testleri
- [ ] Güvenlik incelemesi
- [ ] Erişilebilirlik denetimi
- [ ] Küçük/büyük ekran ve tablet
- [ ] Sentry, analitik, gizlilik akışları
- [ ] Mağaza hazırlığı

## Bilinen sınırlar

- Bu ortamda Android SDK ve fiziksel cihaz yok; mağaza derlemesi ve gerçek cihaz performans testi yapılmadı.
- Feed verisi önizleme amaçlıdır; gerçek kullanıcı veya sunucu verisi değildir.
- Rust API'nin ilk dilimi var ancak production deployment ve canlı uçtan uca test yok.
- Cloudflare R2 bucket'ı ve CORS hazır; presigned upload ve CDN yapılandırması yapılmadı.
- Görsel doğrulama widget testleriyle sınırlı; cihaz üzerinde ekran görüntüsü alınmadı.
