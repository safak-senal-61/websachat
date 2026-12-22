import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/gift.dart';

/// Shows the gift in the middle of the screen with a glow, rotating rays,
/// sparkles and a soft exit once a send succeeds.
void showGiftCelebration(
  BuildContext context, {
  required Gift gift,
  int qty = 1,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _GiftCelebration(
      gift: gift,
      qty: qty,
      onDone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class _GiftCelebration extends StatefulWidget {
  const _GiftCelebration({
    required this.gift,
    required this.qty,
    required this.onDone,
  });

  final Gift gift;
  final int qty;
  final VoidCallback onDone;

  @override
  State<_GiftCelebration> createState() => _GiftCelebrationState();
}

class _GiftCelebrationState extends State<_GiftCelebration>
    with SingleTickerProviderStateMixin {
  static const _total = Duration(milliseconds: 3200);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _total,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final gift = widget.gift;

    final icon = Image.asset(
      gift.asset,
      width: 190,
      height: 190,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) => Icon(
        Icons.card_giftcard_rounded,
        size: 110,
        color: colors.accent,
      ),
    );

    return IgnorePointer(
      child: Material(
        color: Colors.transparent,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            final fadeOut = ((t - 0.82) / 0.18).clamp(0.0, 1.0);
            return Opacity(opacity: 1 - fadeOut, child: child);
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Soft dim behind the gift.
              ColoredBox(color: Colors.black.withValues(alpha: 0.38))
                  .animate()
                  .fadeIn(duration: 350.ms),
              // Rotating rays and sparkles.
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => CustomPaint(
                  painter: _AuraPainter(
                    t: _controller.value,
                    accent: colors.accent,
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                              width: 260,
                              height: 260,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    colors.accent.withValues(alpha: 0.42),
                                    colors.accent.withValues(alpha: 0.08),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            )
                            .animate()
                            .scale(
                              begin: const Offset(0.3, 0.3),
                              end: const Offset(1, 1),
                              duration: 700.ms,
                              curve: Curves.easeOutCubic,
                            )
                            .fadeIn(duration: 400.ms),
                        icon
                            .animate()
                            .scale(
                              begin: const Offset(0.1, 0.1),
                              end: const Offset(1, 1),
                              duration: 750.ms,
                              curve: Curves.elasticOut,
                            )
                            .fadeIn(duration: 220.ms)
                            .then(delay: 100.ms)
                            .shimmer(
                              duration: 900.ms,
                              color: Colors.white.withValues(alpha: 0.7),
                            )
                            .animate(onPlay: (c) => c.repeat(reverse: true))
                            .moveY(
                              begin: -6,
                              end: 6,
                              duration: 900.ms,
                              curve: Curves.easeInOut,
                            ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: colors.background.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: colors.accent.withValues(alpha: 0.6),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: colors.accent.withValues(alpha: 0.35),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.qty > 1
                                    ? '${gift.name} × ${widget.qty}'
                                    : gift.name,
                                textAlign: TextAlign.center,
                                style: context.text.titleMedium?.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Hediye gönderildi',
                                style: context.text.bodySmall?.copyWith(
                                  color: colors.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        )
                        .animate(delay: 450.ms)
                        .fadeIn(duration: 400.ms)
                        .slideY(
                          begin: 0.5,
                          end: 0,
                          duration: 500.ms,
                          curve: Curves.easeOutBack,
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuraPainter extends CustomPainter {
  const _AuraPainter({required this.t, required this.accent});

  final double t;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 30);
    final appear = Curves.easeOut.transform((t / 0.2).clamp(0.0, 1.0));

    // Rotating soft rays.
    final rayPaint = Paint()..style = PaintingStyle.fill;
    const rays = 14;
    final reach = math.min(size.width, size.height) * 0.62 * appear;
    for (var i = 0; i < rays; i++) {
      final a = (math.pi * 2 / rays) * i + t * math.pi * 0.9;
      final spread = 0.055;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + math.cos(a - spread) * reach,
          center.dy + math.sin(a - spread) * reach,
        )
        ..lineTo(
          center.dx + math.cos(a + spread) * reach,
          center.dy + math.sin(a + spread) * reach,
        )
        ..close();
      rayPaint.shader = RadialGradient(
        colors: [
          accent.withValues(alpha: 0.28),
          accent.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: reach));
      canvas.drawPath(path, rayPaint);
    }

    // Sparkles drifting outwards.
    final sparkle = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 28; i++) {
      final seed = i * 12.9898;
      final delay = (math.sin(seed) * 0.5 + 0.5) * 0.35 + 0.12;
      final life = ((t - delay) / 0.45).clamp(0.0, 1.0);
      if (life <= 0 || life >= 1) continue;
      final angle = (math.pi * 2 / 28) * i + math.sin(seed * 3) * 0.25;
      final dist = 70 + Curves.easeOutCubic.transform(life) * (110 + (i % 6) * 22);
      final p = center + Offset(math.cos(angle), math.sin(angle)) * dist;
      final r = (2.2 + (i % 4)) * (1 - life * 0.7);
      sparkle.color = (i.isEven ? Colors.white : accent).withValues(
        alpha: (1 - life) * 0.95,
      );
      _star(canvas, p, r * 2, sparkle);
    }
  }

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_AuraPainter old) => old.t != t || old.accent != accent;
}
