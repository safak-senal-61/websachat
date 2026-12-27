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
  ShapeBorder scale(double t) => PremiumButtonBorder(
    shape: shape,
    radius: radius * t,
    side: side.scale(t),
  );

  @override
  OutlinedBorder copyWith({BorderSide? side}) => PremiumButtonBorder(
    shape: shape,
    radius: radius,
    side: side ?? this.side,
  );

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    // A painted ribbon with soft, flowing edges. Every control is drawn at
    // its physical resolution, so labels and contours remain crisp.
    final x = rect.left, y = rect.top, w = rect.width, h = rect.height;
    return Path()
      ..moveTo(x + w * .09, y + h * .08)
      ..cubicTo(
        x + w * .27,
        y - h * .01,
        x + w * .44,
        y + h * .07,
        x + w * .63,
        y + h * .035,
      )
      ..cubicTo(
        x + w * .79,
        y + h * .005,
        x + w * .84,
        y + h * .08,
        x + w * .92,
        y + h * .06,
      )
      ..cubicTo(
        x + w * .98,
        y + h * .04,
        x + w * .96,
        y + h * .19,
        x + w * .985,
        y + h * .29,
      )
      ..cubicTo(
        x + w * 1.01,
        y + h * .40,
        x + w * .96,
        y + h * .51,
        x + w * .983,
        y + h * .63,
      )
      ..cubicTo(
        x + w * 1.005,
        y + h * .78,
        x + w * .95,
        y + h * .94,
        x + w * .89,
        y + h * .94,
      )
      ..cubicTo(
        x + w * .70,
        y + h * .97,
        x + w * .54,
        y + h * .92,
        x + w * .35,
        y + h * .96,
      )
      ..cubicTo(
        x + w * .24,
        y + h * .99,
        x + w * .17,
        y + h * .92,
        x + w * .08,
        y + h * .95,
      )
      ..cubicTo(
        x + w * .02,
        y + h * .97,
        x + w * .045,
        y + h * .79,
        x + w * .018,
        y + h * .67,
      )
      ..cubicTo(
        x - w * .01,
        y + h * .55,
        x + w * .045,
        y + h * .44,
        x + w * .022,
        y + h * .31,
      )
      ..cubicTo(
        x + w * .005,
        y + h * .16,
        x + w * .035,
        y + h * .08,
        x + w * .09,
        y + h * .08,
      )
      ..close();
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
    canvas.drawPath(
      getOuterPath(rect.deflate(inset), textDirection: textDirection),
      paint,
    );
  }
}
