import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_api.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/gift.dart';

class GiftHubScreen extends ConsumerWidget {
  const GiftHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final query = AppQuery('gift_hub');
    final async = ref.watch(appQueryProvider(query));
    final data = _map(async.value);
    final season = _map(data['season']);
    final leaderboard = _map(data['leaderboard']);
    final goals = _maps(data['goals']);
    final wishlist = _maps(data['wishlist']);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Hediye merkezi'),
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(appQueryProvider(query)),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            if (async.isLoading && data.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 64),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (async.hasError && data.isEmpty)
              _InfoCard(
                icon: Icons.cloud_off_rounded,
                title: 'Hediye merkezi yüklenemedi',
                body: appErrorText(async.error!),
              )
            else ...[
              if (season.isEmpty)
                const _InfoCard(
                  icon: Icons.ac_unit_rounded,
                  title: 'Yeni sezon hazırlanıyor',
                  body: 'Sezonluk koleksiyon başladığında hediyeler ve hedefler burada görünecek.',
                )
              else
                _SeasonCard(season: season),
              const SizedBox(height: 16),
              _sectionTitle(context, 'Koleksiyon hedefleri'),
              const SizedBox(height: 8),
              if (goals.isEmpty)
                const _InfoCard(
                  icon: Icons.flag_outlined,
                  title: 'Henüz hedef yok',
                  body: 'Yeni koleksiyon hedefleri eklendiğinde burada takip edebilirsin.',
                )
              else
                for (final goal in goals) ...[
                  _GoalCard(
                    goal: goal,
                    onClaim: () => _claimGoal(context, ref, goal),
                  ),
                  const SizedBox(height: 9),
                ],
              const SizedBox(height: 7),
              _sectionTitle(context, 'Hediye liderlik tablosu'),
              const SizedBox(height: 8),
              _LeaderboardCard(
                title: 'En çok gönderenler',
                icon: Icons.send_rounded,
                items: _maps(leaderboard['senders']),
              ),
              const SizedBox(height: 9),
              _LeaderboardCard(
                title: 'En çok alanlar',
                icon: Icons.card_giftcard_rounded,
                items: _maps(leaderboard['receivers']),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _sectionTitle(context, 'İstek listem')),
                  TextButton.icon(
                    onPressed: () => _addWishlist(context, ref, data, wishlist),
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const Text('Hediye ekle'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (wishlist.isEmpty)
                const _InfoCard(
                  icon: Icons.favorite_border_rounded,
                  title: 'İstek listen boş',
                  body: 'Beğendiğin hediyeleri ekleyerek arkadaşlarının ne gönderebileceğini gösterebilirsin.',
                )
              else
                for (final item in wishlist) ...[
                  _WishlistTile(
                    item: item,
                    onRemove: () => _toggleWishlist(
                      context,
                      ref,
                      item['gift_id']?.toString() ?? '',
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _claimGoal(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> goal,
  ) async {
    final id = goal['id']?.toString() ?? '';
    if (id.isEmpty) return;
    try {
      final result = await ref.read(appApiProvider).call('gift_goal_claim', {
        'goal_id': id,
      });
      ref.invalidate(appQueryProvider(AppQuery('gift_hub')));
      ref.invalidate(appQueryProvider(AppQuery('wallet')));
      ref.invalidate(appQueryProvider(AppQuery('me')));
      if (!context.mounted) return;
      final root = _map(result);
      final reward = (root['reward_coins'] as num?)?.toInt() ?? 0;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            reward > 0
                ? '$reward jeton koleksiyon ödülü olarak hesabına eklendi.'
                : 'Koleksiyon hedefi tamamlandı.',
          ),
        ),
      );
    } on Object catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(appErrorText(error))));
    }
  }

