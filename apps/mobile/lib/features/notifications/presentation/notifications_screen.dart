import 'package:websachat/core/widgets/social_decoration.dart';
import 'package:websachat/core/widgets/social_scaffold.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/app/app_api.dart';
import '../../../core/motion/motion_system.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/notification_item.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/shimmer_skeleton.dart';

/// Bildirim merkezi: sosyal etkileşimler tek listede, okunmamışlar öne çıkar.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

enum _Filter {
  all('Tümü'),
  unread('Okunmamış'),
  social('Etkileşimler'),
  gifts('Hediyeler');

  const _Filter(this.label);
  final String label;
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  static final _query = AppQuery('notifications');

  _Filter _filter = _Filter.all;
  bool _marking = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final async = ref.watch(appQueryProvider(_query));
    final data = async.value is Map
        ? Map<String, dynamic>.from(async.value as Map)
        : const <String, dynamic>{};
    final unread = (data['unread'] as num?)?.toInt() ?? 0;
    final items = [
      for (final item in (data['items'] as List? ?? const []))
        if (item is Map) Map<String, dynamic>.from(item),
    ];
    final visible = items.where(_matches).toList(growable: false);

    return SocialScaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        titleSpacing: 4,
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            Flexible(
              child: Text(
                'Bildirimler',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (unread > 0) ...[
              const SizedBox(width: AppSpacing.xs),
              _UnreadPill(count: unread),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _marking || unread == 0 ? null : _markAllRead,
            child: Text(_marking ? 'İşleniyor…' : 'Tümünü okundu'),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(appQueryProvider(_query)),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xxl,
          ),
          children: [
            _filters(unread),
            const SizedBox(height: AppSpacing.sm),
            if (async.isLoading && items.isEmpty)
              const SizedBox(height: 420, child: ShimmerSkeleton(rows: 6))
            else if (async.hasError && items.isEmpty)
              ErrorState(
                title: 'Bildirimler yüklenemedi',
                message: appErrorText(async.error!),
                onRetry: () => ref.invalidate(appQueryProvider(_query)),
              )
            else if (visible.isEmpty)
              EmptyState(
                icon: LucideIcons.bell,
                title: switch (_filter) {
                  _Filter.unread => 'Okunmamış bildirim kalmadı',
                  _Filter.social => 'Henüz etkileşim yok',
                  _Filter.gifts => 'Henüz hediye yok',
                  _Filter.all => 'Henüz bildirimin yok',
                },
                message: switch (_filter) {
                  _Filter.unread => 'Yeni bir beğeni, yorum ya da takip geldiğinde burada görünür.',
                  _Filter.social => 'Biri gönderini beğendiğinde, yorum yaptığında ya da seni takip ettiğinde burada görünür.',
                  _Filter.gifts =>
                    'Sana hediye gönderildiğinde burada görünür.',
                  _Filter.all =>
                    'Sosyal etkileşimler ve hediyeler burada toplanır.',
                },
              )
            else
              for (var i = 0; i < visible.length; i++) ...[
                StaggeredReveal(
                  index: i,
                  child: _NotificationTile(
                    item: visible[i],
                    onTap: () => _open(visible[i]),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
          ],
        ),
      ),
    );
  }

  bool _matches(Map<String, dynamic> item) {
    final kind = _text(item['kind']);
    final read = item['read'] == true;
    return switch (_filter) {
      _Filter.all => true,
      _Filter.unread => !read,
      _Filter.social => kind != 'gift',
      _Filter.gifts => kind == 'gift',
    };
  }

  Widget _filters(int unread) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final filter in _Filter.values) ...[
            _FilterChip(
              label: filter == _Filter.unread && unread > 0
                  ? '${filter.label} ($unread)'
                  : filter.label,
              selected: _filter == filter,
              onTap: () {
                MotionFeedback.select();
                setState(() => _filter = filter);
              },
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ],
      ),
    );
  }

  Future<void> _markAllRead() async {
    setState(() => _marking = true);
    try {
      await ref.read(appApiProvider).call('notifications_read');
      MotionFeedback.success();
      ref.invalidate(appQueryProvider(_query));
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(appErrorText(error))));
      }
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  void _open(Map<String, dynamic> item) {
    final kind = _text(item['kind']);
    final ref0 = _text(item['ref']);
    final target = switch (kind) {
      'like' || 'comment' => ref0.isEmpty ? null : '/post?id=$ref0',
      'follow' ||
      'friend' ||
      'friend_request' => ref0.isEmpty ? null : '/profile?u=$ref0',
      'gift' => ref0.isEmpty ? '/gifts' : '/profile?u=$ref0',
      _ => null,
    };
    if (target != null) context.push(target);
  }

  String _text(Object? value) => value?.toString().trim() ?? '';
}

class _UnreadPill extends StatelessWidget {
  const _UnreadPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: SocialDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: context.text.labelSmall?.copyWith(
          color: colors.accent,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: selected ? colors.strong : colors.surfaceElevated,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: context.text.labelMedium?.copyWith(
              color: selected ? colors.onStrong : colors.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final kind = item['kind']?.toString() ?? '';
    final body = item['body']?.toString() ?? '';
    return NotificationItem(
      icon: _iconFor(kind),
      tint: _tintFor(kind, context.colors),
      label: _labelFor(kind),
      body: body.isEmpty ? 'Yeni bir bildirim var.' : body,
      timeLabel: _ago(item['created_at']),
      read: item['read'] == true,
      onTap: onTap,
    );
  }

  static IconData _iconFor(String kind) => switch (kind) {
    'like' => Icons.favorite_rounded,
    'comment' => LucideIcons.messageSquare,
    'follow' => LucideIcons.userPlus,
    'friend' || 'friend_request' => LucideIcons.users,
    'gift' => LucideIcons.gift,
    _ => LucideIcons.bell,
  };

  static String _labelFor(String kind) => switch (kind) {
    'like' => 'BEĞENİ',
    'comment' => 'YORUM',
    'follow' => 'TAKİP',
    'friend' => 'ARKADAŞLIK',
    'friend_request' => 'ARKADAŞLIK İSTEĞİ',
    'gift' => 'HEDİYE',
    _ => 'BİLDİRİM',
  };

  static Color _tintFor(String kind, WebsachatColors colors) => switch (kind) {
    'like' => colors.error,
    'comment' => colors.info,
    'follow' || 'friend' || 'friend_request' => colors.accent,
    'gift' => colors.warning,
    _ => colors.textSecondary,
  };

  static String _ago(Object? iso) {
    final at = DateTime.tryParse(iso?.toString() ?? '')?.toLocal();
    if (at == null) return '';
    final diff = DateTime.now().difference(at);
    if (diff.inMinutes < 1) return 'şimdi';
    if (diff.inMinutes < 60) return '${diff.inMinutes} dk önce';
    if (diff.inHours < 24) return '${diff.inHours} sa önce';
    if (diff.inHours < 48) return 'Dün';
    if (diff.inDays < 7) return '${diff.inDays} gün önce';
    return '${at.day}.${at.month.toString().padLeft(2, '0')}.${at.year}';
  }
}
