import 'package:websachat/core/widgets/social_decoration.dart';
import 'package:websachat/core/widgets/social_scaffold.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/auth/session_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/wordmark.dart';

/// E-postadaki sıfırlama bağlantısıyla açılır: token ile yeni şifre belirler.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({this.accessToken, super.key});

  final String? accessToken;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _done = false;
  String? _error;

  String get _token => (widget.accessToken ?? '').trim();

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final password = _password.text;
    if (password.length < 8) {
      setState(() => _error = 'Şifren en az 8 karakter olmalı.');
      return;
    }
    if (password != _confirm.text) {
      setState(() => _error = 'Şifreler birbiriyle uyuşmuyor.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .applyPasswordReset(accessToken: _token, password: password);
      if (mounted) setState(() => _done = true);
    } on AuthFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Object {
      if (mounted) {
        setState(() => _error = 'Şifre güncellenemedi. Bağlantını kontrol et.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SocialScaffold(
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
                        onPressed: () => context.go('/login'),
                        icon: const Icon(LucideIcons.arrowLeft),
                      ),
                      const Spacer(),
                      const Wordmark(fontSize: 23),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  if (_token.isEmpty)
                    _InvalidLink(colors: colors)
                  else if (_done)
                    _DoneState(colors: colors)
                  else ...[
                    Text(
                      'Yeni şifre belirle',
                      style: context.text.displaySmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Hesabın için yeni bir şifre seç. Bundan sonra bu şifreyle giriş yapacaksın.',
                      style: context.text.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    TextField(
                      controller: _password,
                      obscureText: true,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: const InputDecoration(
                        labelText: 'Yeni şifre',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _confirm,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Yeni şifre (tekrar)',
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(_error!, style: TextStyle(color: colors.error)),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    PremiumButton(
                      label: 'Şifreyi güncelle',
                      loading: _busy,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: _busy ? null : () => context.go('/login'),
                      child: const Text('Girişe dön'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _SupportLine(colors: colors),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DoneState extends StatelessWidget {
  const _DoneState({required this.colors});

  final WebsachatColors colors;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 52,
            height: 52,
            decoration: SocialDecoration(
              color: colors.accentSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.lockKeyhole, color: colors.accent),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Şifren güncellendi', style: context.text.displaySmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Yeni şifrenle giriş yapabilirsin.',
          style: context.text.bodyMedium?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
        PremiumButton(
          label: 'Girişe dön',
          onPressed: () => context.go('/login'),
        ),
      ],
    );
  }
}

class _InvalidLink extends StatelessWidget {
  const _InvalidLink({required this.colors});

  final WebsachatColors colors;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 52,
            height: 52,
            decoration: SocialDecoration(
              color: colors.surfaceElevated,
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.unlink, color: colors.textSecondary),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Bağlantı geçersiz', style: context.text.displaySmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Sıfırlama bağlantısı eksik ya da süresi dolmuş. Yeni bir e-posta isteyebilirsin.',
          style: context.text.bodyMedium?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
        PremiumButton(
          label: 'Yeni bağlantı iste',
          onPressed: () => context.go('/forgot-password'),
        ),
        const SizedBox(height: AppSpacing.md),
        _SupportLine(colors: colors),
      ],
    );
  }
}

class _SupportLine extends StatelessWidget {
  const _SupportLine({required this.colors});

  final WebsachatColors colors;

  @override
  Widget build(BuildContext context) {
    return Text(
      'Sorun devam ederse support@websachat.com adresine yazabilirsin.',
      textAlign: TextAlign.center,
      style: context.text.labelSmall?.copyWith(color: colors.textDisabled),
    );
  }
}
