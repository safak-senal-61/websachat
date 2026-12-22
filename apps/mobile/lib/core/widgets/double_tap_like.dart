import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Çift dokunuşta dokunulan noktada kalp patlaması gösterir ve [onLike]
/// çağırır. Zaten beğenilmişse yalnızca animasyon oynar.
class DoubleTapLike extends StatefulWidget {
  const DoubleTapLike({
    required this.child,
    required this.onLike,
    this.liked = false,
    super.key,
  });

  final Widget child;
  final VoidCallback onLike;
  final bool liked;

  @override
  State<DoubleTapLike> createState() => _DoubleTapLikeState();
}

class _Burst {
  _Burst(this.id, this.at);
  final int id;
  final Offset at;
}

class _DoubleTapLikeState extends State<DoubleTapLike> {
  final _bursts = <_Burst>[];
  Offset _tap = Offset.zero;
  int _seq = 0;

  void _fire() {
    HapticFeedback.mediumImpact();
    if (!widget.liked) widget.onLike();
    final burst = _Burst(_seq++, _tap);
    setState(() => _bursts.add(burst));
  }

  void _done(int id) {
    if (!mounted) return;
    setState(() => _bursts.removeWhere((b) => b.id == id));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onDoubleTapDown: (d) => _tap = d.localPosition,
      onDoubleTap: _fire,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          widget.child,
          for (final b in _bursts)
            Positioned(
              left: b.at.dx - 100,
              top: b.at.dy - 100,
              width: 200,
              height: 200,
              child: IgnorePointer(
                child: _HeartBurst(
                  key: ValueKey(b.id),
                  onDone: () => _done(b.id),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeartBurst extends StatefulWidget {
  const _HeartBurst({required this.onDone, super.key});

  final VoidCallback onDone;

  @override
  State<_HeartBurst> createState() => _HeartBurstState();
}

class _HeartBurstState extends State<_HeartBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final pop = Curves.elasticOut.transform((t / 0.55).clamp(0.0, 1.0));
        final fade = t < 0.65 ? 1.0 : 1 - ((t - 0.65) / 0.35);
        final lift = -30 * Curves.easeOut.transform(t);
        final out = Curves.easeOutCubic.transform((t / 0.8).clamp(0.0, 1.0));
        final kids = <Widget>[];
        for (var i = 0; i < 8; i++) {
          final ang = 2 * math.pi * i / 8 + 0.3;
          final r = 36 + 52 * out;
          kids.add(
            Positioned(
              left: 100 + math.cos(ang) * r - 7,
              top: 100 + math.sin(ang) * r - 7 + lift,
              child: Opacity(
                opacity: fade.clamp(0.0, 1.0) * (1 - out * 0.5),
                child: Transform.rotate(
                  angle: ang,
                  child: Icon(
                    Icons.favorite_rounded,
                    size: 14 - out * 4,
                    color: i.isEven
                        ? const Color(0xFFFF5C93)
                        : const Color(0xFFFFB3D1),
                  ),
                ),
              ),
            ),
          );
        }
        kids.add(
          Positioned(
            left: 100 - 44,
            top: 100 - 44 + lift,
            width: 88,
            height: 88,
            child: Opacity(
              opacity: fade.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: pop,
                child: ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (r) => const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFF7AB0), Color(0xFFFF2D6F)],
                  ).createShader(r),
                  child: const Icon(
                    Icons.favorite_rounded,
                    size: 88,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        );
        return Stack(clipBehavior: Clip.none, children: kids);
      },
    );
  }
}
