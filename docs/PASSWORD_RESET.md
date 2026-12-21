# Şifre sıfırlama

## Akış
1. Uygulamada **Giriş → Şifremi unuttum** ekranı e-posta adresini alır ve
   Supabase Auth `POST /auth/v1/recover` çağrısını yapar.
2. Supabase sıfırlama e-postasını gönderir. Bağlantı `websachat.com/dogrulandi`
   sayfasına düşer (Supabase *Redirect URLs* ayarı).
3. Doğrulama sayfası `type=recovery` gördüğünde **Uygulamada şifre belirle**
   düğmesini gösterir; düğme `websachat://app/reset-password?access_token=…`
   bağlantısını açar.
4. Uygulamadaki `ResetPasswordScreen` token ile Supabase
   `PUT /auth/v1/user` çağrısı yapıp yeni şifreyi kaydeder.
5. Bağlantı eksik/süresi dolmuşsa ekran yeni e-posta istemeyi önerir.

Kod tarafı: `apps/mobile/lib/features/auth/presentation/reset_password_screen.dart`,
`session_controller.dart` (`applyPasswordReset`), `core/routing/deep_link_host.dart`,
`apps/mobile/android/.../MainActivity.kt`, `site/app/components/VerifyClient.tsx`.

## Kod dışında yapılandırılması gerekenler
- Supabase → Authentication → SMTP: gönderen adresi `support@websachat.com`
  olacak şekilde SMTP bilgileri girilmeli. Gönderen adresini değiştirmek kodla
  değil, Supabase panelindeki SMTP ayarıyla olur.
- Supabase → Authentication → URL Configuration: *Site URL* `https://websachat.com`
  ve *Redirect URLs* içinde `https://websachat.com/dogrulandi` bulunmalı.
- E-posta şablonunda bağlantının `{{ .ConfirmationURL }}` (recovery) olması yeterli;
  token hash olarak `dogrulandi` sayfasına gelir.

## Doğrulama
- Uygulama derlemesi `Flutter Android Build` iş akışıyla doğrulanır.
- Uçtan uca test: gerçek bir hesapla sıfırlama isteyip e-postadaki bağlantıyı
  telefonda açmak gerekir; otomatik testi yok.
