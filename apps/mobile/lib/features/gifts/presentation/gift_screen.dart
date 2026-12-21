import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import 'gift_picker.dart';

class GiftScreen extends StatelessWidget {
  const GiftScreen({
    super.key,
    required this.toUserId,
    required this.toName,
    this.roomId,
    this.conversationId,
    this.giftContext = 'profile',
  });

  final String toUserId;
  final String toName;
  final String? roomId;
  final String? conversationId;
  final String giftContext;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        title: Text(
          toName.trim().isEmpty ? 'Hediye Gönder' : '$toName için hediye',
        ),
        backgroundColor: context.colors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: GiftPicker(
        toUserId: toUserId,
        toName: toName,
        roomId: roomId,
        conversationId: conversationId,
        giftContext: giftContext,
        showTitle: false,
      ),
    );
  }
}
