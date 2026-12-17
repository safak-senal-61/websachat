import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  static const String uiFamily = 'Manrope';
  static const String displayFamily = 'Fraunces';

  static TextTheme textTheme(WebsachatColors colors) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: displayFamily,
        fontSize: 44,
        height: 46 / 44,
        fontWeight: FontWeight.w600,
        letterSpacing: -1.3,
        color: colors.textPrimary,
      ),
      displayMedium: TextStyle(
        fontFamily: displayFamily,
        fontSize: 36,
        height: 40 / 36,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.9,
        color: colors.textPrimary,
      ),
      displaySmall: TextStyle(
        fontFamily: displayFamily,
        fontSize: 32,
        height: 36 / 32,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.7,
        color: colors.textPrimary,
      ),
      headlineLarge: TextStyle(
        fontFamily: displayFamily,
        fontSize: 30,
        height: 34 / 30,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
        color: colors.textPrimary,
      ),
      headlineMedium: TextStyle(
        fontFamily: displayFamily,
        fontSize: 26,
        height: 30 / 26,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        color: colors.textPrimary,
      ),
      headlineSmall: TextStyle(
        fontFamily: displayFamily,
        fontSize: 23,
        height: 28 / 23,
        fontWeight: FontWeight.w600,
        color: colors.textPrimary,
      ),
      titleLarge: TextStyle(
        fontFamily: uiFamily,
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: colors.textPrimary,
      ),
      titleMedium: TextStyle(
        fontFamily: uiFamily,
        fontSize: 17,
        height: 23 / 17,
        fontWeight: FontWeight.w600,
        color: colors.textPrimary,
      ),
      titleSmall: TextStyle(
        fontFamily: uiFamily,
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w600,
        color: colors.textPrimary,
      ),
      bodyLarge: TextStyle(
        fontFamily: uiFamily,
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        color: colors.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontFamily: uiFamily,
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
        color: colors.textPrimary,
      ),
      bodySmall: TextStyle(
        fontFamily: uiFamily,
        fontSize: 13,
        height: 19 / 13,
        fontWeight: FontWeight.w400,
        color: colors.textSecondary,
      ),
      labelLarge: TextStyle(
        fontFamily: uiFamily,
        fontSize: 14,
        height: 18 / 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: colors.textPrimary,
      ),
      labelMedium: TextStyle(
        fontFamily: uiFamily,
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: colors.textSecondary,
      ),
      labelSmall: TextStyle(
        fontFamily: uiFamily,
        fontSize: 11,
        height: 15 / 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: colors.textSecondary,
      ),
    );
  }
}
