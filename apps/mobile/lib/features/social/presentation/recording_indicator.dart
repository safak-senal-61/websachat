import 'package:websachat/core/widgets/social_decoration.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Ses kaydi surerken yanip sonen nokta. Hareket azaltma acikken sabit kalir.
class RecordingIndicator extends StatefulWidget {
  const RecordingIndicator({required this.color, this.size = 8, super.key});

  final Color color;
  final double size;

  @override
  State<RecordingIndicator> createState() => _RecordingIndicatorState();
}

class _RecordingIndicatorState extends State<RecordingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _ctrl.repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: widget.size,
      height: widget.size,
      decoration: SocialDecoration(color: widget.color, shape: BoxShape.circle),
    );
    if (context.reduceMotion) return dot;
    return FadeTransition(
      opacity: Tween<double>(
        begin: 0.35,
        end: 1,
      ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut)),
      child: dot,
    );
  }
}
