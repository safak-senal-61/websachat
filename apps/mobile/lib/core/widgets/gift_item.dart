import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../motion/motion_system.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Hediye seçici karosu: görsel, ad ve jeton bedeli.
class GiftItem extends StatelessWidget {
  const GiftItem({
    required this.asset,
    required this.name,
    required this.cost,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String asset;
  final String name;
  final int cost;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: '$name, $cost jeton',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.media),
        child: AnimatedScale(
          scale: selected ? MotionSpec.scale(context, 1.04) : 1,
          duration: MotionSpec.of(context, MotionSpec.standard),
          curve: MotionSpec.spring,
          child: AnimatedContainer(
            duration: MotionSpec.of(context, MotionSpec.short),
            curve: MotionSpec.emphasized,
            padding: const EdgeInsets.fromLTRB(6, 7, 6, 6),
            decoration: BoxDecoration(
              color: selected ? colors.accentSoft : colors.card,
              borderRadius: BorderRadius.circular(AppRadii.media),
              border: Border.all(
                color: selected ? colors.accent : colors.border,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Column(
              children: [
                Expanded(
                  child: Image.asset(
                    asset,
                    fit: BoxFit.contain,
                    cacheWidth: 320,
                    errorBuilder: (_, _, _) =>
                        Icon(LucideIcons.gift, color: colors.accent, size: 32),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: context.text.labelSmall?.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 1),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(LucideIcons.coins, size: 11, color: colors.accent),
                    const SizedBox(width: 2),
                    Text(
                      '$cost',
                      style: context.text.labelSmall?.copyWith(
                        color: colors.accent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
