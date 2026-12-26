import 'package:material_ui/material_ui.dart';

import '../motion/motion_system.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Websachat'ın "premium" buton ailesi.
///
/// Görsel dil, üretilen PNG buton setiyle aynı: yumuşak gradyan gövde, ince
/// üst parlama, hafif iç derinlik ve basınca yaylanan geri bildirim. PNG
/// yerine kodla çizildiği için metin, dil, tema ve durumlar (yükleme, devre
/// dışı, rozet) dinamik kalır.
enum PremiumTone {
  /// Birincil eylem: koyu mürekkep gövde, açık metin.
  ink,

  /// Premium / VIP vurgusu: şampanya altını gövde, koyu metin.
  gold,

  /// Hediye ve kutlama eylemleri: mercan gövde, beyaz metin.
  coral,

  /// Marka vurgusu: petrol yeşili gövde, beyaz metin.
  teal,

  /// İkincil eylem: yüzey gövde, çerçeveli, metin rengi temaya bağlı.
  outline,
}

class PremiumButton extends StatelessWidget {
  const PremiumButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.tone = PremiumTone.ink,
    this.loading = false,
    this.expand = true,
    this.height = 48,
    this.badge,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final PremiumTone tone;
  final bool loading;
  final bool expand;
  final double height;

  /// Butonun sağ üst köşesinde küçük sayaç rozeti.
  final int? badge;

  bool get _enabled => onPressed != null && !loading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final palette = _palette(colors);

    final content = AnimatedSwitcher(
      duration: MotionSpec.of(context, MotionSpec.short),
      switchInCurve: MotionSpec.springSoft,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: animation, child: child),
      ),
      child: loading
          ? SizedBox(
              key: const ValueKey('loading'),
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: palette.foreground,
              ),
            )
          : Row(
              key: ValueKey('label:$label'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: context.text.labelLarge?.copyWith(
                      color: palette.foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Icon(icon, size: 18, color: palette.foreground),
                ],
              ],
            ),
    );

    final button = Opacity(
      opacity: _enabled ? 1 : 0.45,
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [palette.top, palette.bottom],
          ),
          borderRadius: BorderRadius.circular(AppRadii.control + 2),
          border: Border.all(color: palette.rim, width: 1),
          boxShadow: palette.glow
              ? [
                  BoxShadow(
                    color: palette.bottom.withValues(alpha: 0.32),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Üst kenardaki ince parlama: butona hafif hacim verir.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: IgnorePointer(
                child: Container(
                  height: height * 0.42,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppRadii.control + 1),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(
                          alpha: tone == PremiumTone.outline ? 0.28 : 0.20,
                        ),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            content,
          ],
        ),
      ),
    );

    final scaled = _PremiumPressScale(
      enabled: _enabled,
      onTap: onPressed,
      child: button,
    );

    final badged = badge == null || badge! <= 0
        ? scaled
        : Stack(
            clipBehavior: Clip.none,
            children: [
              scaled,
              Positioned(right: -6, top: -6, child: _CountBadge(count: badge!)),
            ],
          );

    final result = Semantics(
      button: true,
      enabled: _enabled,
      label: label,
      child: badged,
    );
    if (!expand) return result;
    return SizedBox(width: double.infinity, child: result);
  }

  _PremiumPalette _palette(WebsachatColors colors) {
    switch (tone) {
      case PremiumTone.ink:
        return _PremiumPalette(
          top: colors.strong,
          bottom: colors.strong,
          rim: colors.strong,
          foreground: colors.onStrong,
          glow: false,
        );
      case PremiumTone.gold:
        return const _PremiumPalette(
          top: Color(0xFFF5D98B),
          bottom: Color(0xFFD8A63F),
          rim: Color(0xFFB8892F),
          foreground: Color(0xFF2A1E12),
          glow: true,
        );
      case PremiumTone.coral:
        return const _PremiumPalette(
          top: Color(0xFFFF7A78),
          bottom: Color(0xFFD93A50),
          rim: Color(0xFFB32B3E),
          foreground: Color(0xFFFFFFFF),
          glow: true,
        );
      case PremiumTone.teal:
        return _PremiumPalette(
          top: colors.accent,
          bottom: colors.accent,
          rim: colors.accent,
          foreground: colors.onAccent,
          glow: false,
        );
      case PremiumTone.outline:
        return _PremiumPalette(
          top: colors.surfaceElevated,
          bottom: colors.surface,
          rim: colors.border,
          foreground: colors.textPrimary,
          glow: false,
        );
    }
  }
}

class _PremiumPalette {
  const _PremiumPalette({
    required this.top,
    required this.bottom,
    required this.rim,
    required this.foreground,
    required this.glow,
  });

  final Color top;
  final Color bottom;
  final Color rim;
  final Color foreground;
  final bool glow;
}

/// Dairesel ikon butonu. Sesli oda ve canlı yayın kontrolleri için üretilen
/// yuvarlak PNG butonlarla aynı dilde çalışır.
class PremiumIconButton extends StatelessWidget {
  const PremiumIconButton({
    required this.icon,
    required this.onPressed,
    this.tone = PremiumTone.outline,
    this.size = 48,
    this.semanticLabel,
    this.selected = false,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final PremiumTone tone;
  final double size;
  final String? semanticLabel;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final Color background;
    final Color foreground;
    switch (tone) {
      case PremiumTone.gold:
        background = const Color(0xFFE8C56A);
        foreground = const Color(0xFF2A1E12);
      case PremiumTone.coral:
        background = const Color(0xFFE8455A);
        foreground = Colors.white;
      case PremiumTone.teal:
        background = colors.accent;
        foreground = colors.onAccent;
      case PremiumTone.ink:
        background = colors.strong;
        foreground = colors.onStrong;
      case PremiumTone.outline:
        background = colors.surfaceElevated;
        foreground = selected ? colors.accent : colors.textPrimary;
    }
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: semanticLabel,
      child: _PremiumPressScale(
        enabled: enabled,
        onTap: onPressed,
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? colors.accent : colors.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Icon(icon, size: size * 0.44, color: foreground),
          ),
        ),
      ),
    );
  }
}

class _PremiumPressScale extends StatefulWidget {
  const _PremiumPressScale({
    required this.enabled,
    required this.child,
    this.onTap,
  });

  final bool enabled;
  final VoidCallback? onTap;
  final Widget child;

  @override
  State<_PremiumPressScale> createState() => _PremiumPressScaleState();
}

class _PremiumPressScaleState extends State<_PremiumPressScale> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value && mounted) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && _down;
    return Listener(
      onPointerDown: widget.enabled ? (_) => _set(true) : null,
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedScale(
          scale: active ? MotionSpec.scale(context, 0.96) : 1,
          duration: Duration(milliseconds: active ? 90 : 240),
          curve: active ? Curves.easeOut : MotionSpec.spring,
          child: widget.child,
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      constraints: const BoxConstraints(minWidth: 20),
      decoration: BoxDecoration(
        color: const Color(0xFFD92D3A),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: context.colors.background, width: 2),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        textAlign: TextAlign.center,
        style: context.text.labelSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          height: 1.1,
        ),
      ),
    );
  }
}
