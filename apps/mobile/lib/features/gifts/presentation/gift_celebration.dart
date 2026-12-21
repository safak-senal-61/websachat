import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/gift.dart';

/// Shows the rising gift and the burst that follows a successful send.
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
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2300),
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
    final size = MediaQuery.sizeOf(context);

    return IgnorePointer(
      child: Material(
        color: Colors.transparent,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            final rise = Curves.easeOutCubic.transform(
              (t / 0.46).clamp(0.0, 1.0),
            );
            final burst = ((t - 0.42) / 0.34).clamp(0.0, 1.0);
            final fade = ((t - 0.74) / 0.26).clamp(0.0, 1.0);
            final labelIn = ((t - 0.24) / 0.22).clamp(0.0, 1.0);
            final mainOpacity = (1 - fade).clamp(0.0, 1.0);
            final mainScale = 0.62 + rise * 0.48 + burst * 0.34;

            return Stack(
              fit: StackFit.expand,
              children: [
                if (burst > 0 && burst < 1)
                  CustomPaint(
                    painter: _GiftBurstPainter(
                      progress: burst,
                      accent: colors.accent,
                      secondary: colors.textPrimary,
                    ),
                  ),
                Center(
                  child: Transform.translate(
                    offset: Offset(0, (1 - rise) * size.height * 0.48),
                    child: Transform.scale(
                      scale: mainScale,
                      child: Opacity(
                        opacity: mainOpacity,
                        child: Container(
                          width: 174,
                          height: 174,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                colors.accent.withValues(alpha: 0.20),
                                colors.accent.withValues(alpha: 0.03),
                                Colors.transparent,
                              ],
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Image.asset(
                              widget.gift.asset,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.card_giftcard_rounded,
                                size: 84,
                                color: colors.accent,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: const Alignment(0, 0.56),
                  child: Opacity(
                    opacity: labelIn * (1 - fade),
                    child: Transform.translate(
                      offset: Offset(0, (1 - labelIn) * 18),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 32),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: colors.background.withValues(alpha: 0.86),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: colors.accent.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${widget.gift.name} × ${widget.qty}',
                              textAlign: TextAlign.center,
                              style: context.text.titleMedium?.copyWith(
                                color: colors.textPrimary,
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
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _GiftBurstPainter extends CustomPainter {
  const _GiftBurstPainter({
    required this.progress,
    required this.accent,
    required this.secondary,
  });

  final double progress;
  final Color accent;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..style = PaintingStyle.fill;
    final eased = Curves.easeOutCubic.transform(progress);
    final opacity = (1 - progress).clamp(0.0, 1.0);

    for (var i = 0; i < 26; i++) {
      final angle = (math.pi * 2 / 26) * i + (i.isEven ? 0.12 : -0.08);
      final distance = 54 + eased * (132 + (i % 5) * 16);
      final radius = (7 - (i % 4)) * (1 - eased * 0.65);
      final point = center + Offset(math.cos(angle), math.sin(angle)) * distance;
      paint.color = (i % 3 == 0 ? secondary : accent).withValues(
        alpha: 0.85 * opacity,
      );
      canvas.drawCircle(point, radius, paint);
    }

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = accent.withValues(alpha: 0.55 * opacity);
    canvas.drawCircle(center, 46 + eased * 112, ringPaint);
    canvas.drawCircle(
      center,
      28 + eased * 78,
      ringPaint..color = secondary.withValues(alpha: 0.18 * opacity),
    );
  }

  @override
  bool shouldRepaint(_GiftBurstPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accent != accent ||
      oldDelegate.secondary != secondary;
}