  Future<void> _addWishlist(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> data,
    List<Map<String, dynamic>> wishlist,
  ) async {
    final existing = {
      for (final item in wishlist) item['gift_id']?.toString() ?? '',
    };
    final gifts = [
      for (final item in _maps(data['catalog']))
        if (!existing.contains(item['id']?.toString() ?? ''))
          Gift.fromMap(item),
    ];
    if (gifts.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Katalogdaki tüm hediyeler istek listende.')),
      );
      return;
    }
    final selected = await showModalBottomSheet<Gift>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .78,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'İstek listesine hediye ekle',
                      style: sheetContext.text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Kapat',
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
                itemCount: gifts.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, index) {
                  final gift = gifts[index];
                  return ListTile(
                    leading: SizedBox(
                      width: 42,
                      height: 42,
                      child: Image.asset(
                        gift.asset,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.card_giftcard_rounded,
                          color: sheetContext.colors.textSecondary,
                        ),
                      ),
                    ),
                    title: Text(gift.name),
                    subtitle: Text('${gift.cost} jeton · ${gift.category}'),
                    onTap: () => Navigator.pop(sheetContext, gift),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (selected == null || !context.mounted) return;
    await _toggleWishlist(context, ref, selected.id);
  }

  Future<void> _toggleWishlist(
    BuildContext context,
    WidgetRef ref,
    String giftId,
  ) async {
    if (giftId.isEmpty) return;
    try {
      final result = await ref.read(appApiProvider).call(
        'gift_wishlist_toggle',
        {'gift_id': giftId},
      );
      ref.invalidate(appQueryProvider(AppQuery('gift_hub')));
      if (!context.mounted) return;
      final added = _map(result)['wishlist'] == true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            added ? 'Hediye istek listene eklendi.' : 'Hediye istek listenden çıkarıldı.',
          ),
        ),
      );
    } on Object catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(appErrorText(error))));
    }
  }

  static Map<String, dynamic> _map(Object? value) => value is Map
      ? Map<String, dynamic>.from(value)
      : const <String, dynamic>{};

  static List<Map<String, dynamic>> _maps(Object? value) => [
    for (final item in (value as List? ?? const []))
      if (item is Map) Map<String, dynamic>.from(item),
  ];

  static String _text(Object? value, String fallback) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  static int _int(Object? value) => (value as num?)?.toInt() ?? 0;
}

class _SeasonCard extends StatelessWidget {
  const _SeasonCard({required this.season});

