import 'package:websachat/core/widgets/social_decoration.dart';

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/audio/ui_sounds.dart';
import '../domain/gift.dart';

/// Hediye efektini en üst katmanda oynatır: alttan bir boncuk yükselir,
/// ekranın ortasında nokta gibi patlar ve hediye kendine özgü bir hareketle
/// belirir. Her hediyenin kimliği sabit bir hareket, şekil ve renk seçer.
void showGiftCelebration(
  BuildContext context, {
  required Gift gift,
  int qty = 1,
  String? caption,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _GiftCelebration(
      gift: gift,
      qty: qty,
      caption: caption,
      onDone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

int _hash(String s) {
  var h = 2166136261;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 16777619) & 0x7fffffff;
  }
  return h;
}

double _c01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

const _palettes = <List<Color>>[
  [Color(0xFFFF6FB5), Color(0xFFFFC2E2)],
  [Color(0xFF7C5CFF), Color(0xFFD1C4FF)],
  [Color(0xFFFFB02E), Color(0xFFFFE08A)],
  [Color(0xFF2EE6C5), Color(0xFFB8FFF1)],
  [Color(0xFFFF5C5C), Color(0xFFFFB3A7)],
  [Color(0xFF4DA3FF), Color(0xFFBFE0FF)],
  [Color(0xFFD8FF76), Color(0xFFF3FFC7)],
  [Color(0xFFFF8A3D), Color(0xFFFFD2A8)],
];

class _Pose {
  const _Pose({
    this.dx = 0,
    this.dy = 0,
    this.scale = 1,
    this.sx = 1,
    this.sy = 1,
    this.rot = 0,
    this.rotY = 0,
  });

  final double dx;
  final double dy;
  final double scale;
  final double sx;
  final double sy;
  final double rot;
  final double rotY;
}

/// 12 farklı giriş/duruş hareketi.
_Pose _poseFor(int style, double p) {
  final enter = Curves.easeOutBack.transform(_c01(p / 0.22));
  final damp = (1 - p) * (1 - p);
  switch (style) {
    case 0:
      final e0 = Curves.bounceOut.transform(_c01(p / 0.5));
      return _Pose(dy: -260 * (1 - e0), scale: 0.6 + 0.4 * enter);
    case 1:
      final e1 = Curves.easeOutCubic.transform(_c01(p / 0.6));
      return _Pose(rot: 2 * math.pi * (1 - e1), scale: enter);
    case 2:
      final e2 = Curves.easeOutCubic.transform(_c01(p / 0.7));
      return _Pose(rotY: 4 * math.pi * e2, scale: enter);
    case 3:
      final beat = math.max(0.0, math.sin(p * 28));
      return _Pose(scale: enter * (1 + 0.14 * beat * (1 - p * 0.5)));
    case 4:
      return _Pose(
        dy: -14 * math.sin(p * 4 * math.pi),
        rot: 0.12 * math.sin(p * 4 * math.pi),
        scale: enter,
      );
    case 5:
      return _Pose(rot: 0.35 * math.sin(p * 40) * damp, scale: enter);
    case 6:
      final a = p * 3 * math.pi;
      return _Pose(
        dx: 45 * math.sin(a),
        dy: 45 * math.cos(a) - 45,
        scale: enter,
      );
    case 7:
      final e7 = Curves.easeOutCubic.transform(_c01(p / 0.45));
      return _Pose(
        dx: -(1 - e7) * 240,
        dy: (1 - e7) * 320,
        rot: -(1 - e7) * 1.2,
        scale: enter,
      );
    case 8:
      final e8 = Curves.easeOutBack.transform(_c01(p / 0.3));
      return _Pose(rot: 0.2 * (1 - e8), scale: e8);
    case 9:
      final r = 0.5 * math.sin(p * 2.2 * 2 * math.pi) * (1 - p * 0.6);
      return _Pose(rot: r, dx: r * 80, scale: enter);
    case 10:
      final j = 0.25 * math.sin(p * 30) * math.pow(1 - p, 1.5);
      return _Pose(sx: 1 + j, sy: 1 - j, scale: enter);
    default:
      return _Pose(
        dy: -120 * Curves.easeOutCubic.transform(p),
        rot: 0.08 * math.sin(p * 10),
        scale: enter,
      );
  }
}

Offset _beadPos(Size s, double u) {
  final e = Curves.easeInOutSine.transform(_c01(u));
  final y = s.height + 30 + (s.height * 0.45 - s.height - 30) * e;
  final x = s.width / 2 + math.sin(u * math.pi * 3) * 18 * (1 - u * 0.6);
  return Offset(x, y);
}

class _GiftCelebration extends StatefulWidget {
  const _GiftCelebration({
    required this.gift,
    required this.qty,
    required this.onDone,
    this.caption,
  });

  final Gift gift;
  final int qty;
  final String? caption;
  final VoidCallback onDone;

  @override
  State<_GiftCelebration> createState() => _GiftCelebrationState();
}

class _GiftCelebrationState extends State<_GiftCelebration>
    with SingleTickerProviderStateMixin {
  static const _popAt = 0.28;
  static const _fadeAt = 0.88;

  /// When the system asks for reduced motion the celebration keeps its gift,
  /// its name and its glow but drops the bead, the burst and every movement,
  /// and finishes sooner.
  late final bool _reduced = WidgetsBinding
      .instance
      .platformDispatcher
      .accessibilityFeatures
      .disableAnimations;

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _reduced ? 2400 : 4600),
  );
  late final int _h = _hash(widget.gift.id);
  int get _style => _h % 12;
  int get _shape => (_h ~/ 13) % 8;
  List<Color> get _pal => _palettes[(_h ~/ 101) % _palettes.length];

  @override
  void initState() {
    super.initState();
    HapticFeedback.lightImpact();
    UiSounds.instance.play(UiSound.gift);
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _image(double size) {
    return Image.asset(
      widget.gift.asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) =>
          Icon(LucideIcons.gift, size: size * 0.6, color: _pal[1]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = _pal;
    return IgnorePointer(
      child: Material(
        color: Colors.transparent,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final size = MediaQuery.sizeOf(context);
            final fade = 1 - _c01((t - _fadeAt) / (1 - _fadeAt));
            final dim =
                (_reduced || t >= _popAt ? 0.25 : t / _popAt * 0.25) * fade;
            final children = <Widget>[
              ColoredBox(color: Colors.black.withValues(alpha: dim)),
              if (!_reduced)
                CustomPaint(
                  size: size,
                  painter: _FxPainter(
                    t: t,
                    popAt: _popAt,
                    fadeAt: _fadeAt,
                    shape: _shape,
                    seed: _h,
                    a: pal[0],
                    b: pal[1],
                  ),
                ),
            ];

            if (!_reduced && t < _popAt) {
              final u = t / _popAt;
              final pos = _beadPos(size, u);
              final r = 20 + 9 * u * u * u;
              children.add(
                Positioned(
                  left: pos.dx - r,
                  top: pos.dy - r,
                  width: r * 2,
                  height: r * 2,
                  child: DecoratedBox(
                    decoration: SocialDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.35, -0.45),
                        colors: [Colors.white, pal[1], pal[0]],
                        stops: const [0.0, 0.35, 1.0],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: pal[0].withValues(alpha: 0.7),
                          blurRadius: 22,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(r * 0.32),
                      child: Opacity(opacity: 0.9, child: _image(r)),
                    ),
                  ),
                ),
              );
            } else {
              final p = _reduced
                  ? _c01(t / 0.15)
                  : _c01((t - _popAt) / (_fadeAt - _popAt));
              final pose = _reduced ? const _Pose() : _poseFor(_style, p);
              final op = _c01(p / 0.1) * fade;
              final glow = _reduced
                  ? 0.45
                  : (0.4 + 0.15 * math.sin(p * 12)) * pose.scale;
              Widget g = _image(200);
              g = Transform(
                alignment: Alignment.center,
                transform: Matrix4.rotationY(pose.rotY),
                child: g,
              );
              g = Transform.rotate(angle: pose.rot, child: g);
              g = Transform.scale(
                scaleX: math.max(0.001, pose.sx * pose.scale),
                scaleY: math.max(0.001, pose.sy * pose.scale),
                child: g,
              );
              g = Transform.translate(
                offset: Offset(pose.dx, pose.dy),
                child: g,
              );
              children.add(
                Align(
                  alignment: const Alignment(0, -0.1),
                  child: Opacity(
                    opacity: op,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 300,
                          height: 300,
                          decoration: SocialDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                pal[0].withValues(alpha: _c01(glow)),
                                pal[0].withValues(alpha: 0.06),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        g,
                      ],
                    ),
                  ),
                ),
              );
              final label = widget.qty > 1
                  ? '${widget.gift.name} ×${widget.qty}'
                  : widget.gift.name;
              children.add(
                Align(
                  alignment: const Alignment(0, 0.62),
                  child: Opacity(
                    opacity: _c01((p - 0.12) / 0.15) * fade,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: SocialDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: pal[0].withValues(alpha: 0.6),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (widget.caption != null &&
                              widget.caption!.trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                widget.caption!,
                                style: TextStyle(
                                  color: pal[1],
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }
            return Stack(fit: StackFit.expand, children: children);
          },
        ),
      ),
    );
  }
}

