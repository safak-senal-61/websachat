import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'social_art.dart';

class Wordmark extends StatelessWidget {
  const Wordmark({this.fontSize = 27, super.key});
  final double fontSize;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        art(cat, fontSize * 1.75),
        const SizedBox(width: 6),
        Text.rich(
          TextSpan(
            text: 'Websa',
            children: [
              TextSpan(
                text: 'chat',
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? pink
                      : context.colors.strong,
                ),
              ),
            ],
          ),
          style: context.text.titleLarge?.copyWith(
            fontFamily: 'Nunito',
            fontSize: fontSize,
            letterSpacing: -1,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    ),
  );
}
