# KVKK / GDPR Veri İşleme Envanteri (ROPA)

Bu belge, websachat.com üzerinde işlenen kişisel verilerin kayıt altına alınması
için hazırlanmış bir envanter taslağıdır. KVKK m.16 ve GDPR m.30 kapsamındaki
kayıt yükümlülüğü için temel alınabilir; ancak hukuki geçerlilik kazanması için
bir hukuk uzmanı tarafından gözden geçirilmelidir.

Son güncelleme: 2026-12-21
Veri sorumlusu: websachat (iletişim adresi sitedeki gizlilik sayfasında)
İşleme lokasyonu: Avrupa Birliği / Türkiye sınırları içindeki barındırma
(Cloudflare Pages + kenar fonksiyonları)

## 1. İşleme faaliyetleri

| # | Faaliyet | Veri kategorisi | İlgili kişi | Hukuki sebep | Saklama | Alıcı |
|---|----------|-----------------|-------------|--------------|---------|-------|
| 1 | Üyelik ve kimlik doğrulama | E-posta, parola özeti (PBKDF2), görünen ad, yaş aralığı | Üyeler | Sözleşmenin kurulması/ifası (KVKK m.5/2-c, GDPR m.6/1-b) | Üyelik süresince + hesap silmede 30 gün | Barındırma sağlayıcı |
| 2 | yaş doğrulama | Doğum tarihi veya yaş aralığı beyanı | Üyeler | Yasal yükümlülük + çocukların korunması | Üyelik süresince | — |
| 3 | Sesli/görüntülü görüşme | Oturum meta verisi (kanal kimliği, süre, katılımcı sayısı); ses/görüntü içeriği uçtan uca taşınır, kaydedilmez | Görüşme yapan üyeler | Sözleşmenin ifası | Meta veri 90 gün | Agora (ses/görüntü altyapısı) |
| 4 | Moderasyon ve güvenlik | Rapor kaydı, mesaj metni parçacığı, ihlal geçmişi, IP | Üyeler, ziyaretçiler | Meşru menfaat (KVKK m.5/2-f, GDPR m.6/1-f) — güvenli hizmet | İhlal kaydı 180 gün, rapor 90 gün | — |
| 5 | Çerez tercihi ve ölçüm | Tercih kaydı (yerel depolama), onay sonrası sayfa görüntüleme verisi | Ziyaretçiler | Açık rıza (KVKK m.5/1, GDPR m.6/1-a) | Tercih 12 ay, ölçüm verisi 14 ay | Cloudflare Web Analytics |
| 6 | Destek ve iletişim | E-posta içeriği, talep kaydı | Başvuru sahipleri | Meşru menfaat / sözleşme | 24 ay | — |
| 7 | Yönetici erişimi | Yönetici e-postası, TOTP cihaz kimliği, oturum kaydı, yedek kod özetleri | Yönetici | Meşru menfaat — hizmet güvenliği | Oturum 30 dk, erişim kaydı 365 gün | — |
| 8 | Ödeme (varsa) | Ad, fatura adresi, işlem kimliği (kart verisi işlenmez) | Abone üyeler | Sözleşmenin ifası | 10 yıl (vergi mevzuatı) | Ödeme kuruluşu |

## 2. Veri akışları

1. Ziyaretçi → Cloudflare kenarı (IP, user-agent, istek yolu) → erişim günlüğü.
2. Üye → uygulama sunucusu (kimlik doğrulama, oda eşleştirme) → veritabanı.
3. Üye ↔ Agora (ses/görüntü taşıma; içerik sunucuda saklanmaz).
4. Ziyaretçi → Cloudflare Web Analytics (yalnızca çerez onayı verildiyse).
5. Yönetici → yönetim paneli (TOTP + cihaz bağlama) → denetim günlüğü.

## 3. Yurt dışına aktarım

Ses/görüntü altyapısı ve kenar ağ hizmetleri yurt dışında sunucu barındırabilir.
Aktarım gerekiyorsa KVKK m.9 kapsamında standart sözleşme veya açık rıza,
GDPR kapsamında SCC / Adequacy Decision dayanağı belgelenmelidir. Bu madde
hukuk incelemesinde önceliklidir.

## 4. İlgili kişi hakları

- Verilere erişim, düzeltme, silme (KVKK m.11, GDPR m.15-17).
- İşlemeye itiraz ve kısıtlama (GDPR m.18, m.21).
- Veri taşınabilirliği (GDPR m.20).
- Rıza geri alma: çerez tercihi her zaman panelden değiştirilebilir.

Başvuru kanalı: gizlilik sayfasındaki iletişim adresi. Yanıt süresi: en fazla
30 gün (KVKK m.13) / 1 ay (GDPR m.12).

## 5. Teknik ve idari tedbirler

- Parolalar PBKDF2 ile özetlenir; düz metin saklanmaz.
- Yönetici erişimi TOTP, tek kullanımlık yedek kod ve cihaz bağlama ile korunur.
- Oturumlar 30 dakika hareketsizlikte düşer; oturum kimliği sekme kapanınca silinir.
- Tüm sayfalarda CSP, HSTS, X-Frame-Options, Referrer-Policy ve
  Permissions-Policy başlıkları uygulanır.
- Ölçüm betikleri yalnızca çerez onayından sonra yüklenir.
- Yönetici işlemleri denetim günlüğüne yazılır; günlük dışa aktarılabilir.

## 6. Açık noktalar (hukuk incelemesi gerekli)

- [ ] Veri sorumlusu tüzel kişilik bilgisi ve VERBİS kaydı gerekip gerekmediği.
- [ ] Yurt dışı aktarım için standart sözleşme metninin imzalanması.
- [ ] Çerez politikasının ölçüm sağlayıcısının güncel saklama süresiyle eşlenmesi.
- [ ] 18 yaş altı kullanıcı politikası ve veli onayı akışı.
- [ ] İhlal bildirim prosedürü (72 saat kuralı) ve sorumlu kişi ataması.
- [ ] Alt işleyen listesinin (Cloudflare, Agora, e-posta sağlayıcı) sözleşmelerle
      eşleştirilmesi.

## 7. Bakım

Bu envanter yeni bir veri kategorisi, yeni bir alt işleyen veya yeni bir ürün
özelliği eklendiğinde güncellenmelidir. Gözden geçirme sıklığı: 6 ay.
