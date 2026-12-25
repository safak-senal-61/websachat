import 'package:material_ui/material_ui.dart';

import '../motion/motion_system.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'pressable.dart';

/// Bildirim satırı: renkli ikon, tür etiketi, metin, zaman ve okunmadı noktası.
class NotificationItem extends StatelessWidget {
  const NotificationItem({
    required this.icon,
    required this.tint,
    required this.label,
    required this.body,
    required this.timeLabel,
    required this.read,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String body;
  final String timeLabel;
  final bool read;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: '${read ? '' : 'Okunmadı. '}$label. $body. $timeLabel',
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        pressedScale: 0.985,
        haptic: false,
        child: AnimatedContainer(
          duration: MotionSpec.of(context, MotionSpec.standard),
          curve: MotionSpec.emphasized,
          decoration: BoxDecoration(
            color: read ? colors.surface : colors.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadii.media),
            border: Border.all(
              color: read ? colors.divider : colors.accent.withValues(alpha: .28),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: MotionSpec.of(context, MotionSpec.standard),
                  curve: MotionSpec.emphasized,
                  height: AppSizes.avatarMedium,
                  width: AppSizes.avatarMedium,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: .14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: AppSizes.iconMedium, color: tint),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: context.text.labelSmall?.copyWith(
                          color: read ? colors.textSecondary : tint,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        body,
                        style: context.text.bodyMedium?.copyWith(
                          color: read
                              ? colors.textSecondary
                              : colors.textPrimary,
                          fontWeight: read ? FontWeight.w400 : FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        timeLabel,
                        style: context.text.labelSmall?.copyWith(
                          color: colors.textDisabled,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!read)
                  Padding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.xs,
                      top: 6,
                    ),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: MotionSpec.of(context, MotionSpec.standard),
                      curve: MotionSpec.spring,
                      builder: (context, value, child) =>
                          Transform.scale(scale: value, child: child),
                      child: Container(
                        height: 8,
                        width: 8,
                        decoration: BoxDecoration(
                          color: tint,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
