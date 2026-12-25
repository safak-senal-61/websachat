import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/post.dart';
import '../feed_controller.dart';
import 'comment_sheet.dart';
import '../../../../core/widgets/animated_icon_button.dart';
import '../../../../core/widgets/profile_avatar.dart';

class PostCard extends ConsumerWidget {
  const PostCard({required this.post, super.key});

  final Post post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final controller = ref.read(feedControllerProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              ProfileAvatar(name: post.author.displayName, size: 34),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.author.displayName,
                      style: context.text.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${post.author.handle} · ${post.timeLabel}',
                      style: context.text.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (post.mediaAsset.isNotEmpty)
          AspectRatio(
            aspectRatio: post.mediaAspectRatio,
            child: Image.asset(
              post.mediaAsset,
              fit: BoxFit.cover,
              semanticLabel: post.mediaAlt,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.xs,
            0,
          ),
          child: Row(
            children: [
              _LikeButton(
                key: Key('like-${post.id}'),
                liked: post.isLiked,
                onPressed: () => controller.toggleLike(post.id),
              ),
              AnimatedIconButton(
                key: Key('comments-${post.id}'),
                semanticLabel: 'Yorumlar',
                onPressed: () => showCommentSheet(context, post.id),
                icon: LucideIcons.messageCircle,
              ),
              const Spacer(),
              AnimatedIconButton(
                key: Key('save-${post.id}'),
                semanticLabel: post.isSaved ? 'Kaydetmeyi kaldır' : 'Kaydet',
                onPressed: () => controller.toggleSaved(post.id),
                icon: LucideIcons.bookmark,
                activeIcon: Icons.bookmark,
                active: post.isSaved,
                activeColor: colors.textPrimary,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text(
            '${_formatCount(post.likeCount)} beğeni',
            style: context.text.labelLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${post.author.displayName} ',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: post.caption),
              ],
            ),
            style: context.text.bodyMedium,
          ),
        ),
        if (post.commentCount > 0)
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.sm),
            child: TextButton(
              onPressed: () => showCommentSheet(context, post.id),
              style: TextButton.styleFrom(
                foregroundColor: colors.textSecondary,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                minimumSize: const Size(0, AppSizes.minTapTarget),
                tapTargetSize: MaterialTapTargetSize.padded,
                textStyle: context.text.labelLarge,
                alignment: Alignment.centerLeft,
              ),
              child: Text('${post.commentCount} yorumun tümünü gör'),
            ),
          )
        else
          const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  String _formatCount(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      final remaining = digits.length - index;
      buffer.write(digits[index]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }
}

class _LikeButton extends StatefulWidget {
  const _LikeButton({required this.liked, required this.onPressed, super.key});

  final bool liked;
  final VoidCallback onPressed;

  @override
  State<_LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends State<_LikeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.standard,
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 1.18,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.18,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 60,
      ),
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!MediaQuery.of(context).disableAnimations) {
      _controller.forward(from: 0);
    }
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ScaleTransition(
      scale: _scale,
      child: IconButton(
        tooltip: widget.liked ? 'Beğeniyi geri al' : 'Beğen',
        onPressed: _handleTap,
        icon: Icon(
          widget.liked ? Icons.favorite : LucideIcons.heart,
          size: 24,
          color: widget.liked ? colors.accent : colors.textPrimary,
        ),
      ),
    );
  }
}
