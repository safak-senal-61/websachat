import 'package:websachat/core/widgets/social_scaffold.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import 'gift_picker.dart';
import '../../../core/widgets/custom_app_bar.dart';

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
    return SocialScaffold(
      backgroundColor: context.colors.background,
      appBar: CustomAppBar(
        title: toName.trim().isEmpty ? 'Hediye Gönder' : '$toName için hediye',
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
