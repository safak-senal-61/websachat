import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// A soft inline message used instead of bottom snackbars for failures.
class InlineNotice extends StatelessWidget {
  const InlineNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    const pink = Color(0xFFFF8DBA);
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: pink.withValues(alpha: .11),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pink.withValues(alpha: .32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(LucideIcons.circleAlert, size: 18, color: pink),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFFFFD9E7),
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w500,
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
