import 'package:material_ui/material_ui.dart';

/// Vector icon with a soft dimensional rim. Sharp at every pixel density.
class GlossyIcon extends StatelessWidget {
  const GlossyIcon(
    this.icon, {
    this.size = 32,
    this.color = const Color(0xFF9362E9),
    this.selected = false,
    super.key,
  });
  final IconData icon;
  final double size;
  final Color color;
  final bool selected;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Transform.translate(
          offset: Offset(0, size * .045),
          child: Icon(
            icon,
            size: size * .86,
            color: Color.lerp(color, Colors.black, .26),
          ),
        ),
        Icon(
          icon,
          size: size * .84,
          color: color,
          shadows: [
            Shadow(
              color: color.withValues(alpha: .18),
              blurRadius: size * .15,
              offset: Offset(0, size * .05),
            ),
          ],
        ),
        Positioned(
          top: size * .19,
          left: size * .29,
          child: Container(
            width: size * .16,
            height: size * .045,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .75),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    ),
  );
}
