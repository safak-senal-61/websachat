import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class Wordmark extends StatelessWidget {
  const Wordmark({this.fontSize = 27, super.key});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      label: 'Yankı',
      header: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: fontSize + 7,
            height: fontSize + 7,
            decoration: BoxDecoration(
              color: colors.accent,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.graphic_eq,
              size: fontSize * .58,
              color: colors.onStrong,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'yankı.',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: fontSize,
              height: 1,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
