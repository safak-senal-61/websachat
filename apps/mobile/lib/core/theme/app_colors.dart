import 'package:material_ui/material_ui.dart';

/// Semantic colour tokens. Screens read these through `context.colors`
/// instead of using colour literals.
///
/// Hierarchy (low to high): [background] < [surface] < [surfaceElevated].
/// [card] equals [surface] unless a screen needs a distinct tone.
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
    required this.onAccent,
    required this.accentSoft,
    required this.strong,
    required this.onStrong,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    required this.vip,
    required this.onVip,
    required this.live,
    required this.scrim,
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

  /// Single brand accent. Used for links, selection, focus and small emphasis.
  final Color accent;
  final Color onAccent;
  final Color accentSoft;

  /// High-contrast inverse tone used for primary buttons.
  final Color strong;
  final Color onStrong;

  final Color success;
  final Color warning;
  final Color error;
  final Color info;

  /// Reserved for VIP / premium markers only.
  final Color vip;
  final Color onVip;

  /// Live and recording indicators only.
  final Color live;

  /// Modal barrier and media overlays.
  final Color scrim;

  static const light = WebsachatColors(
    background: Color(0xFFE3FDFD),
    surface: Color(0xFFF5FEFE),
    surfaceElevated: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF10333A),
    textSecondary: Color(0xFF48696F),
    textDisabled: Color(0xFF8CA6AB),
    border: Color(0xFFA6E3E9),
    divider: Color(0xFFCBF1F5),
    accent: Color(0xFF0E6E74),
    onAccent: Color(0xFFE3FDFD),
    accentSoft: Color(0xFFCBF1F5),
    strong: Color(0xFF12454A),
    onStrong: Color(0xFFE3FDFD),
    success: Color(0xFF1E7A5A),
    warning: Color(0xFF9A6410),
    error: Color(0xFFB0332F),
    info: Color(0xFF1C6C82),
    vip: Color(0xFFE86A35),
    onVip: Color(0xFFFFF4EC),
    live: Color(0xFFD93A45),
    scrim: Color(0x9910333A),
  );

  static const dark = WebsachatColors(
    background: Color(0xFF0F1113),
    surface: Color(0xFF171A1D),
    surfaceElevated: Color(0xFF1F2327),
    card: Color(0xFF171A1D),
    textPrimary: Color(0xFFECEEEF),
    textSecondary: Color(0xFFA0A7AB),
    textDisabled: Color(0xFF5E666B),
    border: Color(0xFF2A2F33),
    divider: Color(0xFF202427),
    accent: Color(0xFF3FD0C2),
    onAccent: Color(0xFF04201E),
    accentSoft: Color(0xFF12302E),
    strong: Color(0xFFECEEEF),
    onStrong: Color(0xFF0F1113),
    success: Color(0xFF6FCF97),
    warning: Color(0xFFE5B454),
    error: Color(0xFFF2766B),
    info: Color(0xFF7DB7E6),
    vip: Color(0xFFE3B84F),
    onVip: Color(0xFF1C1500),
    live: Color(0xFFFF5964),
    scrim: Color(0xB3050607),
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
    Color? onAccent,
    Color? accentSoft,
    Color? strong,
    Color? onStrong,
    Color? success,
    Color? warning,
    Color? error,
    Color? info,
    Color? vip,
    Color? onVip,
    Color? live,
    Color? scrim,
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
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      strong: strong ?? this.strong,
      onStrong: onStrong ?? this.onStrong,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      info: info ?? this.info,
      vip: vip ?? this.vip,
      onVip: onVip ?? this.onVip,
      live: live ?? this.live,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  WebsachatColors lerp(WebsachatColors? other, double t) {
    if (other is! WebsachatColors) {
      return this;
    }
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return WebsachatColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceElevated: mix(surfaceElevated, other.surfaceElevated),
      card: mix(card, other.card),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textDisabled: mix(textDisabled, other.textDisabled),
      border: mix(border, other.border),
      divider: mix(divider, other.divider),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      accentSoft: mix(accentSoft, other.accentSoft),
      strong: mix(strong, other.strong),
      onStrong: mix(onStrong, other.onStrong),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      error: mix(error, other.error),
      info: mix(info, other.info),
      vip: mix(vip, other.vip),
      onVip: mix(onVip, other.onVip),
      live: mix(live, other.live),
      scrim: mix(scrim, other.scrim),
    );
  }
}
