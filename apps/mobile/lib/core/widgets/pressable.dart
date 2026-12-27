import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../motion/motion_system.dart';

/// Basınca hafifçe küçülen, bırakınca yaylanarak geri dönen dokunma sarmalayıcı.
class Pressable extends StatefulWidget {
  const Pressable({
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.pressedScale = 0.94,
    this.haptic = true,
    this.behavior = HitTestBehavior.opaque,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final bool haptic;
  final HitTestBehavior behavior;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value && mounted) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: widget.behavior,
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) MotionFeedback.select();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.mediumImpact();
              widget.onLongPress!();
            },
      child: AnimatedScale(
        scale: _down ? MotionSpec.scale(context, widget.pressedScale) : 1,
        duration: MotionSpec.of(
          context,
          Duration(milliseconds: _down ? 90 : 220),
        ),
        curve: _down ? Curves.easeOut : MotionSpec.spring,
        child: AnimatedOpacity(
          opacity: _down ? .85 : 1,
          duration: MotionSpec.of(context, const Duration(milliseconds: 120)),
          child: widget.child,
        ),
      ),
    );
  }
}