class _FxPainter extends CustomPainter {
  _FxPainter({
    required this.t,
    required this.popAt,
    required this.fadeAt,
    required this.shape,
    required this.seed,
    required this.a,
    required this.b,
  });

  final double t;
  final double popAt;
  final double fadeAt;
  final int shape;
  final int seed;
  final Color a;
  final Color b;

  @override
  void paint(Canvas canvas, Size size) {
    if (t < popAt) {
      final u = t / popAt;
      // Boncuğun arkasında kalan küçük baloncuk izi.
      for (var i = 1; i <= 7; i++) {
        final uu = u - i * 0.035;
        if (uu <= 0) break;
        final pos = _beadPos(size, uu);
        final paint = Paint()..color = b.withValues(alpha: 0.45 * (1 - i / 8));
        canvas.drawCircle(pos.translate(0, 14 + i * 3.0), 6.0 - i * 0.6, paint);
      }
      return;
    }
    final center = Offset(size.width / 2, size.height * 0.45);
    final p = _c01((t - popAt) / 0.45);

    // Patlama halkası ve parlama.
    final ringE = Curves.easeOutCubic.transform(p);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4 * (1 - p) + 1
      ..color = a.withValues(alpha: 0.8 * (1 - p));
    canvas.drawCircle(center, 24 + 190 * ringE, ring);
    if (p < 0.5) {
      final flash = Paint()
        ..color = Colors.white.withValues(alpha: 0.7 * (1 - p * 2));
      canvas.drawCircle(center, 40 + 60 * p, flash);
    }

    // Nokta nokta saçılan parçacıklar.
    const count = 30;
    for (var i = 0; i < count; i++) {
      final rnd = _hash('$seed-$i');
      final ang = 2 * math.pi * i / count + (rnd % 100) / 100 * 0.4;
      final speed = 110 + (rnd % 160);
      final dist = speed * ringE;
      final pos = center + Offset(math.cos(ang), math.sin(ang)) * dist;
      final sz = (3 + (rnd % 7)) * (1 - p * 0.8);
      _shapeAt(canvas, pos, sz, i.isEven ? a : b, ang, 1 - p * 0.9);
    }

    // Hediye dururken yukarı süzülen süsler.
    final stay = _c01((t - popAt) / (fadeAt - popAt));
    final fade = 1 - _c01((t - fadeAt) / (1 - fadeAt));
    for (var i = 0; i < 16; i++) {
      final rnd = _hash('$seed-amb-$i');
      final life = (stay * 1.6 + (rnd % 100) / 100) % 1.0;
      final bx = ((rnd ~/ 7) % 100) / 100;
      final x =
          size.width * (0.08 + 0.84 * bx) +
          math.sin(life * 2 * math.pi + i) * 14;
      final y = size.height * 0.78 - size.height * 0.5 * life;
      final alpha = math.sin(life * math.pi) * 0.9 * fade;
      final sz = 4 + (rnd % 6).toDouble();
      _shapeAt(canvas, Offset(x, y), sz, i.isEven ? a : b, life * 3 + i, alpha);
    }
  }

