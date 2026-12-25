import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/app/app_api.dart';
import '../../../core/theme/app_theme.dart';
import '../../gifts/domain/gift.dart';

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

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(name.trim().isEmpty ? 'Hediye koleksiyonu' : '$name · hediyeler'),
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(appQueryProvider(query)),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            _summary(
              context,
              unique: (data['total_unique'] as num?)?.toInt() ?? gifts.length,
              total: (data['total_received'] as num?)?.toInt() ?? 0,
            ),
            const SizedBox(height: 16),
            if (async.isLoading && gifts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 64),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (async.hasError && gifts.isEmpty)
              _empty(context, appErrorText(async.error!))
            else if (gifts.isEmpty)
              _empty(context, 'Henüz hediye alınmadı. İlk hediye geldiğinde burada sergilenir.')
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: gifts.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: .86,
                ),
                itemBuilder: (context, index) {
                  final gift = gifts[index];
                  return _GiftCard(
                    gift: gift,
                    count: counts[gift.id] ?? 1,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _summary(BuildContext context, {required int unique, required int total}) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.accentSoft, colors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: .16),
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.gift, color: colors.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$unique farklı hediye',
                  style: context.text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Toplam $total hediye alındı',
                  style: context.text.bodySmall?.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _empty(BuildContext context, String message) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 34),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: context.colors.border),
    ),
    child: Column(
      children: [
        Icon(LucideIcons.gift, color: context.colors.textSecondary, size: 32),
        const SizedBox(height: 10),
        Text(
          message,
          textAlign: TextAlign.center,
          style: context.text.bodySmall?.copyWith(color: context.colors.textSecondary),
        ),
      ],
    ),
  );
}

class _GiftCard extends StatelessWidget {
  const _GiftCard({required this.gift, required this.count});

  final Gift gift;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final rarity = _rarity(gift);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: rarity.color.withValues(alpha: .28)),
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.topRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: rarity.color.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                rarity.label,
                style: context.text.labelSmall?.copyWith(
                  color: rarity.color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Image.asset(
                gift.asset,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  LucideIcons.gift,
                  color: colors.textSecondary,
                  size: 38,
                ),
              ),
            ),
          ),
          Text(
            gift.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 3),
          Text(
            '$count adet · ${gift.cost} jeton',
            style: context.text.labelSmall?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }

  _Rarity _rarity(Gift gift) {
    final cost = gift.cost;
    if (gift.category == 'Efsane' || cost >= 4000) {
      return const _Rarity('Efsanevi', Color(0xFFFF8DBA));
    }
    if (cost >= 1000) return const _Rarity('Epik', Color(0xFFC4A6FF));
    if (cost >= 300) return const _Rarity('Nadir', Color(0xFF75D7FF));
    if (cost >= 100) return const _Rarity('Özel', Color(0xFFD8FF76));
    return const _Rarity('Yaygın', Color(0xFFB8C1D1));
  }
}

class _Rarity {
  const _Rarity(this.label, this.color);
  final String label;
  final Color color;
}
