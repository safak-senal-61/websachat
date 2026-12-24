import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// The exported design JSON was authored with a violet/acid-green palette.
/// Every colour read from those files passes through [FigmaPalette.map] so
/// the exported screens follow the app's design tokens without editing the
/// 30 JSON assets.
abstract final class FigmaPalette {
  static const _d = WebsachatColors.dark;

  static final Map<int, Color> _legacy = {
    0xFFF7F4FF: _d.textPrimary,
    0xFFBFB7CF: _d.textSecondary,
    0xFF211E2D: _d.surface,
    0xFF2B2639: _d.surfaceElevated,
    0xFFD8FF76: _d.accent,
    0xFF3B344A: _d.border,
    0xFF202516: _d.accentSoft,
    0xFF15131D: _d.background,
    0xFF6C627F: const Color(0xFF6B7378),
    0xFF191621: const Color(0xFF121416),
    0xFFBC9FFF: _d.info,
    0xFFFF8DBA: _d.error,
    0xFF293025: const Color(0xFF14302E),
    0xFF829348: const Color(0xFF2F8F88),
    0x24FF8DBA: _d.error.withAlpha(0x24),
    0x24D8FF76: _d.accent.withAlpha(0x24),
    0x24BC9FFF: _d.info.withAlpha(0x24),
    0xFF3D3352: const Color(0xFF2A3034),
    0xFF231D33: const Color(0xFF171B1E),
    0xFF3B3155: const Color(0xFF2D3438),
    0xFF343621: const Color(0xFF1E2E2C),
    0xFF291F33: const Color(0xFF1B2023),
    0xAD15131D: _d.background.withAlpha(0xAD),
    0x80BFB7CF: _d.textSecondary.withAlpha(0x80),
  };

  static Color map(Color color) => _legacy[color.toARGB32()] ?? color;

  static Color parse(String argb) =>
      map(Color(int.parse(argb, radix: 16)));

  /// Avatar fallbacks. Muted tones, no purple.
  static const avatarTones = <Color>[
    Color(0xFF3FD0C2),
    Color(0xFFE5B454),
    Color(0xFF7DB7E6),
    Color(0xFF6FCF97),
    Color(0xFFF2A07B),
  ];
}