  void _shapeAt(
    Canvas canvas,
    Offset c,
    double s,
    Color color,
    double angle,
    double alpha,
  ) {
    if (alpha <= 0 || s <= 0) return;
    final paint = Paint()..color = color.withValues(alpha: _c01(alpha));
    switch (shape) {
      case 0:
        canvas.drawCircle(c, s, paint);
      case 1:
        canvas.drawPath(_star(c, s * 1.5, 5, 0.45, angle), paint);
      case 2:
        canvas.drawPath(_heart(c, s * 0.9), paint);
      case 3:
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(angle);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: s * 1.8,
              height: s * 1.1,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.restore();
      case 4:
        canvas.drawPath(_star(c, s * 1.9, 4, 0.22, angle), paint);
      case 5:
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8;
        canvas.drawCircle(c, s * 1.1, paint);
      case 6:
        canvas.drawPath(_star(c, s * 1.5, 4, 0.7, angle), paint);
      default:
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(angle);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: s * 2.2, height: s),
          paint,
        );
        canvas.restore();
    }
  }

  Path _star(Offset c, double r, int points, double inner, double rot) {
    final path = Path();
    final n = points * 2;
    for (var i = 0; i < n; i++) {
      final rad = i.isEven ? r : r * inner;
      final ang = rot + math.pi * i / points - math.pi / 2;
      final x = c.dx + math.cos(ang) * rad;
      final y = c.dy + math.sin(ang) * rad;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  Path _heart(Offset c, double s) {
    final p = Path()..moveTo(c.dx, c.dy + s * 0.9);
    p.cubicTo(
      c.dx - s * 1.6,
      c.dy - s * 0.1,
      c.dx - s * 0.7,
      c.dy - s * 1.2,
      c.dx,
      c.dy - s * 0.4,
    );
    p.cubicTo(
      c.dx + s * 0.7,
      c.dy - s * 1.2,
      c.dx + s * 1.6,
      c.dy - s * 0.1,
      c.dx,
      c.dy + s * 0.9,
    );
    p.close();
    return p;
  }

  @override
  bool shouldRepaint(_FxPainter old) => old.t != t;
}
