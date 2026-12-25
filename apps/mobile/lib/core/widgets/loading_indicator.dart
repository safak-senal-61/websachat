import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Tek tip yükleme göstergesi. Hareket azaltma açıksa sabit bir halka çizer.
class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({
    this.size = AppSizes.iconLarge,
    this.color,
    this.label,
    super.key,
  });

  final double size;
  final Color? color;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: label ?? 'Yükleniyor',
      liveRegion: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(
          strokeWidth: size > 28 ? 3 : 2,
          strokeCap: StrokeCap.round,
          color: color ?? colors.accent,
          value: context.reduceMotion ? .66 : null,
        ),
      ),
    );
  }
}
