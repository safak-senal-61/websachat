import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Sohbet balonu. Gönderilen mesajlar vurgu renginde, gelenler yüzey
/// renginde; kuyruk köşesi gönderen tarafa bakar.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    required this.child,
    required this.isMine,
    this.timeLabel,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    super.key,
  });

  final Widget child;
  final bool isMine;
  final String? timeLabel;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const big = Radius.circular(AppRadii.large - 4);
    const small = Radius.circular(AppRadii.chip - 4);
    final textColor = isMine ? colors.onAccent : colors.textPrimary;
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .78,
        ),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: isMine ? colors.accent : colors.surfaceElevated,
            borderRadius: BorderRadius.only(
              topLeft: big,
              topRight: big,
              bottomLeft: isMine ? big : small,
              bottomRight: isMine ? small : big,
            ),
          ),
          child: DefaultTextStyle.merge(
            style: context.text.bodyMedium?.copyWith(color: textColor),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                child,
                if (timeLabel != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    timeLabel!,
                    style: context.text.labelSmall?.copyWith(
                      color: textColor.withValues(alpha: .7),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
