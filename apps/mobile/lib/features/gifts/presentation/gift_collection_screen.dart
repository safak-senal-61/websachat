import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_api.dart';
import '../../../core/motion/motion_system.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/custom_app_bar.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../gifts/domain/gift.dart';

/// Alınan hediyelerin sergilendiği koleksiyon ekranı.
class GiftCollectionScreen extends ConsumerWidget {
  const GiftCollectionScreen({
    super.key,
    required this.userId,
    required this.name,
  });

  final String userId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final query = AppQuery('gift_collection', {
      if (userId.isNotEmpty) 'user_id': userId,
    });
    final async = ref.watch(appQueryProvider(query));
    final data = async.value is Map
        ? Map<String, dynamic>.from(async.value as Map)
        : const <String, dynamic>{};
    final gifts = [
      for (final item in (data['items'] as List? ?? const []))
        if (item is Map)
          Gift.fromMap({
            ...Map<String, dynamic>.from(item),
            'id': item['gift_id'] ?? item['id'] ?? '',
          }),
    ];
    final counts = <String, int>{
      for (final item in (data['items'] as List? ?? const []))
        if (item is Map)
          item['gift_id']?.toString() ?? '':
              (item['count'] as num?)?.toInt() ?? 0,
    };
    final unique = (data['total_unique'] as num?)?.toInt() ?? gifts.length;
    final total = (data['total_received'] as num?)?.toInt() ?? 0;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: CustomAppBar(
        title: name.trim().isEmpty
            ? 'Hediye koleksiyonu'
            : '$name · hediyeler',
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(appQueryProvider(query)),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 600 ? 3 : 2;
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    context.pageGutter,
                    AppSpacing.sm,
                    context.pageGutter,
                    AppSpacing.xxl,
                  ),
                  children: [
                    if (async.isLoading && gifts.isEmpty)
                      const SizedBox(
                        height: 360,
                        child: SkeletonShimmer(
                          child: Column(
                            children: [
                              SkeletonBox(
                                height: 72,
                                radius: AppRadii.media,
                              ),
                              SizedBox(height: AppSpacing.md),
                              Expanded(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: SkeletonBox(
                                        radius: AppRadii.media,
                                      ),
                                    ),
                                    SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: SkeletonBox(
                                        radius: AppRadii.media,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (async.hasError && gifts.isEmpty)
                      ErrorState(
                        title: 'Hediye koleksiyonu yüklenemedi',
                        message: appErrorText(async.error!),
                        onRetry: () => ref.invalidate(appQueryProvider(query)),
                      )
                    else if (gifts.isEmpty)
                      const EmptyState(
                        icon: LucideIcons.gift,
                        title: 'Henüz hediye yok',
                        message:
                            'İlk hediye geldiğinde burada sergilenir. Koleksiyonun nadirlik seviyeleriyle birlikte görünür.',
                      )
                    else ...[
                      RevealOnMount(child: _summary(context, unique, total)),
                      const SizedBox(height: AppSpacing.md),
                      for (var row = 0; row * columns < gifts.length; row++)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.sm,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var col = 0; col < columns; col++) ...[
                                if (col > 0)
                                  const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: row * columns + col < gifts.length
                                      ? StaggeredReveal(
                                          index: row * columns + col,
                                          child: _GiftCard(
                                            gift:
                                                gifts[row * columns + col],
                                            count:
                                                counts[gifts[row * columns + col]
                                                        .id] ??
                                                    1,
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Sade özet şeridi: sayılar ve etiket, kart yığını değil.
  Widget _summary(BuildContext context, int unique, int total) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.media),
        border: Border.all(color: colors.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryValue(
              icon: LucideIcons.gem,
              value: '$unique',
              label: 'farklı hediye',
            ),
          ),
          Container(width: 1, height: 34, color: colors.divider),
          Expanded(
            child: _SummaryValue(
              icon: LucideIcons.packageOpen,
              value: '$total',
              label: 'toplam hediye',
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: AppSizes.iconMedium, color: colors.accent),
        const SizedBox(width: AppSpacing.xs),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: context.text.titleLarge),
            Text(
              label,
              style: context.text.labelSmall?.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _GiftCard extends StatelessWidget {
  const _GiftCard({required this.gift, required this.count});

  final Gift gift;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final rarity = _rarity(gift, colors);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.media),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  gift.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall,
                ),
              ),
              const SizedBox(width: AppSpacing.xxs),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: rarity.color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Text(
                  rarity.label,
                  style: context.text.labelSmall?.copyWith(
                    color: rarity.color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          AspectRatio(
            aspectRatio: 1.2,
            child: Image.asset(
              gift.asset,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Icon(
                LucideIcons.gift,
                color: colors.textDisabled,
                size: 38,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Icon(LucideIcons.coins, size: 13, color: colors.accent),
              const SizedBox(width: 3),
              Text(
                '${gift.cost}',
                style: context.text.labelMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: Border.all(color: colors.divider),
                ),
                child: Text(
                  '×$count',
                  style: context.text.labelSmall?.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  _Rarity _rarity(Gift gift, WebsachatColors colors) {
    final cost = gift.cost;
    if (gift.category == 'Efsane' || cost >= 4000) {
      return _Rarity('Efsanevi', colors.vip);
    }
    if (cost >= 1000) return _Rarity('Epik', colors.info);
    if (cost >= 300) return _Rarity('Nadir', colors.accent);
    if (cost >= 100) return _Rarity('Özel', colors.warning);
    return _Rarity('Yaygın', colors.textSecondary);
  }
}

class _Rarity {
  const _Rarity(this.label, this.color);
  final String label;
  final Color color;
}
