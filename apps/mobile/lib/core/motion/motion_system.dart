import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/ui_sounds.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Centralised motion system.
///
/// Screens and shared components read durations, curves and entrance effects
/// from here so the whole app moves with one language. Every effect is a
/// no-op when the platform asks for reduced motion
/// (`MediaQuery.disableAnimations`).
abstract final class MotionSpec {
  // Durations. Short for taps, standard for local changes, emphasis for
  // page-level reveals.
  static const Duration instant = AppMotion.instant;
  static const Duration short = AppMotion.short;
  static const Duration standard = AppMotion.standard;
  static const Duration emphasis = AppMotion.emphasis;
  static const Duration screen = Duration(milliseconds: 300);

  // Curves.
  /// Standard Material emphasised curve for entrances and shared axis.
  static const Curve emphasized = Cubic(0.2, 0.0, 0.0, 1.0);

  /// Slight overshoot for confirming a tap (like, follow, select).
  static const Curve spring = Cubic(0.34, 1.56, 0.64, 1.0);

  /// Softer overshoot for cards and page slides.
  static const Curve springSoft = Cubic(0.22, 1.12, 0.36, 1.0);

  /// Fast, natural exit curve.
  static const Curve exit = Cubic(0.4, 0.0, 1.0, 1.0);

  /// Returns [duration], or zero when the user asked for less motion.
  static Duration of(BuildContext context, Duration duration) =>
      context.reduceMotion ? Duration.zero : duration;

  /// Maps a visual value to its calm version under reduced motion.
  static double scale(BuildContext context, double value) =>
      context.reduceMotion ? 1.0 : value;
}

/// Fade + slide entrance used for cards, list rows and sections.
///
/// The animation runs once when the widget is first built. [delay] lets a
/// parent stagger its children without extra controllers.
class RevealOnMount extends StatelessWidget {
  const RevealOnMount({
    required this.child,
    this.delay = Duration.zero,
    this.duration = MotionSpec.standard,
    this.offset = const Offset(0, 0.12),
    this.fromScale,
    this.curve = MotionSpec.emphasized,
    super.key,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;

  /// Slide offset in units of the child's size.
  final Offset offset;

  /// Optional starting scale; `null` skips the scale effect.
  final double? fromScale;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion) return child;
    var animated = child
        .animate(delay: delay)
        .fadeIn(duration: duration, curve: curve);
    if (offset != Offset.zero) {
      animated = animated.slide(
        begin: offset,
        end: Offset.zero,
        duration: duration,
        curve: curve,
      );
    }
    if (fromScale != null) {
      animated = animated.scale(
        begin: Offset(fromScale!, fromScale!),
        end: const Offset(1, 1),
        duration: duration,
        curve: curve,
      );
    }
    return animated;
  }
}

/// Convenience wrapper: staggers [RevealOnMount] by list position.
class StaggeredReveal extends StatelessWidget {
  const StaggeredReveal({
    required this.index,
    required this.child,
    this.step = const Duration(milliseconds: 35),
    this.maxSteps = 10,
    this.offset = const Offset(0, 0.12),
    super.key,
  });

  final int index;
  final Widget child;
  final Duration step;
  final int maxSteps;
  final Offset offset;

  @override
  Widget build(BuildContext context) {
    final steps = index.clamp(0, maxSteps);
    return RevealOnMount(delay: step * steps, offset: offset, child: child);
  }
}

/// Haptic, audible and visual feedback helpers for actions and their results.
///
/// Haptics, sounds and motion stay paired here, so a gesture is acknowledged
/// the same way everywhere and the sound can be switched off in one place.
abstract final class MotionFeedback {
  static void navigate() {
    HapticFeedback.selectionClick();
    UiSounds.instance.play(UiSound.navigation);
  }

  /// Light tap confirmation (selection, follow, tab change).
  static void select() {
    HapticFeedback.selectionClick();
    UiSounds.instance.play(UiSound.tap);
  }

  /// Positive confirmation (gift sent, saved, restored).
  static void success() {
    HapticFeedback.lightImpact();
    UiSounds.instance.play(UiSound.success);
  }

  /// Negative feedback (validation error, failed request).
  static void error() {
    HapticFeedback.heavyImpact();
    UiSounds.instance.play(UiSound.error);
  }
}

/// Horizontal shake used for invalid input and failed actions.
class ShakeOnTrigger extends StatefulWidget {
  const ShakeOnTrigger({
    required this.trigger,
    required this.child,
    this.duration = const Duration(milliseconds: 360),
    super.key,
  });

  /// Changes value to replay the shake (for example an error counter).
  final Object? trigger;
  final Widget child;
  final Duration duration;

  @override
  State<ShakeOnTrigger> createState() => _ShakeOnTriggerState();
}

class _ShakeOnTriggerState extends State<ShakeOnTrigger>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void didUpdateWidget(ShakeOnTrigger oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger && !context.reduceMotion) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        if (t == 0 || t == 1) return child!;
        final dx =
            8 * (1 - t) * (t < .2 || (t > .4 && t < .6) || (t > .8) ? 1 : -1);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}

/// Three bouncing dots for "typing…" indicators.
class TypingDots extends StatefulWidget {
  const TypingDots({this.color, this.dotSize = 6, super.key});

  final Color? color;
  final double dotSize;

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.colors.textSecondary;
    return Semantics(
      label: 'Yazıyor',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) SizedBox(width: widget.dotSize * .6),
                Transform.translate(
                  offset: Offset(
                    0,
                    _lift(_controller.value, i) * widget.dotSize * .9,
                  ),
                  child: Opacity(
                    opacity: .5 + _lift(_controller.value, i) * .5,
                    child: Container(
                      width: widget.dotSize,
                      height: widget.dotSize,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  static double _lift(double t, int index) {
    final phase = (t + index * .18) % 1.0;
    if (phase < .5) return Curves.easeOut.transform(phase * 2);
    return 1 - Curves.easeIn.transform((phase - .5) * 2);
  }
}
