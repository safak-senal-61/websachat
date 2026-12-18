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
    background: Color(0xFFF5FAFF),
    surface: Color(0xFFFBFDFF),
    surfaceElevated: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF14233D),
    textSecondary: Color(0xFF5C6A80),
    textDisabled: Color(0xFF9AA8BA),
    border: Color(0xFFDCE6F1),
    divider: Color(0xFFE7EEF6),
    accent: Color(0xFF08BFD0),
    accentSoft: Color(0xFFE0F8FB),
    strong: Color(0xFF172B4D),
    onStrong: Color(0xFFFFFFFF),
    success: Color(0xFF237B58),
    warning: Color(0xFF986118),
    error: Color(0xFFB32635),
    info: Color(0xFF1765B3),
  );

  static const dark = WebsachatColors(
    background: Color(0xFF101A2D),
    surface: Color(0xFF15223A),
    surfaceElevated: Color(0xFF1B2B47),
    card: Color(0xFF1B2B47),
    textPrimary: Color(0xFFF5F9FF),
    textSecondary: Color(0xFFB4C2D8),
    textDisabled: Color(0xFF71819B),
    border: Color(0xFF30415E),
    divider: Color(0xFF263650),
    accent: Color(0xFF11C6D5),
    accentSoft: Color(0xFF1D3B55),
    strong: Color(0xFF172B4D),
    onStrong: Color(0xFFFFFFFF),
    success: Color(0xFF62D5A1),
    warning: Color(0xFFFFC857),
    error: Color(0xFFFF8A9A),
    info: Color(0xFF8FC5FF),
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
