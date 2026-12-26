# Websachat — ajan çalışma kuralları

Premium bir Flutter sosyal ağ uygulaması. Mobil uygulama `apps/mobile` altında.

## Beceriler

`.agents/skills/` altında 11 Flutter UI/UX becerisi kurulu; ayrıntı ve yönlendirme tablosu
`docs/flutter-ui-ux-skills.md` içinde. İşe başlamadan önce ilgili `SKILL.md` dosyasını oku.

| İş | Beceri |
| --- | --- |
| Yeni ekran tasarımı | `flutter-design` |
| Mevcut ekran teşhisi | `flutter-audit` |
| Token, tema, bileşen sözleşmesi | `flutter-design-system` |
| Arayüz kodlama | `flutter-implementation` |
| Hareket ve etkileşim | `flutter-motion` |
| Erişilebilirlik | `flutter-accessibility` |
| Render edilmiş görsel denetim | `flutter-visual-qa` |
| Uyarlanabilir yerleşim | `flutter-build-responsive-layout` |
| İyileştirme planı | `flutter-improve-design` |
| Form ve günlük UI ayrıntıları | `flutter-ui-essentials` |
| Tasarım yönü araştırması | `ui-ux-pro-max` (yalnızca veri) |

## Proje sabitleri

- İçe aktarma `package:material_ui/material_ui.dart`; Flutter'ın `material.dart`'ı kullanılmaz.
- Renk ve tip `context.colors` / `context.text`; boşluk `AppSpacing`, köşe `AppRadii`.
- Hareket `MotionSpec` ve `MotionFeedback` üzerinden; hareket azaltma ayarına saygı zorunlu.
- Butonlar `PremiumButton` / `PremiumIconButton`; varsayılan Material butonu kullanılmaz.
- Sesler `UiSounds` üzerinden; ayarlardan kapatılabilir olmalı.

## Sınırlar

- WePlay'in arayüzü, markası ve varlıkları kopyalanmaz; Websachat kimliği özgün kalır.
- Oyun, mini oyun ve oyun gezinmesi bu aşamada yok.
- Mor ağırlıklı tema, aşırı gradyan, aşırı glassmorphism, tekrar eden büyük kartlar ve gereksiz
  animasyon kullanılmaz.
- Web'e özgü desenler (HTML, CSS, Tailwind, GSAP) Flutter ekranlarına taşınmaz.
- Paket sürümleri uydurulmaz; `pubspec.yaml` ve `pubspec.lock` neyi söylüyorsa o geçerlidir.
- Ağır Dart dosyaları oluşturulmaz; sabit ekran ölçülerine güvenilmez.

## Doğrulama

```bash
cd apps/mobile
flutter pub get
flutter analyze
flutter test
```

Görsel kalite yalnızca kaynak koda bakılarak onaylanmaz; render edilmiş ekran görüntüsü veya
golden kanıtı gerekir. Sürüm derlemesi GitHub Actions'ta `Flutter Android Build` iş akışıyla
alınır; başarısız bir komutu başarılı diye raporlamayın.
