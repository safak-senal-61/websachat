import 'package:material_ui/material_ui.dart';

import '../motion/motion_system.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// App-wide primary action. Grows slightly while pressed and springs back on
/// release; loading state swaps the label for a spinner with a fade.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final button = SizedBox(
      height: 44,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: colors.strong,
          foregroundColor: colors.onStrong,
          disabledBackgroundColor: colors.border,
          disabledForegroundColor: colors.textDisabled,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: AnimatedSwitcher(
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
                    color: colors.onStrong,
                  ),
                )
              : Row(
                  key: ValueKey('label:$label'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(label, textAlign: TextAlign.center),
                    ),
                    if (icon != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Icon(icon, size: 18),
                    ],
                  ],
                ),
        ),
      ),
    );

    final wrapped = Padding(
      padding: EdgeInsets.zero,
      child: button,
    );

    final scaled = _PressScale(
      enabled: onPressed != null && !loading,
      child: wrapped,
    );
    if (!expand) {
      return scaled;
    }
    return SizedBox(width: double.infinity, child: scaled);
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final button = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.textPrimary,
          disabledForegroundColor: colors.textDisabled,
          side: BorderSide(color: colors.border),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(label, textAlign: TextAlign.center),
            ),
            if (icon != null) ...[
              const SizedBox(width: AppSpacing.xs),
              Icon(icon, size: 18),
            ],
          ],
        ),
      ),
    );

    final scaled = _PressScale(
      enabled: onPressed != null,
      child: button,
    );
    if (!expand) {
      return scaled;
    }
    return SizedBox(width: double.infinity, child: scaled);
  }
}

/// Subtle spring scale around a real button. Uses [Listener] so it never
/// competes with the button's own gesture recognizer.
class _PressScale extends StatefulWidget {
  const _PressScale({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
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
      child: AnimatedScale(
        scale: active ? MotionSpec.scale(context, 0.97) : 1,
        duration: Duration(milliseconds: active ? 90 : 240),
        curve: active ? Curves.easeOut : MotionSpec.spring,
        child: widget.child,
      ),
    );
  }
}
