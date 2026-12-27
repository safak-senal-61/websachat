# Beyaz arayüz tasarımı

Varsayılan zemin beyaz. Yeni sürüm, eski koyu tema tercihini yeni tasarıma taşımadan açık temayla başlar. Kullanıcı ayarlardan görünüm seçebilir. Tema seçiminin saklanması testle doğrulanır.

Butonlar ekran çözünürlüğünde çizilen, yumuşak fırça şeridi biçimindedir. Köşeleri kesilmiş panel ve üçgen siluetler kullanılmaz. Kartlar yuvarlak beyaz yüzeylere, hafif renkli çerçevelere ve resimden ayrı metin alanlarına sahiptir.

Sekiz yeni resim `apps/mobile/assets/social/hd/` içinde bağımsız yüksek çözünürlüklü dosyalardır. Eski panolar ve `parts/` arşiv malzemesidir. Aktif marka, varsayılan avatarlar, oda kapakları, hediye kısayolu ve karşılama ekranı bu panolardan görsel kırpmaz. İkonlar ve rozetler vektörel çizilir. Üyelerin yüklediği fotoğraflar ve gönderileri değiştirilmez.

Alt menü beyaz, yuvarlak, gölgeli bir yüzeye sahiptir. Seçili ikonun rengi ve ölçeği animasyonla değişir. Kart girişleri ve basma geri bildirimi hareket azaltma ayarına uyar. Menü seçiminde yeni kısa pop sesi kullanılır. Mevcut ses açma-kapama ayarı geçerlidir. Bu ses efekti Sound ile üretildi ve `assets/sounds/navigation_pop.wav` olarak saklandı.

Ana ekranlar 390 × 844 mantıksal pikselde, 2 piksel oranında test verileriyle görüntülenir. Responsive testler 320 pikselden itibaren 1.0, 1.3 ve 1.6 metin ölçeğini kapsar. Gerçek cihazdaki ses seviyesi ve kare zamanları bu bulut ortamında ölçülmedi.

## Önceki tasarım notları arşivi

# Görseller ve sayfa yüzeyleri güncellemesi

Uygulama artık kaynak pano resimlerini çalışma anında kırpmaz. 164 ayrı şeffaf PNG, kaynak koordinatlarıyla birlikte `apps/mobile/assets/social/parts/` ve `parts.json` içinde bulunur. Varsayılan avatar yüksek çözünürlükte yeniden üretildi. Kullanıcı fotoğrafları değişmedi.

`SocialScaffold` hesap, içerik, çağrı ve sosyal sayfaların ortak zeminini çizer. `SocialDecoration` bu ekranlardaki kart ve panellere kesik köşeli geometri verir. Daire avatarlar ve fotoğraf alanları kendi geometrisini korur. Sayfa içerikleri, API işlemleri ve yönlendirmeleri mevcut sözleşmeleri kullanır. Bu değişiklik ekranların tamamının bilgi mimarisini yeniden yazmaz.

Kaynak panolardaki küçük ikonların özgün çözünürlüğü sınırlıdır. Şeffaflaştırma ayrıntı üretmez. Büyük gösterilecek diğer çizimler ayrıca yüksek çözünürlükte üretilmelidir.

# Websachat mobil arayüzü

Giriş yapan kullanıcı için başlangıç rotası `/feed`. Ana sayfa arkadaşları ve önerileri, dinleyici sayısına göre odaları, bildirim sayısını ve sosyal akışı sunucudan okur. Açık oda yoksa oda oluşturma seçeneği gösterilir. Çizimler yalnızca kapak ve varsayılan avatar olarak kullanılır.

- `apps/mobile/lib/social_ui/home.dart` ana sayfayı, `pages.dart` sayfa yaşam döngüsünü ve ortak API işlemlerini içerir.
- `lib/features/navigation/app_shell.dart` sekmeleri, yeni içerik menüsünü ve gerçek zamanlı bildirimleri yönetir.
- `lib/core/widgets/social_art.dart` içindeki koordinatlar `assets/social/` altındaki 1536 × 1024 boyutlu panolara aittir. Pano değiştiğinde kaynak dikdörtgenlerini de güncelleyin.
- Yeni kurulumda koyu lacivert zemin, pembe eylem düğmeleri ve Nunito yazı tipi kullanılır. Kaydedilen tema seçimi korunur.
- `test/social_ui/home_test.dart` dolu ve boş oda listelerini, `responsive_test.dart` küçük ekran ve büyütülmüş metin davranışını denetler.

## Servis kapsamı

Mobil uygulama `/v1/app/{fn}` sözleşmesini, mevcut oturumu, medya yükleyicisini, gerçek zamanlı istemciyi ve sesli görüşme motorunu kullanır. Oda oluşturma kanal bilgisini doğrudan iletir. Kanal eksikse `room_attach` çağrılır. `room_seat_lock` sunucuya kilit tercihini yazar. Mevcut SQL işlevleri bu tercihi oda verisinde döndürmez ve konuşmacı izni verirken uygulamaz.

