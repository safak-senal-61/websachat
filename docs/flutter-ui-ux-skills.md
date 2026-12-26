# Flutter UI/UX Beceri Yapılandırması

Websachat'in Flutter arayüz çalışmaları için kurulan ajan becerileri, kurulum yöntemi,
doğrulama sonuçları ve kullanım kuralları. Son doğrulama: 26 Aralık 2026.

## Kurulum yöntemi

Beceriler açık Agent Skills standardındaki (`SKILL.md`) paketler olarak `npx skills` ile
kuruldu. Hedef dizin `.agents/skills/` (taşınabilir, 49 ajan tarafından okunur); Claude Code
için `.claude/skills/` altında aynı klasörlere symlink bırakıldı. Sürüm sabitleri
`skills-lock.json` içinde kaynak commit'i ve içerik özetiyle tutulur.

```bash
npx skills add musabekisakov-imj/flutter-design-engineer --yes
npx skills add kamranbekirovyz/skills --yes
npx skills add nextlevelbuilder/ui-ux-pro-max-skill --skill ui-ux-pro-max --yes
npx skills add flutter/agent-plugins --skill flutter-build-responsive-layout --yes
```

### Node sürümü notu

`skills` CLI 1.12.2, Node 22 ve üzerini istiyor (uyarı olarak `EBADENGINE`). Bu ortamda Node
20.20.2 var. CLI dosyaları eksiksiz yazıyor, güvenlik değerlendirmesini yapıyor ve
`skills-lock.json` kaydını oluşturuyor; ancak son adımda `Map.groupBy is not a function`
hatasıyla çıkıyor ve "Installation failed" yazıyor. Yani hata mesajı kurulumun kendisine değil,
CLI'nin kapanış adımına ait. Kurulum bu yüzden elle doğrulandı (aşağıya bakın). Node 22 olan bir
makinede `npx skills check` ile güncelleme durumu kontrol edilebilir.

## Kurulan beceriler

| Beceri | Kaynak | Commit | Dosya | Durum |
| --- | --- | --- | --- | --- |
| flutter-design | musabekisakov-imj/flutter-design-engineer | 9355c1ab | 7 | Kuruldu, doğrulandı |
| flutter-audit | musabekisakov-imj/flutter-design-engineer | 9355c1ab | 8 | Kuruldu, doğrulandı |
| flutter-design-system | musabekisakov-imj/flutter-design-engineer | 9355c1ab | 13 | Kuruldu, doğrulandı |
| flutter-implementation | musabekisakov-imj/flutter-design-engineer | 9355c1ab | 9 | Kuruldu, doğrulandı |
| flutter-motion | musabekisakov-imj/flutter-design-engineer | 9355c1ab | 6 | Kuruldu, doğrulandı |
| flutter-accessibility | musabekisakov-imj/flutter-design-engineer | 9355c1ab | 6 | Kuruldu, doğrulandı |
| flutter-visual-qa | musabekisakov-imj/flutter-design-engineer | 9355c1ab | 6 | Kuruldu, doğrulandı |
| flutter-improve-design | kamranbekirovyz/skills | 4ef7fe2c | 3 | Kuruldu, doğrulandı |
| flutter-ui-essentials | kamranbekirovyz/skills | 4ef7fe2c | 1 | Kuruldu, doğrulandı |
| flutter-build-responsive-layout | flutter/agent-plugins | 45253851 | 1 | Kuruldu, doğrulandı |
| ui-ux-pro-max | nextlevelbuilder/ui-ux-pro-max-skill | 990fab94 | 100 | Kuruldu, doğrulandı |

Kurulum güvenlik değerlendirmesi: tüm becerilerde üretim riski "Safe", Socket "0 alerts".
Snyk tarafında `flutter-improve-design` "Medium" (2 bulgu) olarak işaretli; incelemesinde
becerinin katalog makalelerini `curl` ile ham olarak çekmesinden kaynaklandığı görüldü,
dosya sistemi veya kimlik bilgisi erişimi yok.

### Doğrulama

```bash
find .agents/skills -name SKILL.md | wc -l          # 11
python3 -c "import json;print(len(json.load(open('skills-lock.json'))['skills']))"  # 11
```

Her `SKILL.md` YAML başlığında `name` ve `description` taşıyor; `name` değerleri klasör
adlarıyla eşleşiyor. `ui-ux-pro-max` 100 dosyayla (veri setleri, referanslar, betikler) geldi,
diğerleri 1-13 dosya arasında.

## Kurulamayan beceri ve alternatifi

`noumanzindani/mobile-app-ui-ux-pro-max` deposu GitHub API'de **404 Not Found** dönüyor;
genel aramada da erişilebilir bir kopyası yok. Kurulmadı. Yerine iki maintained alternatif
kullanılıyor:

