import 'package:material_ui/material_ui.dart';

/// 4 pt spacing scale. Prefer these over raw numbers.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;
  static const double huge = 48;
  static const double giant = 64;

  static const double screenHorizontal = lg;
  static const double screenHorizontalWide = xxl;
}

/// Corner radii. Three steps cover almost everything:
/// [control] for inputs and buttons, [media] for tiles and cards,
/// [sheet] for modal surfaces. [pill] is for chips and badges.
abstract final class AppRadii {
  static const double chip = 8;
  static const double control = 12;
  static const double media = 16;
  static const double sheet = 20;
  static const double large = 24;
  static const double pill = 999;
}

abstract final class AppMotion {
  static const Duration instant = Duration(milliseconds: 90);
  static const Duration short = Duration(milliseconds: 160);
  static const Duration standard = Duration(milliseconds: 240);
  static const Duration emphasis = Duration(milliseconds: 320);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
}

abstract final class AppSizes {
  static const double minTapTarget = 48;
  static const double contentMaxWidth = 640;
  static const double topBarHeight = 56;

  static const double controlHeight = 48;
  static const double controlHeightCompact = 40;

  static const double iconSmall = 16;
  static const double iconMedium = 20;
  static const double iconLarge = 24;

  static const double avatarXSmall = 24;
  static const double avatarSmall = 32;
  static const double avatarMedium = 40;
  static const double avatarLarge = 56;
  static const double avatarXLarge = 88;
}

/// Layout breakpoints in logical pixels.
abstract final class AppBreakpoints {
  static const double compact = 600;
  static const double medium = 840;
  static const double expanded = 1200;
}

extension AppLayoutContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  bool get isCompactWidth => screenWidth < AppBreakpoints.compact;

  /// Horizontal page padding that grows on wide screens.
  double get pageGutter => isCompactWidth
      ? AppSpacing.screenHorizontal
      : AppSpacing.screenHorizontalWide;
}

/// Standard shadows. Dark theme relies on surface tone, so shadows are
/// intentionally faint there.
abstract final class AppElevation {
  static List<BoxShadow> none = const [];

  static List<BoxShadow> low(Brightness brightness) => [
    BoxShadow(
      color: Color(brightness == Brightness.light ? 0x14101214 : 0x66000000),
      blurRadius: 6,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> medium(Brightness brightness) => [
    BoxShadow(
      color: Color(brightness == Brightness.light ? 0x1F101214 : 0x80000000),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> high(Brightness brightness) => [
    BoxShadow(
      color: Color(brightness == Brightness.light ? 0x29101214 : 0x99000000),
      blurRadius: 32,
      offset: const Offset(0, 14),
    ),
  ];
}
