import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Üretilen buton görsellerindeki formların kodla çizilen karşılıkları.
///
/// Görsellerdeki metin sabit olduğu için PNG butonlar yalnızca tek dilli ve
/// tek etiketli yerlerde kullanılabiliyor. Bu sınıf aynı siluetleri vektörel
/// olarak çizer; böylece metin, dil, tema ve basınç geri bildirimi dinamik
/// kalırken formlar görsellerle birebir uyuşur.
enum PremiumButtonShape {
  /// Klasik kapsül.
  capsule,

  /// İki yanında yarım daire çentiği olan bilet formu.
  ticket,

  /// Köşeleri kırpılmış altıgen formu.
  hex,

  /// Sol tarafı dar, sağ tarafı yuvarlak uçlu asimetrik form.
  bump,
}

/// [PremiumButtonShape] siluetini çizen [OutlinedBorder].
class PremiumButtonBorder extends OutlinedBorder {
  const PremiumButtonBorder({
    required this.shape,
    this.radius = 18,
    super.side = BorderSide.none,
  });

  final PremiumButtonShape shape;
  final double radius;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  ShapeBorder scale(double t) =>
      PremiumButtonBorder(shape: shape, radius: radius * t, side: side.scale(t));

  @override
  OutlinedBorder copyWith({BorderSide? side}) =>
      PremiumButtonBorder(shape: shape, radius: radius, side: side ?? this.side);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    switch (shape) {
      case PremiumButtonShape.capsule:
        return Path()
          ..addRRect(
            RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
          );
      case PremiumButtonShape.ticket:
        final notch = rect.height * 0.22;
        final r = Radius.circular(rect.height * 0.34);
        final body = Path()
          ..addRRect(RRect.fromRectAndRadius(rect.deflate(notch * 0.0), r));
        final holes = Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(rect.left, rect.center.dy),
              radius: notch,
            ),
          )
          ..addOval(
            Rect.fromCircle(
              center: Offset(rect.right, rect.center.dy),
              radius: notch,
            ),
          );
        return Path.combine(PathOperation.difference, body, holes);
      case PremiumButtonShape.hex:
        final cut = math.min(rect.height * 0.42, rect.width * 0.12);
        return Path()
          ..moveTo(rect.left + cut, rect.top)
          ..lineTo(rect.right - cut, rect.top)
          ..quadraticBezierTo(
            rect.right,
            rect.top,
            rect.right,
            rect.top + cut,
          )
          ..lineTo(rect.right, rect.bottom - cut)
          ..quadraticBezierTo(
            rect.right,
            rect.bottom,
            rect.right - cut,
            rect.bottom,
          )
          ..lineTo(rect.left + cut, rect.bottom)
          ..quadraticBezierTo(
            rect.left,
            rect.bottom,
            rect.left,
            rect.bottom - cut,
          )
          ..lineTo(rect.left, rect.top + cut)
          ..quadraticBezierTo(rect.left, rect.top, rect.left + cut, rect.top)
          ..close();
      case PremiumButtonShape.bump:
        final small = Radius.circular(math.min(radius, rect.height * 0.34));
        final large = Radius.circular(rect.height / 2);
        return Path()
          ..addRRect(
            RRect.fromRectAndCorners(
              rect,
              topLeft: small,
              bottomLeft: small,
              topRight: large,
              bottomRight: large,
            ),
          );
    }
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(side.width), textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    final paint = side.toPaint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    // Cizgi yarim kalinlikta iceri alinir; aksi halde siluet kirpiliyor.
    final inset = side.width / 2;
    canvas.drawPath(getOuterPath(rect.deflate(inset), textDirection: textDirection), paint);
  }
}
