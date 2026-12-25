# Websachat Tasarım Sistemi

## Yön

Websachat'in görsel dili **sıcak kâğıt + mürekkep + kiremit** üzerine kurulu. Amaç, içeriği bir kart galerisinin içine hapsetmek değil; fotoğrafa, videoya ve metne nefes alan bir sahne vermek.

Tasarım referansları moda editoryallerinden ve bağımsız dergi düzenlerinden geliyor. Sosyal ürün alışkanlıkları korunuyor, fakat yüzeyler sakin, tipografi karakterli ve vurgular ölçülü.

### Yapılmayacaklar

- Mor/menekşe varsayılan tema, neon vurgular, cam efektleri.
- Her ekranda gradient, her içerikte yuvarlatılmış kart ve gölge.
- Aynı kart düzeninin ekran boyunca tekrarı.
- Süs olsun diye hareket eden bileşenler.
- Web dashboard estetiğinin mobil uygulamaya taşınması.

## Renk

Renkler `WebsachatColors` tema uzantısında tutulur. Ekranlarda sabit renk kullanılmaz.

| Token | Açık tema | Koyu tema | Kullanım |
| --- | --- | --- | --- |
| background | `#F6F3EC` | `#0C0D0B` | Sayfa zemini |
| surface | `#FCFAF4` | `#141512` | Yükseltilmiş yüzey |
| surfaceElevated | `#FFFFFF` | `#1B1D18` | Seçili ve geçici yüzeyler |
| card | `#FFFDF8` | `#171814` | Nadir kart kullanımı |
| textPrimary | `#171714` | `#F1EEE6` | Ana metin |
| textSecondary | `#66645C` | `#A8A69D` | İkincil metin |
| textDisabled | `#A3A096` | `#66675F` | Pasif durum |
| border | `#DED9CD` | `#2B2D26` | Kontrol kenarları |
| divider | `#E9E4D9` | `#23251F` | İnce ayırıcılar |
| accent | `#C44727` | `#F17855` | Beğeni, aktif işaret, nadir vurgu |
| strong | `#171714` | `#F1EEE6` | Yüksek kontrast buton zemini |
| onStrong | `#F6F3EC` | `#141512` | Yüksek kontrast buton metni |
| success | `#2E6B4F` | `#7FC7A3` | Başarı |
| warning | `#8A5A12` | `#E2B15F` | Uyarı |
| error | `#B3261E` | `#FF8A80` | Hata |
| info | `#2C5E7A` | `#8CC5DF` | Bilgi |

Accent, arayüzün tamamını boyamaz. Beğeni, odak halkası, aktif sekme işareti ve tek birincil vurgu için kullanılır. Birincil butonlarda `strong / onStrong` çifti kullanılır; böylece koyu temada da kontrast korunur.

## Tipografi

- **Fraunces** yalnızca display ve büyük editoryal başlıklarda.
- **Manrope** tüm arayüz, gövde ve etiket metinlerinde.
- Türkçe karakterler iki fontta da doğrulanmıştır.
- Fontlar uygulama içinde paketlenmiştir; çalışma anında indirilmez.

Ölçek:

| Rol | Boyut / satır yüksekliği | Ağırlık |
| --- | --- | --- |
| displayLarge | 44 / 46 | 600 |
| displayMedium | 36 / 40 | 600 |
| headlineLarge | 30 / 34 | 600 |
| headlineMedium | 26 / 30 | 600 |
| titleLarge | 20 / 26 | 700 |
| titleMedium | 17 / 23 | 650 |
| bodyLarge | 16 / 24 | 450 |
| bodyMedium | 15 / 22 | 450 |
| labelLarge | 14 / 18 | 650 |
| labelSmall | 12 / 16 | 600 |
| caption | 12 / 16 | 500 |

Display stilleri Fraunces'tır; negatif harf aralığı yalnızca büyük boyutlarda kullanılır.

## Boşluk ve biçim

