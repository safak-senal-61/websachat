import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// İskelet yüklemenin temel parçası: tek bir gri blok.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    this.height = 12,
    this.width,
    this.radius = AppRadii.chip,
    this.circle = false,
    super.key,
  });

  final double height;
  final double? width;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    width: circle ? height : width,
    decoration: BoxDecoration(
      color: context.colors.surfaceElevated,
      shape: circle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: circle ? null : BorderRadius.circular(radius),
    ),
  );
}

/// Parlayan efekti tek noktadan uygulayan sarmalayıcı. Hareket azaltma
/// açıksa statik kalır.
class SkeletonShimmer extends StatelessWidget {
  const SkeletonShimmer({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion) return child;
    return child
        .animate(onPlay: (c) => c.repeat())
        .shimmer(
          duration: const Duration(milliseconds: 1400),
          color: context.colors.textPrimary.withValues(alpha: .06),
        );
  }
}

/// Liste halindeki satırlar için yükleme iskeleti (avatar + iki satır metin).
class SkeletonLoader extends StatelessWidget {
  const SkeletonLoader({this.rows = 5, this.padding, super.key});

  final int rows;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SkeletonShimmer(
        child: Padding(
          padding:
              padding ??
              const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
          child: Column(
            children: [
              for (var i = 0; i < rows; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    children: [
                      const SkeletonBox(height: 44, circle: true),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            SkeletonBox(height: 12, width: 140),
                            SizedBox(height: AppSpacing.xs),
                            SkeletonBox(height: 10),
                          ],
                        ),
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

/// Eski ekranların kullandığı tam sayfa iskelet. Renkler temadan gelir.
class ShimmerSkeleton extends StatelessWidget {
  const ShimmerSkeleton({this.rows = 4, super.key});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.background,
      child: ClipRect(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: ExcludeSemantics(
            child: SkeletonShimmer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SkeletonBox(height: 26, width: 180),
                  const SizedBox(height: AppSpacing.xs),
                  const SkeletonBox(height: 13, width: 240),
                  const SizedBox(height: AppSpacing.lg),
                  const SkeletonBox(height: 150, radius: AppRadii.large),
                  const SizedBox(height: AppSpacing.md),
                  const Row(
                    children: [
                      Expanded(
                        child: SkeletonBox(height: 96, radius: AppRadii.media),
                      ),
                      SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: SkeletonBox(height: 96, radius: AppRadii.media),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SkeletonLoader(rows: rows, padding: EdgeInsets.zero),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
