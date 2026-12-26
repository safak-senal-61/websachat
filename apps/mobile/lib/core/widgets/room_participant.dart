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
            SpeakingPulse(
              active: speaking,
              color: colors.success,
              size: AppSizes.avatarMedium,
              child: ProfileAvatar(
                name: name,
                imageUrl: imageUrl,
                size: AppSizes.avatarMedium,
                ringColor: speaking ? colors.success : null,
              ),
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

/// Konuşan katılımcının avatarı çevresinde yumuşak bir nabız halkası.
///
/// Hareketin tek işi kimin konuştuğunu göstermek; bu yüzden yalnızca ölçek ve
/// saydamlık değişiyor, yerleşim yeniden hesaplanmıyor. Sistem hareket azaltma
/// istediğinde halka hiç çizilmez, avatarın sabit halkası yeterli olur.
class SpeakingPulse extends StatefulWidget {
  const SpeakingPulse({
    required this.active,
    required this.color,
    required this.size,
    required this.child,
    super.key,
  });

  final bool active;
  final Color color;
  final double size;
  final Widget child;

  @override
  State<SpeakingPulse> createState() => _SpeakingPulseState();
}

class _SpeakingPulseState extends State<SpeakingPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(SpeakingPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active == oldWidget.active) return;
    if (widget.active) {
      _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active || context.reduceMotion) return widget.child;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(_controller.value);
            final diameter = widget.size * (1 + 0.14 * t);
            return IgnorePointer(
              child: Container(
                width: diameter,
                height: diameter,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: 0.22 * (1 - t)),
                ),
              ),
            );
          },
        ),
        widget.child,
      ],
    );
  }
}
