import 'package:flutter/services.dart'
    show FilteringTextInputFormatter, LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/app/app_api.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/wordmark.dart';
import '../../onboarding/presentation/onboarding_screen.dart';

/// Kayıt sonrası e-postaya gelen doğrulama kodunu girer. Kod doğrulanınca
/// hesap onaylanır, oturum açılır ve profil bilgileri kaydedilir.
class SignupCodeScreen extends ConsumerStatefulWidget {
  const SignupCodeScreen({
    required this.email,
    this.name = '',
    this.handle = '',
    super.key,
  });

  final String email;
  final String name;
  final String handle;

  @override
  ConsumerState<SignupCodeScreen> createState() => _SignupCodeScreenState();
}

class _SignupCodeScreenState extends ConsumerState<SignupCodeScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _notice;

  String get _email => widget.email.trim();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _code.text.trim();
    if (code.length < 4) {
      setState(() => _error = 'E-postadaki kodu gir.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .verifySignupCode(email: _email, code: code);
      if (widget.name.isNotEmpty || widget.handle.isNotEmpty) {
        try {
          await ref.read(appApiProvider).call('profile_update', {
            'name': widget.name,
            'handle': widget.handle,
          });
        } on Object {
          // Profil sonradan da düzenlenebilir; doğrulama başarısız sayılmaz.
        }
      }
      await ref
          .read(sharedPreferencesProvider)
          .setBool(onboardingCompleteKey, true);
      if (mounted) context.go('/interests');
    } on AuthFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Object {
      if (mounted) {
        setState(() => _error = 'Kod doğrulanamadı. Tekrar dene.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .resendSignupCode(_email);
      if (mounted) setState(() => _notice = 'Yeni kod gönderildi.');
    } on AuthFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Object {
      if (mounted) {
        setState(() => _error = 'Yeni kod gönderilemedi.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Geri',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 44,
                          height: 44,
                        ),
                        onPressed: () => context.go('/register'),
                        icon: const Icon(LucideIcons.arrowLeft),
                      ),
                      const Spacer(),
                      const Wordmark(fontSize: 23),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Text('Kodu gir', style: context.text.displaySmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '$_email adresine gönderdiğimiz kodu gir; '
                    'hesabın doğrulanıp açılacak.',
                    style: context.text.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    style: const TextStyle(
                      fontSize: 22,
                      letterSpacing: 6,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Doğrulama kodu',
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(_error!, style: TextStyle(color: colors.error)),
                  ],
                  if (_notice != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _notice!,
                      style: TextStyle(color: colors.accent),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryButton(
                    label: 'Kodu doğrula',
                    loading: _busy,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _busy ? null : _resend,
                    child: const Text('Kodu tekrar gönder'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'E-posta gelmezse spam klasörüne bak ya da '
                    'support@websachat.com adresine yaz.',
                    textAlign: TextAlign.center,
                    style: context.text.labelSmall?.copyWith(
                      color: colors.textDisabled,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