- 4 tabanlı ölçek: 4, 8, 12, 16, 20, 24, 32, 40, 48, 64.
- Ekran yatay boşluğu: telefonlarda 20, geniş ekranlarda 32.
- Dokunma hedefi en az 48 dp.
- Köşe yarıçapı: kontrol 12, medya 16, büyük yüzey 20. Her bileşen yuvarlatılmaz.
- Gölge yalnızca gerçekten yüzen katmanlarda; feed kartları gölge kullanmaz.
- Feed ayırıcısı 1 px `divider`; kart yerine editoryal ritim.

## İmza düzenler

### Feed

- Tam genişlik medya, kenarlıksız.
- Gönderi başlığında 32 dp baş harf avatarı, kullanıcı adı ve zaman.
- Eylem satırında yalnızca çalışan eylemler: beğeni, yorum, kaydetme.
- Beğeni sayısı eylem satırının altında, güçlü ama küçük.
- Gönderiler arasında 1 px ayırıcı ve geniş dikey boşluk.

### Onboarding

- Üç sayfa, her sayfada tek bir düşünce.
- Büyük Fraunces başlık, kısa Manrope açıklama, sayfa göstergesi.
- Süs illüstrasyonu yerine tipografi ve ince çizgi kompozisyonu.
- Hareket yalnızca sayfa geçişinde ve girişte.

### Onboarding ve hesap (s01–s04)

- `lib/figma/screens_auth.dart` içinde yerel Flutter düzeniyle yeniden yazıldı; JSON düzeni kullanılmıyor.
- Her ekranda tek düşünce: küçük etiket, Fraunces başlık, kısa açıklama, sabit birincil eylem.
- Kart yerine ince çizgi satırları: karşılama özellik listesi ve ilgi alanı seçenekleri.
- Hesap adımları iki parçalı ilerleme çizgisi ve tek adım başlığı gösterir.
- Giriş/parola ve kullanıcı adı doğrulaması, iki adımlı kayıt ve ilgi alanı kaydı aynı mevcut işlevleri çağırır.
- Google/telefon girişi gibi çalışmayan girişler kaldırıldı.

### Keşfet ve odalar (s05–s10)

- `lib/figma/screens_discover_native.dart` içinde yerel Flutter düzeniyle yeniden yazıldı; JSON düzeni kullanılmıyor.
- Keşfet ve Odalar sekmeleri: büyük başlık, arama alanı, yatay filtre çipleri, tek öne çıkan oda bloğu ve ayırıcılı oda satırları. Kart yığını yok.
- Görüntülü Eşleş satırı gradient yerine tek renkli sakin bir vurgu kullanır.
- Sesli oda: üst çubuk, sahne ve dinleyici avatarları, ayırıcılı sohbet akışı, sabit mesaj alanı ve mikrofon / el kaldır kontrolleri. Sunucu menüsü, parti oyunları, hoparlör ve oda yönetimi bağlantıları korunur.
- Oda kur: tek sütun form, ayırıcılı ayar satırları (kapasite, görünürlük, sohbet) ve sabit birincil eylem.
- Oda yönetimi: sahip bloğu ve ayırıcılı yönetim satırları; kapatma eylemi hata rengiyle ayrılır.
- Oda seviyesi: büyük seviye numarası, ilerleme çubuğu, avantaj satırları ve günlük görev ilerlemeleri.
- Boş durumlar `EmptyState`, hata ve bilgi mesajları `InlineNotice` ile gösterilir.

### Canlı yayın, kısa videolar ve hediyeler (s11–s15)

