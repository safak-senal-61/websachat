import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'profile_avatar.dart';

/// Sesli oda katılımcı satırı: konuşurken avatar vurgulanır, mikrofon
/// durumu ikonla gösterilir.
class RoomParticipant extends StatelessWidget {
  const RoomParticipant({
    required this.name,
    required this.speaking,
    required this.micOn,
    this.imageUrl,
    super.key,
  });

  final String name;
  final bool speaking;
  final bool micOn;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label:
          '$name, ${micOn ? 'mikrofon açık' : 'mikrofon kapalı'}'
          '${speaking ? ', konuşuyor' : ''}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: [
            ProfileAvatar(
              name: name,
              imageUrl: imageUrl,
              size: AppSizes.avatarMedium,
              ringColor: speaking ? colors.success : null,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleSmall,
                  ),
                  if (speaking)
                    Text(
                      'Konuşuyor…',
                      style: context.text.labelMedium?.copyWith(
                        color: colors.success,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              micOn ? LucideIcons.mic : LucideIcons.micOff,
              size: AppSizes.iconMedium,
              color: micOn ? colors.textPrimary : colors.textDisabled,
            ),
          ],
        ),
      ),
    );
  }
}
