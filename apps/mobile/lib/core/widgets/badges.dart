import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

enum UserBadgeTone { neutral, accent, success, warning, error, info }

/// Küçük durum / etiket rozeti. Metin ve ikon birlikte kullanılabilir.
class UserBadge extends StatelessWidget {
  const UserBadge({
    required this.label,
    this.icon,
    this.tone = UserBadgeTone.neutral,
    super.key,
  });

  final String label;
  final IconData? icon;
  final UserBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = switch (tone) {
      UserBadgeTone.neutral => colors.textSecondary,
      UserBadgeTone.accent => colors.accent,
      UserBadgeTone.success => colors.success,
      UserBadgeTone.warning => colors.warning,
      UserBadgeTone.error => colors.error,
      UserBadgeTone.info => colors.info,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: context.text.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// VIP üyelik rozeti.
class VipBadge extends StatelessWidget {
  const VipBadge({this.compact = false, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: 'VIP üye',
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8, vertical: 3),
        decoration: BoxDecoration(
          color: colors.vip,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.crown, size: 12, color: colors.onVip),
            if (!compact) ...[
              const SizedBox(width: 4),
              Text(
                'VIP',
                style: context.text.labelSmall?.copyWith(
                  color: colors.onVip,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
