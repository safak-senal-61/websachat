import 'package:material_ui/material_ui.dart';

import '../motion/motion_system.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'pressable.dart';
import 'social_art.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Basınca küçülen, aktif/pasif geçişinde ikonu yumuşakça değiştiren
/// 48dp dokunma alanlı ikon düğmesi.
class AnimatedIconButton extends StatelessWidget {
  const AnimatedIconButton({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.activeIcon,
    this.active = false,
    this.activeColor,
    this.size = AppSizes.iconLarge,
    this.badgeCount = 0,
    super.key,
  });

  final IconData icon;
  final IconData? activeIcon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final bool active;
  final Color? activeColor;
  final double size;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = onPressed == null
        ? colors.textDisabled
        : active
        ? (activeColor ?? colors.accent)
        : colors.textPrimary;
    final shown = active ? (activeIcon ?? icon) : icon;
    final tile = <IconData, Tile>{
      LucideIcons.bell: bell,
      LucideIcons.gift: gifts[1],
      LucideIcons.settings: (4, 121, 158, 65, 62),
      LucideIcons.userSearch: (4, 121, 58, 66, 66),
      LucideIcons.plus: nav[2],
      LucideIcons.pencil: (2, 1310, 554, 46, 44),
      LucideIcons.mic: (4, 35, 249, 53, 61),
      LucideIcons.video: (4, 301, 424, 62, 51),
      LucideIcons.send: (2, 848, 154, 34, 34),
    }[shown];
    return Semantics(
      button: true,
      enabled: onPressed != null,
      selected: active,
      label: semanticLabel,
      excludeSemantics: true,
      child: Pressable(
        onTap: onPressed,
        child: SizedBox(
          width: AppSizes.minTapTarget,
          height: AppSizes.minTapTarget,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedSwitcher(
                duration: MotionSpec.of(context, MotionSpec.short),
                switchInCurve: MotionSpec.springSoft,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(scale: animation, child: child),
                ),
                child: tile != null && onPressed != null
                    ? art(tile, size + 5)
                    : Icon(
                        shown,
                        key: ValueKey(shown),
                        size: size,
                        color: color,
                      ),
              ),
              if (badgeCount > 0)
                Positioned(
                  top: 6,
                  right: 4,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: MotionSpec.of(context, MotionSpec.standard),
                    curve: MotionSpec.spring,
                    builder: (context, value, child) =>
                        Transform.scale(scale: value, child: child),
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: colors.error,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        badgeCount > 99 ? '99+' : '$badgeCount',
                        textAlign: TextAlign.center,
                        style: context.text.labelSmall?.copyWith(
                          color: colors.onAccent,
                          fontSize: 10,
                          height: 1.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
