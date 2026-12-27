import 'package:material_ui/material_ui.dart';

import '../media/media_image.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Fotoğraf varsa onu, yoksa ya da yüklenemezse baş harfleri gösteren avatar.
/// İsteğe bağlı olarak çevrimiçi göstergesi ekler. [heroTag] verilirse
/// profiller arası paylaşılan geçiş için Hero ile sarılır.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    required this.name,
    this.imageUrl,
    this.size = AppSizes.avatarMedium,
    this.online = false,
    this.ringColor,
    this.heroTag,
    super.key,
  });

  final String name;
  final String? imageUrl;
  final double size;
  final bool online;
  final Color? ringColor;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final url = imageUrl?.trim() ?? '';
    final fallback = Semantics(
      label: name,
      image: true,
      child: ClipOval(
        child: Image.asset(
          'assets/social/hd/${name.runes.fold<int>(0, (a, b) => a + b).isEven ? 'avatar_boy' : 'avatar_girl'}.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
    Widget avatar = url.isEmpty
        ? fallback
        : Semantics(
            label: name,
            image: true,
            child: ClipOval(
              child: SizedBox(
                width: size,
                height: size,
                child: mediaImage(
                  url,
                  fit: BoxFit.cover,
                  // Zoomlar sırasında eski görseli tut.
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => fallback,
                ),
              ),
            ),
          );
    if (ringColor != null) {
      avatar = AnimatedContainer(
        duration: context.reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: ringColor!, width: 2),
        ),
        child: avatar,
      );
    }
    if (heroTag != null) {
      avatar = Hero(tag: heroTag!, child: avatar);
    }
    if (!online) return avatar;
    final dot = (size * .26).clamp(8.0, 14.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: 0,
          bottom: 0,
          child: Semantics(
            label: 'Çevrimiçi',
            child: Container(
              width: dot,
              height: dot,
              decoration: BoxDecoration(
                color: colors.success,
                shape: BoxShape.circle,
                border: Border.all(color: colors.background, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
