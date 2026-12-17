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

abstract final class AppRadii {
  static const double control = 12;
  static const double media = 16;
  static const double sheet = 20;
  static const double large = 24;
}

abstract final class AppMotion {
  static const Duration short = Duration(milliseconds: 160);
  static const Duration standard = Duration(milliseconds: 240);
  static const Duration emphasis = Duration(milliseconds: 320);
}

abstract final class AppSizes {
  static const double minTapTarget = 48;
  static const double contentMaxWidth = 640;
  static const double avatarSmall = 32;
  static const double avatarMedium = 40;
  static const double topBarHeight = 64;
}
