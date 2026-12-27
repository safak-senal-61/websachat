import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../motion/motion_system.dart';
import 'primary_button.dart';

/// Boş liste / sonuç yok durumu. Ekranın düzenini dayatmaz; kendi
/// bölümünün içine yerleşir.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.illustration,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Opsiyonel illüstrasyon (şeffaf PNG). Verilirse ikon yerine gösterilir.
  final String? illustration;

  @override
  Widget build(BuildContext context) => _StateView(
    icon: icon,
    title: title,
    message: message,
    actionLabel: actionLabel,
    onAction: onAction,
    illustration: illustration,
  );
}

/// Hata durumu: neden + (varsa) yeniden deneme eylemi.
class ErrorState extends StatelessWidget {
  const ErrorState({
    required this.title,
    this.message,
    this.onRetry,
    this.retryLabel = 'Yeniden dene',
    this.icon = LucideIcons.wifiOff,
    super.key,
  });

  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) => _StateView(
    icon: icon,
    title: title,
    message: message,
    actionLabel: onRetry == null ? null : retryLabel,
    onAction: onRetry,
    tone: context.colors.error,
  );
}

class _StateView extends StatelessWidget {
  const _StateView({
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.tone,
    this.illustration,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? tone;
  final String? illustration;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = tone ?? colors.textSecondary;
    return RevealOnMount(
      duration: MotionSpec.emphasis,
      offset: const Offset(0, 0.06),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.huge,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Semantics(
              container: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (illustration != null)
                    Image.asset(
                      illustration!,
                      height: 168,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                      semanticLabel: title,
                    )
                  else
                    Container(
                      height: 56,
                      width: 56,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(AppRadii.media),
                      ),
                      child: Icon(
                        icon,
                        size: AppSizes.iconLarge,
                        color: accent,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: context.text.titleMedium,
                  ),
                  if (message != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: context.text.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    SecondaryButton(
                      label: actionLabel!,
                      onPressed: onAction,
                      expand: false,
                    ),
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