- `lib/figma/screens_live_native.dart` içinde yerel Flutter düzeniyle yeniden yazıldı; JSON düzeni kullanılmıyor.
- Canlı yayın keşfi: büyük başlık, filtre çipleri, tek öne çıkan yayın bloğu, ayırıcılı diğer yayın satırları. Alt gezinme şeridi çalışan sekme bağlantılarını korur.
- Canlı izleme: yayıncı satırı ve takip düğmesi, canlı durum etiketi, gerçek video yüzeyi (yoksa "Yayıncı bekleniyor…" yer tutucusu), izleyici sayısı, ayırıcılı sohbet ve sabit mesaj alanı.
- Yayın kurulumu: mevcut stüdyo görseliyle kamera önizleme, mikrofon / kamera / çevir kontrolleri, ayırıcılı kategori ve görünürlük satırları, sabit "Yayını başlat" eylemi.
- Kısa videolar: mevcut gece görseliyle dikey medya, sahip ve takip düğmesi, başlık, açıklama, ses bilgisi ve beğeni / yorum / paylaşım satırı. Çalışmayan ek düğme eklenmedi.
- Hediyeler: alıcı ve bakiye satırı, filtre çipleri, ortak `GiftItem` karolarından 3 sütunlu ızgara, adet seçimi ve toplam jeton bilgisi. `gift_send` çağrısı aynı kaldı.

### Profil ve diğer modüller

Henüz uygulanmadı. Aynı kurallar geçerli: içerik önce, kart yığını değil.

## Hareket

Tüm hareket `lib/core/motion/motion_system.dart` içindeki `MotionSpec` üzerinden gelir. Ekranlar ve ortak bileşenler süre, eğri ve giriş efektlerini oradan okur.

- Süre: kısa 160 ms, standart 240 ms, vurgu 320 ms, sayfa 300 ms.
- Eğri: `emphasized` (Cubic 0.2, 0, 0, 1), `spring` (hafif aşmalı, dokunma onayı), `springSoft` (kart ve sayfa kayması), `exit`.
- `RevealOnMount` / `StaggeredReveal`: kart, liste satırı ve bölümler için fade + kısa kayma girişi. Liste öğeleri 35 ms adımlarla en fazla 10 adım geciktirilir.
- `Pressable`, `PrimaryButton`, `SecondaryButton`, `FloatingNavigation`, `AnimatedIconButton`, `GiftItem`, `NotificationItem`: basınca yaylı küçülme, seçim değişiminde yaylı ölçek ve renk geçişi.
- `ProfileAvatar`: isteğe bağlı `Hero` etiketi ve yumuşak halka geçişi.
- `MotionFeedback`: seçim, başarı ve hata için haptik geri bildirim. `ShakeOnTrigger` geçersiz girdide sarsar. `TypingDots` yazıyor göstergesidir.
- Sayfa geçişleri `core/theme/route_transitions.dart` içinde rota adına göre seçilir: fade through, shared axis (dikey ve ölçekli), yukarı kayma (yaylı), media zoom ve yana kayma.
- Veri listeleri (JSON ekranları dahil) `FigmaList` → `revealed(index)` → `StaggeredReveal` zinciriyle kısa gecikmeli belirir.
- Beğeni: ikon ve sayı yaylı ölçekle değişir; çift dokunuş kalp patlaması korunur.
- `MediaQuery.disableAnimations` açıksa tüm dekoratif hareketler ve geçiş kaymaları kapanır; işlevsel geri bildirim korunur.
- 60 FPS hedefi; ağır blur, sürekli gölge animasyonu ve gereksiz rebuild yok.

## Erişilebilirlik

- Anlamlı `Semantics` etiketleri; ikon butonlarda araç ipucu ve etiket.
- Kontrast: metin için en az 4.5:1, büyük metin için 3:1.
- Sistem yazı ölçeği desteklenir; sabit yükseklikle metin kırpılmaz.
- SafeArea, çentik ve klavye açılması hesaba katılır.
- Renk tek başına durum taşımaz; ikon ve metin eşlik eder.

## Tasarım kalite kapısı

Her ekran için:

1. Jenerik AI dashboard görünümü var mı?
2. Gereksiz gradient, gölge veya yuvarlatılmış kart var mı?
3. Tipografi ve boşluk ölçeği tutarlı mı?
4. Açık ve koyu tema ayrı ayrı okunuyor mu?
5. Küçük ekran ve büyük yazıda taşma var mı?
6. Her görünür eylem gerçekten çalışıyor mu?
7. Hareket amaca hizmet ediyor mu?
8. Ekran okuyucuyla anlamlı mı?