## Önceki sürümün tasarım notları

Aşağıdaki bölüm eski sürümün arşividir. Eski Figma dosyaları ve test yolları artık kullanılmıyor.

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

- **Fraunces** yalnızca display ve büyük editoryal başlıklarda (`AppTypography.displayFamily`).
- **Inter** tüm arayüz, gövde ve etiket metinlerinde (`AppTypography.uiFamily`).
- **Manrope** logo, baş harf avatarı ve alt gezinme çubuğunda kullanılır.
- Türkçe karakterler fontlarda doğrulanmıştır.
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

### Akış, gönderi, mesajlar ve aramalar (s16–s23)

- `lib/figma/screens_feed_native.dart` içinde yerel Flutter düzeniyle yeniden yazıldı; JSON düzeni kullanılmıyor.
- Akış: mevcut gönderi kartları ve filtre çubuğu korunur; başlıkta yalnızca "Yeni gönderi" eylemi vardır.
- Gönderi oluştur: yazar satırı, metin alanı, fotoğraf önizlemesi / kaldırma, "Fotoğraf" ve "Video" satırları, sabit "Paylaş" eylemi.
- Gönderi ve yorumlar: gönderi gövdesi, ayırıcılı yorum listesi ve sabit yorum alanı.
- Mesajlar: arama, filtre çipleri, ayırıcılı sohbet satırları; okunmamış sayısı vurgulu. Okunmamış / Aramalar sekmeleri için boş durumlar korunur.
- Birebir sohbet: kişi başlığı, sesli ve görüntülü arama düğmeleri, ortak `MessageBubble` balonları, sesli mesaj oynatma ve emoji / mikrofon / gönder alanı.
- Gelen arama, sesli arama ve görüntülü arama: sakin tek odaklı düzen, mevcut yanıtlama ve bitirme bağlantıları.

### Bildirimler, profil, cüzdan, ayarlar ve güvenlik (s24–s30)

- `lib/figma/screens_account_native.dart` içinde yerel Flutter düzeniyle yeniden yazıldı; JSON düzeni kullanılmıyor.
- Bildirimler: filtre çipleri, ortak `NotificationItem` satırları, tümünü okundu işaretleme.
- Profil: mevcut profil gövdesi korunur; üst çubukta bildirim ve ayarlar eylemleri.
- Profili düzenle: fotoğraf satırı ve değiştirme, tek sütun alanlar, sabit kaydetme eylemi.
- Arkadaşlar: arama, sekmeler, ayırıcılı kişi satırları, mesaj / ekle / kabul et eylemleri, davet bağlantısı paylaşımı.
- Cüzdan: bakiye bloğu, "Günlük ücretsiz jeton" satırı, işlem geçmişi. Çalışmayan jeton satın alma paketleri kaldırıldı.
- Ayarlar: hesap ve uygulama bölümleri, ayırıcılı satırlar, tema / dil / yardım ve çıkış eylemleri.
- Güvenlik merkezi: şikâyet formu, engellenen hesaplar ve topluluk kuralları satırları, sabit gönderme eylemi.

Tüm s01–s30 JSON ekranları artık yerel Flutter düzeni kullanır.

### Görüntülü Eşleş (`/match`)

- Faz 5'te editoryal düzene taşındı; eski mor/neon palet kaldırıldı.
- Üst çubuk: geri, başlık, hediye ve şikâyet eylemleri.
- Aday sahnesi: kenarlıksız 4:5 medya, ad, kullanıcı adı, biyografi ve etiket satırı.
- "Sonraki", takip ve "Görüntülü bağlan" eylemleri; aday yokken `EmptyState`, yüklenirken iskelet, hata `InlineNotice`.
- Canlı görüntülü aramada kontroller siyah yarı saydam katmanla video üzerinde kalır; gradyan ve `ShaderMask` kaldırıldı.

## Görsel varlıklar ve temizlik (Faz 5)

- Büyük kapak görselleri WebP biçiminde paketlenir (`night_frequency.webp`, `studio_night.webp`, `city_sound.webp`, `websachat_logo.webp`). Toplam boyut yaklaşık 5,4 MB azaldı.
- Kart ve liste görselleri `cacheWidth` ile daha küçük çözünürlükte çözülür.
- Rotası olmayan eski ekran dosyaları kaldırıldı (`login_screen`, `register_screen`, `onboarding_screen`, `explore_screen`, `feed_screen`, `social_screens`, `post_card`, `comment_sheet`). Onboarding anahtarı `onboarding_keys.dart` içinde.
- Tüm erişilebilir 45 ekran, 320 dp genişlikte, 1.0 / 1.3 / 1.6 yazı ölçeğinde, açık ve koyu temada taşma olmadan açılır (`test/figma/responsive_test.dart`).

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