  final Map<String, dynamic> season;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final progress = GiftHubScreen._map(season['progress']);
    final items = GiftHubScreen._maps(season['items']);
    final target = GiftHubScreen._int(season['target']);
    final count = GiftHubScreen._int(progress['count']);
    final ratio = target <= 0 ? 0.0 : (count / target).clamp(0.0, 1.0).toDouble();
    final reward = GiftHubScreen._map(season['reward']);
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: .16),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.ac_unit_rounded, color: colors.accent),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      GiftHubScreen._text(season['title'], 'Sezonluk koleksiyon'),
                      style: context.text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      GiftHubScreen._text(season['subtitle'], 'Sezon hediyelerini topla.'),
                      style: context.text.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                '$count / $target hediye',
                style: context.text.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '%${(ratio * 100).round()}',
                style: context.text.labelMedium?.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: colors.border,
              color: colors.accent,
            ),
          ),
          if (reward.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.workspace_premium_outlined, color: colors.warning, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Sezon ödülü: ${GiftHubScreen._text(reward['name'], 'Sürpriz hediye')}',
                    style: context.text.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (items.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final item = items[index];
                  final gift = Gift.fromMap({
                    ...item,
                    'id': item['gift_id'] ?? item['id'] ?? '',
                  });
                  final collected = {
                    for (final value in (progress['collected'] as List? ?? const []))
                      value.toString(),
                  };
                  final has = collected.contains(gift.id);
                  return Container(
                    width: 76,
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: colors.surface.withValues(alpha: .72),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: has
                            ? colors.success.withValues(alpha: .55)
                            : colors.border,
                      ),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: Image.asset(
                            gift.asset,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.card_giftcard_rounded,
                              color: colors.textSecondary,
                              size: 26,
                            ),
                          ),
                        ),
                        Text(
                          gift.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.labelSmall,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal, required this.onClaim});

  final Map<String, dynamic> goal;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final target = GiftHubScreen._int(goal['target']);
    final progress = GiftHubScreen._int(goal['progress']);
    final claimed = goal['claimed'] == true;
    final ready = progress >= target;
    final ratio = target <= 0 ? 0.0 : (progress / target).clamp(0.0, 1.0).toDouble();
    final reward = GiftHubScreen._int(goal['reward_coins']);
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ready && !claimed ? colors.success : colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  GiftHubScreen._text(goal['title'], 'Koleksiyon hedefi'),
                  style: context.text.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (claimed)
                Icon(Icons.verified_rounded, color: colors.success, size: 20)
              else if (reward > 0)
                Text(
                  '+$reward jeton',
                  style: context.text.labelSmall?.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          if (GiftHubScreen._text(goal['description'], '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              GiftHubScreen._text(goal['description'], ''),
              style: context.text.bodySmall?.copyWith(
                color: colors.textSecondary,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 6,
                    backgroundColor: colors.border,
                    color: claimed || ready ? colors.success : colors.accent,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Text(
                '$progress / $target',
                style: context.text.labelSmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          if (!claimed && ready) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: onClaim,
                icon: const Icon(Icons.redeem_rounded, size: 17),
                label: const Text('Ödülü al'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LeaderboardCard extends StatelessWidget {
  const _LeaderboardCard({
    required this.title,
    required this.icon,
    required this.items,
  });

  final String title;
  final IconData icon;
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: colors.accent, size: 18),
              const SizedBox(width: 7),
              Text(
                title,
                style: context.text.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Text(
              'Bu sezon için henüz veri yok.',
              style: context.text.bodySmall?.copyWith(
                color: colors.textSecondary,
              ),
            )
          else
            for (var index = 0; index < items.length && index < 5; index++) ...[
              if (index > 0) const Divider(height: 12),
              _LeaderboardRow(
                rank: index + 1,
                item: items[index],
              ),
            ],
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({required this.rank, required this.item});

  final int rank;
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final user = GiftHubScreen._map(item['user']);
    final name = GiftHubScreen._text(user['name'], 'Kullanıcı');
    final handle = GiftHubScreen._text(user['handle'], '');
    final score = GiftHubScreen._int(item['score']);
    final count = GiftHubScreen._int(item['count']);
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: rank <= 3 ? colors.accentSoft : colors.background,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$rank',
            style: context.text.labelSmall?.copyWith(
              color: rank <= 3 ? colors.accent : colors.textSecondary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (handle.isNotEmpty)
                Text(
                  '@$handle',
                  style: context.text.labelSmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$score jeton',
              style: context.text.labelSmall?.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '$count hediye',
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

class _WishlistTile extends StatelessWidget {
  const _WishlistTile({required this.item, required this.onRemove});

  final Map<String, dynamic> item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final gift = Gift.fromMap({
      ...item,
      'id': item['gift_id'] ?? item['id'] ?? '',
    });
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: colors.border),
      ),
      child: ListTile(
        leading: SizedBox(
          width: 42,
          height: 42,
          child: Image.asset(
            gift.asset,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Icon(
              Icons.card_giftcard_rounded,
              color: colors.textSecondary,
            ),
          ),
        ),
        title: Text(gift.name),
        subtitle: Text('${gift.cost} jeton · ${gift.category}'),
        trailing: IconButton(
          tooltip: 'İstek listesinden çıkar',
          onPressed: onRemove,
          icon: Icon(Icons.close_rounded, color: colors.textSecondary),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.textSecondary, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.text.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: context.text.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _sectionTitle(BuildContext context, String title) => Text(
  title,
  style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
);
