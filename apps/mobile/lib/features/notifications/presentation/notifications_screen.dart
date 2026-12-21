import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';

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

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        titleSpacing: 4,
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            Text(
              'Bildirimler',
              style: context.text.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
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
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.giant),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (async.hasError && items.isEmpty)
              _placeholder(
                icon: Icons.wifi_off_rounded,
                title: 'Bildirimler yüklenemedi',
                body: appErrorText(async.error!),
                action: TextButton(
                  onPressed: () => ref.invalidate(appQueryProvider(_query)),
                  child: const Text('Yeniden dene'),
                ),
              )
            else if (visible.isEmpty)
              _placeholder(
                icon: Icons.notifications_none_rounded,
                title: switch (_filter) {
                  _Filter.unread => 'Okunmamış bildirim kalmadı',
                  _Filter.social => 'Henüz etkileşim yok',
                  _Filter.gifts => 'Henüz hediye yok',
                  _Filter.all => 'Henüz bildirimin yok',
                },
                body: switch (_filter) {
                  _Filter.unread => 'Yeni bir beğeni, yorum ya da takip geldiğinde burada görünür.',
                  _Filter.social => 'Biri gönderini beğendiğinde, yorum yaptığında ya da seni takip ettiğinde burada görünür.',
                  _Filter.gifts => 'Sana hediye gönderildiğinde burada görünür.',
                  _Filter.all => 'Sosyal etkileşimler ve hediyeler burada toplanır.',
                },
              )
            else
              for (final item in visible) ...[
                _NotificationTile(item: item, onTap: () => _open(item)),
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
              onTap: () => setState(() => _filter = filter),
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
      ref.invalidate(appQueryProvider(_query));
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(appErrorText(error))),
        );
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
      'follow' || 'friend' || 'friend_request' =>
        ref0.isEmpty ? null : '/profile?u=$ref0',
      'gift' => ref0.isEmpty ? '/gifts' : '/profile?u=$ref0',
      _ => null,
    };
    if (target != null) context.push(target);
  }

  String _text(Object? value) => value?.toString().trim() ?? '';

  Widget _placeholder({
    required IconData icon,
    required String title,
    required String body,
    Widget? action,
  }) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.huge,
      ),
      child: Column(
        children: [
          Container(
            height: 64,
            width: 64,
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: colors.textSecondary, size: 30),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: context.text.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            body,
            textAlign: TextAlign.center,
            style: context.text.bodySmall?.copyWith(
              color: colors.textSecondary,
              height: 1.45,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.xs),
            action,
          ],
        ],
      ),
    );
  }
}

class _UnreadPill extends StatelessWidget {
  const _UnreadPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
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
    final colors = context.colors;
    final kind = item['kind']?.toString() ?? '';
    final read = item['read'] == true;
    final body = item['body']?.toString() ?? '';
    final icon = _iconFor(kind);
    final tint = _tintFor(kind, colors);

    return Material(
      color: read ? colors.surface : colors.surfaceElevated,
      borderRadius: BorderRadius.circular(AppRadii.media),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.media),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: .14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: tint),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _labelFor(kind),
                      style: context.text.labelSmall?.copyWith(
                        color: read ? colors.textSecondary : tint,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      body.isEmpty ? 'Yeni bir bildirim var.' : body,
                      style: context.text.bodyMedium?.copyWith(
                        color: read ? colors.textSecondary : colors.textPrimary,
                        fontWeight: read ? FontWeight.w400 : FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      _ago(item['created_at']),
                      style: context.text.labelSmall?.copyWith(
                        color: colors.textDisabled,
                      ),
                    ),
                  ],
                ),
              ),
              if (!read)
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.xs, top: 6),
                  child: Container(
                    height: 8,
                    width: 8,
                    decoration: BoxDecoration(
                      color: tint,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _iconFor(String kind) => switch (kind) {
    'like' => Icons.favorite_rounded,
    'comment' => Icons.mode_comment_rounded,
    'follow' => Icons.person_add_alt_1_rounded,
    'friend' || 'friend_request' => Icons.people_alt_rounded,
    'gift' => Icons.card_giftcard_rounded,
    _ => Icons.notifications_rounded,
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
