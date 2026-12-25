import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../motion/motion_system.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// A soft inline message used instead of bottom snackbars for failures.
/// Slide-fades in when it appears and uses theme error tokens.
class InlineNotice extends StatelessWidget {
  const InlineNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return RevealOnMount(
      duration: MotionSpec.standard,
      offset: const Offset(0, -0.1),
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          0,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.error.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(color: colors.error.withValues(alpha: .32)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                LucideIcons.circleAlert,
                size: 18,
                color: colors.error,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                message,
                style: context.text.bodySmall?.copyWith(
                  color: colors.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
