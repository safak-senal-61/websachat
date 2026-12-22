import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

/// Veri çekilirken gösterilen, parlayan iskelet yükleme görünümü.
class ShimmerSkeleton extends StatelessWidget {
  const ShimmerSkeleton({
    this.background = const Color(0xFF15131D),
    this.base = const Color(0xFF211E2D),
    this.rows = 4,
    super.key,
  });

  final Color background;
  final Color base;
  final int rows;

  Widget _box(double h, {double? w, double r = 14}) => Container(
    height: h,
    width: w,
    decoration: BoxDecoration(
      color: base,
      borderRadius: BorderRadius.circular(r),
    ),
  );

  Widget _row() => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: base, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _box(13, w: 140, r: 7),
              const SizedBox(height: 8),
              _box(11, r: 6),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: ClipRect(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child:
              Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _box(26, w: 180, r: 8),
                      const SizedBox(height: 10),
                      _box(13, w: 240, r: 7),
                      const SizedBox(height: 20),
                      _box(150, r: 22),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(child: _box(96, r: 18)),
                          const SizedBox(width: 12),
                          Expanded(child: _box(96, r: 18)),
                        ],
                      ),
                      const SizedBox(height: 22),
                      for (var i = 0; i < rows; i++) _row(),
                    ],
                  )
                  .animate(onPlay: (c) => c.repeat())
                  .shimmer(
                    duration: const Duration(milliseconds: 1400),
                    color: Colors.white.withValues(alpha: 0.09),
                  ),
        ),
      ),
    );
  }
}