- `nextlevelbuilder/ui-ux-pro-max-skill` → `ui-ux-pro-max` (tasarım zekâsı, `data/stacks/flutter.csv`
  içinde Flutter'a özgü doğrulanmış kurallar var).
- `flutter/agent-plugins` → `flutter-build-responsive-layout` (resmî Flutter ekibi deposu,
  uyarlanabilir yerleşim).

## Websachat bağlamı ve sınırlar

Ürün premium bir sosyal ağ: akış, profiller, keşfet, arama, takipçiler, doğrudan mesaj,
sesli odalar, görüntülü arama, canlı yayın, sanal hediyeler, cüzdan, VIP, bildirimler, ayarlar.
Oyunlar ve mini oyunlar bu kapsamda değil; ileride ayrı bir genişleme.

Kimlik özgün: WePlay'in arayüzü, markası ve varlıkları kopyalanmaz. Mor ağırlıklı tema,
aşırı gradyan, aşırı glassmorphism, tekrar eden büyük kartlar, her yerde varsayılan Material
butonları ve gereksiz animasyonlar kabul edilmez.

## Projeye özgü sabitler

Beceriler bu sabitlere uymak zorunda; kendi desenlerini dayatmamalı:

- İçe aktarma: `package:material_ui/material_ui.dart` (Flutter'ın `material.dart`'ı değil).
- Renk ve tip: `context.colors` (`WebsachatColors`), `context.text`.
- Boşluk ve köşe: `AppSpacing`, `AppRadii`.
- Hareket: `MotionSpec`, `MotionFeedback`, `RevealOnMount`, `StaggeredReveal`; hareket azaltma
  ayarına saygı zorunlu.
- Buton ailesi: `PremiumButton`, `PremiumIconButton` (`lib/core/widgets/premium_button.dart`).
- Varlıklar: `assets/ui/buttons`, `assets/ui/badges`, `assets/ui/avatars`,
  `assets/ui/illustrations`, `assets/ui/backgrounds`, `assets/sounds`.
- Ses: `UiSounds` (`lib/core/audio/ui_sounds.dart`), ayarlardan kapatılabilir.
- Doğrulama: `flutter pub get`, `flutter analyze`, `flutter test` (CI'da ayrıca APK derlemesi).

## Beceri yönlendirmesi

| İş | Beceri |
| --- | --- |
| Ürün niyeti, yön, ekran akışı tasarımı | flutter-design |
| Mevcut arayüzün teşhisi (düzenleme yapmadan) | flutter-audit |
| Tasarım tokenları, tema, bileşen sözleşmeleri | flutter-design-system |
| Onaylanmış arayüzün kodu | flutter-implementation |
| Geçişler, mikro etkileşimler, hareket denetimi | flutter-motion |
| Semantik, odak, yazı ölçekleme, RTL | flutter-accessibility |
| Ekran görüntüsü, golden, kırılım karşılaştırması | flutter-visual-qa |
| Kırılım ve uyarlanabilir yerleşim | flutter-build-responsive-layout |
| Kod incelemesi ve iyileştirme planı | flutter-improve-design |
| Form, klavye, tarih/sayı biçimi, görsel yükleme detayları | flutter-ui-essentials |
| Renk/omurga/stil araştırması, palet ve tip eşleşmesi | ui-ux-pro-max (yalnızca tasarım zekâsı) |

## Örtüşmeler ve çözümü

- `flutter-design` ile `flutter-improve-design`: ilki sıfırdan tasarım/redesign akışını yönetir,
  ikincisi mevcut kodu inceleyip plan çıkarır. Yeni ekran için `flutter-design`, mevcut ekranı
  iyileştirmek için `flutter-improve-design` kullanılır; ikisi aynı iş için birlikte çağrılmaz.
- `flutter-audit` ile `flutter-visual-qa`: audit kaynak ve deneyim teşhisi yapar, visual-qa
  render edilmiş kanıtı (ekran görüntüsü, golden) denetler. Teşhis sonrası kanıt gerekiyorsa
  sırayla kullanılır.
- `flutter-build-responsive-layout` ile `flutter-design`/`flutter-implementation` içindeki
  uyarlanabilir bölümler: yerleşim kararı için resmî Flutter becerisi, tasarım akışının parçası
  olarak `flutter-design` esastır. Aynı ekranda ikisini birden çalıştırmak gerekmez.
- `ui-ux-pro-max` ile `flutter-design-system`: token ve bileşen sözleşmesi için
  `flutter-design-system` tek yetkili; `ui-ux-pro-max` yalnızca araştırma ve palet/tip fikri
  için danışılır, kod deseni üretmez.

## Web'e özgü kısıt

`ui-ux-pro-max` çok platformlu bir beceri; içinde HTML, Tailwind, React, GSAP, banner ve slayt
üretimi gibi web varlıkları var. Websachat mobil Flutter uygulaması olduğu için bu bölümler
kullanılmaz. Bu projede yalnızca tasarım zekâsı verisi (`data/`, özellikle
`data/stacks/flutter.csv`), palet/tip önerileri ve UX kuralları okunur. Web'e özgü yerleşim,
CSS veya animasyon desenleri Flutter ekranlarına taşınmaz.

## Önerilen çalışma sırası

1. `ui-ux-pro-max` — tasarım yönü ve referans araştırması (yalnızca veri).
2. `flutter-design-system` — token, tema ve bileşen sözleşmeleri.
3. `flutter-design` — ekran akışı ve durum modellemesi.
4. `flutter-build-responsive-layout` — kırılım ve uyarlanabilir yerleşim kararları.
5. `flutter-implementation` — kod.
6. `flutter-motion` — hareket ve etkileşim.
7. `flutter-accessibility` — erişilebilirlik denetimi.
8. `flutter-visual-qa` — render edilmiş kanıtla görsel denetim.
9. `flutter-audit` / `flutter-improve-design` — mevcut ekranların iyileştirmesi gerektiğinde.

`flutter-ui-essentials` kod yazılmadan önce, günlük ayrıntıların ilk denemede doğru çıkması için
çağrılır.
