import 'package:material_ui/material_ui.dart';

/// Angular social panels. Circle avatars and media preserve their geometry.
class SocialDecoration extends Decoration {
  const SocialDecoration({
    this.color,
    this.image,
    this.border,
    this.borderRadius,
    this.boxShadow,
    this.gradient,
    this.backgroundBlendMode,
    this.shape = BoxShape.rectangle,
  });
  final Color? color;
  final DecorationImage? image;
  final BoxBorder? border;
  final BorderRadiusGeometry? borderRadius;
  final List<BoxShadow>? boxShadow;
  final Gradient? gradient;
  final BlendMode? backgroundBlendMode;
  final BoxShape shape;
  Decoration get _delegate {
    if (shape == BoxShape.circle ||
        image != null ||
        backgroundBlendMode != null) {
      return BoxDecoration(
        color: color,
        image: image,
        border: border,
        borderRadius: shape == BoxShape.circle ? null : borderRadius,
        boxShadow: boxShadow,
        gradient: gradient,
        backgroundBlendMode: backgroundBlendMode,
        shape: shape,
      );
    }
    final outline = border?.top ?? BorderSide.none;
    return ShapeDecoration(
      color: color,
      gradient: gradient,
      shadows: boxShadow,
      shape: BeveledRectangleBorder(
        borderRadius:
            borderRadius ?? const BorderRadius.all(Radius.circular(10)),
        side: outline,
      ),
    );
  }

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _delegate.createBoxPainter(onChanged ?? () {});
  @override
  Path getClipPath(Rect rect, TextDirection textDirection) =>
      _delegate.getClipPath(rect, textDirection);
  @override
  EdgeInsetsGeometry get padding => border?.dimensions ?? EdgeInsets.zero;
}
