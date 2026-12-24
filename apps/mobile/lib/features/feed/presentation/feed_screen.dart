import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/appearance_sheet.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/wordmark.dart';
import 'feed_controller.dart';
import '../../social/data/social_repository.dart';
import 'widgets/post_card.dart';

class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final feed = ref.watch(feedControllerProvider);
    final controller = ref.read(feedControllerProvider.notifier);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: colors.divider)),
              ),
              child: SizedBox(
                height: AppSizes.topBarHeight,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSizes.contentMaxWidth,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: Row(
                        children: [
                          const Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Wordmark(),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Görüşme',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: 36,
                              height: 40,
                            ),
                            onPressed: () => context.push('/calls'),
                            icon: const Icon(LucideIcons.video, size: 22),
                          ),
                          IconButton(
                            tooltip: 'Görünüm',
                            onPressed: () => showAppearanceSheet(context),
                            icon: const Icon(LucideIcons.contrast, size: 22),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSizes.contentMaxWidth,
                  ),
                  child: RefreshIndicator(
                    color: colors.accent,
                    backgroundColor: colors.surfaceElevated,
                    onRefresh: controller.refresh,
                    child: feed.when(
                      loading: () => const _FeedLoading(),
                      error: (_, _) => _FeedError(
                        onRetry: () => ref.invalidate(feedControllerProvider),
                      ),
                      data: (state) => _FeedList(state: state),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedList extends StatelessWidget {
  const _FeedList({required this.state});

  final FeedState state;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      key: const PageStorageKey('feed-list'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
      itemCount: state.posts.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return const _FeedHeader();
        }
        final post = state.posts[index - 1];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (index > 1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Divider(color: context.colors.divider, height: 1),
              ),
            PostCard(post: post),
          ],
        );
      },
    );
  }
}

class _FeedHeader extends ConsumerWidget {
  const _FeedHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xxl,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('Bugün', style: context.text.headlineLarge),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Divider(color: colors.divider, height: 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            ref.watch(socialBackendEnabledProvider)
                ? 'Topluluğundan yeni hikâyeler.'
                : 'Önizleme · Örnek içerikler ve yerel gönderilerin.',
            style: context.text.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _FeedLoading extends StatelessWidget {
  const _FeedLoading();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Container(width: 120, height: 30, color: colors.divider),
        const SizedBox(height: AppSpacing.xl),
        for (var index = 0; index < 2; index++) ...[
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.divider,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(width: 130, height: 12, color: colors.divider),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AspectRatio(
            aspectRatio: 0.82,
            child: ColoredBox(color: colors.divider),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ],
    );
  }
}

class _FeedError extends StatelessWidget {
  const _FeedError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        const SizedBox(height: AppSpacing.giant),
        Text('Akış yüklenemedi', style: context.text.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Bağlantını kontrol edip yeniden dene.',
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SecondaryButton(
          label: 'Yeniden dene',
          onPressed: onRetry,
          expand: false,
        ),
      ],
    );
  }
}
