import 'package:material_ui/material_ui.dart';

class Wordmark extends StatelessWidget {
  const Wordmark({this.fontSize = 27, super.key});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Websachat',
      header: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/websachat_logo.webp',
            width: fontSize + 10,
            height: fontSize + 10,
            fit: BoxFit.contain,
            semanticLabel: 'Websachat logosu',
          ),
          const SizedBox(width: 7),
          Text(
            'websachat',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: fontSize,
              height: 1,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
