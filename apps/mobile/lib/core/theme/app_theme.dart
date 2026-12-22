import 'package:animations/animations.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static final ThemeData light = _build(
    brightness: Brightness.light,
    colors: WebsachatColors.light,
  );

  static final ThemeData dark = _build(
    brightness: Brightness.dark,
    colors: WebsachatColors.dark,
  );

  static ThemeData _build({
    required Brightness brightness,
    required WebsachatColors colors,
  }) {
    final isLight = brightness == Brightness.light;
    final onAccent = isLight
        ? const Color(0xFFFFFBF7)
        : const Color(0xFF15131D);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: colors.accent,
          brightness: brightness,
        ).copyWith(
          primary: colors.accent,
          onPrimary: onAccent,
          secondary: colors.strong,
          onSecondary: colors.onStrong,
          error: colors.error,
          onError: isLight ? const Color(0xFFFFFBF9) : const Color(0xFF2A0907),
          surface: colors.background,
          onSurface: colors.textPrimary,
          outline: colors.border,
          outlineVariant: colors.divider,
        );

    final textTheme = AppTypography.textTheme(colors);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.background,
      dividerColor: colors.divider,
      fontFamily: AppTypography.uiFamily,
      textTheme: textTheme,
      iconTheme: IconThemeData(color: colors.textPrimary, size: 22),
      splashFactory: InkRipple.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SharedAxisPageTransitionsBuilder(
            transitionType: SharedAxisTransitionType.horizontal,
          ),
          TargetPlatform.iOS: SharedAxisPageTransitionsBuilder(
            transitionType: SharedAxisTransitionType.horizontal,
          ),
        },
      ),
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: <ThemeExtension<dynamic>>[colors],
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        modalBackgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheet),
          ),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.accent,
        selectionColor: colors.accentSoft,
        selectionHandleColor: colors.accent,
      ),
      dividerTheme: DividerThemeData(
        color: colors.divider,
        thickness: 1,
        space: 1,
      ),
    );
  }
}

extension WebsachatThemeContext on BuildContext {
  WebsachatColors get colors =>
      Theme.of(this).extension<WebsachatColors>() ?? WebsachatColors.light;

  TextTheme get text => Theme.of(this).textTheme;

  bool get reduceMotion => MediaQuery.of(this).disableAnimations;
}
