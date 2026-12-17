import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class Wordmark extends StatelessWidget {
  const Wordmark({this.fontSize = 25, super.key});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      label: 'Websachat',
      header: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'websachat',
            style: TextStyle(
              fontFamily: 'Fraunces',
              fontSize: fontSize,
              height: 1,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.7,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(width: 3),
          Container(
            width: 5,
            height: 5,
            margin: EdgeInsets.only(top: fontSize * 0.16),
            decoration: BoxDecoration(
              color: colors.accent,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}
