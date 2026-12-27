import 'package:websachat/core/widgets/social_decoration.dart';
import 'package:websachat/core/widgets/social_scaffold.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/auth/session_controller.dart';
import '../../../core/motion/motion_system.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/wordmark.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Geçerli bir e-posta adresi gir.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .sendPasswordReset(email);
      MotionFeedback.success();
      if (mounted) setState(() => _sent = true);
    } on AuthFailure catch (error) {
      MotionFeedback.error();
      if (mounted) setState(() => _error = error.message);
    } on Object {
      MotionFeedback.error();
      if (mounted) {
        setState(() => _error = 'Sıfırlama e-postası gönderilemedi.');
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - AppSpacing.xl * 2).clamp(
                    0,
                    double.infinity,
                  ),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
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
                        if (_sent)
                          _SentState(email: _email.text.trim())
                        else ...[
                          Text(
                            'Şifreni sıfırla',
                            style: context.text.displaySmall,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Hesabının e-posta adresini gir; sıfırlama kodu gönderelim.',
                            style: context.text.bodyMedium?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          TextField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            textInputAction: TextInputAction.done,
                            decoration: const InputDecoration(
                              labelText: 'E-posta',
                            ),
                            onSubmitted: (_) => _submit(),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              _error!,
                              style: TextStyle(color: colors.error),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xl),
                          PremiumButton(
                            label: 'Sıfırlama kodu gönder',
                            loading: _busy,
                            onPressed: _submit,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => context.go('/login'),
                            child: const Text('Girişe dön'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SentState extends StatelessWidget {
  const _SentState({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return RevealOnMount(
      offset: const Offset(0, 0.06),
      child: Column(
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
              child: Icon(LucideIcons.mailCheck, color: colors.accent),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('E-postanı kontrol et', style: context.text.displaySmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$email adresine kayıtlıysa bir sıfırlama kodu gönderildi. '
            'Kodu girip yeni şifreni belirle, sonra bu şifreyle giriş yap.',
            style: context.text.bodyMedium?.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          PremiumButton(
            label: 'Kodu gir',
            onPressed: () => context.push(
              '/password-code?email=${Uri.encodeQueryComponent(email)}',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () => context.go('/login'),
            child: const Text('Girişe dön'),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'E-posta gelmezse spam klasörüne bak ya da support@websachat.com adresine yaz.',
            textAlign: TextAlign.center,
            style: context.text.labelSmall?.copyWith(
              color: colors.textDisabled,
            ),
          ),
        ],
      ),
    );
  }
}
