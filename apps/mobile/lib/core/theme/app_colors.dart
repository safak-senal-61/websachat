import 'package:material_ui/material_ui.dart';

@immutable
class WebsachatColors extends ThemeExtension<WebsachatColors> {
  const WebsachatColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.card,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.border,
    required this.divider,
    required this.accent,
    required this.accentSoft,
    required this.strong,
    required this.onStrong,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color card;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color border;
  final Color divider;
  final Color accent;
  final Color accentSoft;
  final Color strong;
  final Color onStrong;
  final Color success;
  final Color warning;
  final Color error;
  final Color info;

  static const light = WebsachatColors(
    background: Color(0xFFF6F3EC),
    surface: Color(0xFFFCFAF4),
    surfaceElevated: Color(0xFFFFFFFF),
    card: Color(0xFFFFFDF8),
    textPrimary: Color(0xFF171714),
    textSecondary: Color(0xFF66645C),
    textDisabled: Color(0xFFA3A096),
    border: Color(0xFFDED9CD),
    divider: Color(0xFFE9E4D9),
    accent: Color(0xFFC44727),
    accentSoft: Color(0xFFF1DCD4),
    strong: Color(0xFF171714),
    onStrong: Color(0xFFF6F3EC),
    success: Color(0xFF2E6B4F),
    warning: Color(0xFF8A5A12),
    error: Color(0xFFB3261E),
    info: Color(0xFF2C5E7A),
  );

  static const dark = WebsachatColors(
    background: Color(0xFF0C0D0B),
    surface: Color(0xFF141512),
    surfaceElevated: Color(0xFF1B1D18),
    card: Color(0xFF171814),
    textPrimary: Color(0xFFF1EEE6),
    textSecondary: Color(0xFFA8A69D),
    textDisabled: Color(0xFF66675F),
    border: Color(0xFF2B2D26),
    divider: Color(0xFF23251F),
    accent: Color(0xFFF17855),
    accentSoft: Color(0xFF3A1D15),
    strong: Color(0xFFF1EEE6),
    onStrong: Color(0xFF141512),
    success: Color(0xFF7FC7A3),
    warning: Color(0xFFE2B15F),
    error: Color(0xFFFF8A80),
    info: Color(0xFF8CC5DF),
  );

  @override
  WebsachatColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? card,
    Color? textPrimary,
    Color? textSecondary,
    Color? textDisabled,
    Color? border,
    Color? divider,
    Color? accent,
    Color? accentSoft,
    Color? strong,
    Color? onStrong,
    Color? success,
    Color? warning,
    Color? error,
    Color? info,
  }) {
    return WebsachatColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      card: card ?? this.card,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textDisabled: textDisabled ?? this.textDisabled,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      strong: strong ?? this.strong,
      onStrong: onStrong ?? this.onStrong,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      info: info ?? this.info,
    );
  }

  @override
  WebsachatColors lerp(WebsachatColors? other, double t) {
    if (other is! WebsachatColors) {
      return this;
    }
    return WebsachatColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      card: Color.lerp(card, other.card, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      strong: Color.lerp(strong, other.strong, t)!,
      onStrong: Color.lerp(onStrong, other.onStrong, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      info: Color.lerp(info, other.info, t)!,
    );
  }
}
