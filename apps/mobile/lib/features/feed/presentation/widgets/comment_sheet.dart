import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/post.dart';
import '../feed_controller.dart';
import '../../../../core/widgets/profile_avatar.dart';

Future<void> showCommentSheet(BuildContext context, String postId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: false,
    builder: (_) => CommentSheet(postId: postId),
  );
}

class CommentSheet extends ConsumerWidget {
  const CommentSheet({required this.postId, super.key});

  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final feed = ref.watch(feedControllerProvider).value;
    Post? post;
    for (final item in feed?.posts ?? const <Post>[]) {
      if (item.id == postId) {
        post = item;
        break;
      }
    }

    if (post == null) {
      return const SizedBox.shrink();
    }

    final media = MediaQuery.of(context);
    final availableHeight =
        media.size.height - media.viewInsets.bottom - media.padding.top - 24;
    final sheetHeight = math.min(
      media.size.height * 0.74,
      math.max(320.0, availableHeight),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: sheetHeight,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.sm,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Yorumlar', style: context.text.titleLarge),
                        const SizedBox(height: 2),
                        Text(
                          '${post.commentCount} yorum',
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Kapat',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(LucideIcons.x),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Divider(color: colors.divider, height: 1),
            Expanded(
              child: post.comments.isEmpty
                  ? Center(
                      child: Text(
                        'İlk yorumu sen yaz.',
                        style: context.text.bodyMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.xl,
                      ),
                      itemCount: post.comments.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.lg),
                      itemBuilder: (context, index) {
                        return _CommentRow(comment: post!.comments[index]);
                      },
                    ),
            ),
            Divider(color: colors.divider, height: 1),
            _CommentComposer(
              onSend: (text) {
                ref
                    .read(feedControllerProvider.notifier)
                    .addComment(postId, text);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({required this.comment});

  final Comment comment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileAvatar(name: comment.authorName, size: 32),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      comment.authorName,
                      style: context.text.titleSmall,
                    ),
                  ),
                  Text(comment.timeLabel, style: context.text.bodySmall),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                comment.text,
                style: context.text.bodyMedium?.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CommentComposer extends StatefulWidget {
  const _CommentComposer({required this.onSend});

  final ValueChanged<String> onSend;

  @override
  State<_CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends State<_CommentComposer> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _canSend = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final canSend = _controller.text.trim().isNotEmpty;
    if (canSend != _canSend) {
      setState(() => _canSend = canSend);
    }
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      return;
    }
    widget.onSend(text);
    _controller.clear();
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                key: const Key('comment-field'),
                controller: _controller,
                focusNode: _focusNode,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                style: context.text.bodyMedium,
                decoration: InputDecoration(
                  hintText: 'Yorum yaz…',
                  hintStyle: context.text.bodyMedium?.copyWith(
                    color: colors.textDisabled,
                  ),
                  filled: true,
                  fillColor: colors.surfaceElevated,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 13,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    borderSide: BorderSide(color: colors.accent),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              key: const Key('send-comment'),
              tooltip: 'Gönder',
              onPressed: _canSend ? _send : null,
              style: IconButton.styleFrom(
                backgroundColor: _canSend ? colors.accent : colors.divider,
                foregroundColor: _canSend
                    ? (Theme.of(context).brightness == Brightness.light
                          ? const Color(0xFFFFFBF7)
                          : const Color(0xFF1D0C07))
                    : colors.textDisabled,
                minimumSize: const Size(48, 48),
              ),
              icon: const Icon(LucideIcons.arrowUp, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}
