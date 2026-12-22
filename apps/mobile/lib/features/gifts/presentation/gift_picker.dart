import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_api.dart';
import '../../../core/theme/app_theme.dart';
import '../../realtime/realtime_client.dart';
import '../../settings/data/app_settings.dart';
import '../domain/gift.dart';
import 'gift_celebration.dart';
import '../../../core/widgets/shimmer_skeleton.dart';

Future<bool?> showGiftPicker(
  BuildContext context, {
  required String toUserId,
  required String toName,
  String? roomId,
  String? conversationId,
  String giftContext = 'profile',
  VoidCallback? onSent,
}) {
  final colors = context.colors;
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    backgroundColor: colors.surface,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.92,
      child: GiftPicker(
        toUserId: toUserId,
        toName: toName,
        roomId: roomId,
        conversationId: conversationId,
        giftContext: giftContext,
        onSent: onSent,
      ),
    ),
  );
}

class GiftPicker extends ConsumerStatefulWidget {
  const GiftPicker({
    super.key,
    required this.toUserId,
    required this.toName,
    this.roomId,
    this.conversationId,
    this.giftContext = 'profile',
    this.onSent,
    this.closeOnSend = true,
    this.showTitle = true,
  });

  final String toUserId;
  final String toName;
  final String? roomId;
  final String? conversationId;
  final String giftContext;
  final VoidCallback? onSent;
  final bool closeOnSend;
  final bool showTitle;

  @override
  ConsumerState<GiftPicker> createState() => _GiftPickerState();
}

class _GiftPickerState extends ConsumerState<GiftPicker> {
  static const _baseCategories = [
    'Popüler',
    'Tümü',
    'Romantik',
    'Parti',
    'Lüks',
    'Sembol',
    'Macera',
    'Efsane',
  ];

  List<Gift> _gifts = const [];
  Gift? _selected;
  String _category = 'Popüler';
  int _coins = 0;
  int _qty = 1;
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(appApiProvider).call('gift_catalog');
      if (!mounted) return;
      final map = res is Map
          ? Map<String, dynamic>.from(res)
          : const <String, dynamic>{};
      final raw = map['gifts'];
      final gifts = raw is List
          ? raw
                .whereType<Map>()
                .map((item) => Gift.fromMap(Map<String, dynamic>.from(item)))
                .where((gift) => gift.id.isNotEmpty)
                .toList()
          : <Gift>[];
      final popular = gifts.where((gift) => gift.popular).toList();
      setState(() {
        _gifts = gifts;
        _coins = (map['coins'] as num?)?.toInt() ?? 0;
        _selected = popular.isNotEmpty
            ? popular.first
            : (gifts.isNotEmpty ? gifts.first : null);
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = appErrorText(error);
      });
    }
  }

  List<String> get _categories {
    final categories = <String>[..._baseCategories];
    for (final gift in _gifts) {
      if (!categories.contains(gift.category)) categories.add(gift.category);
    }
    return categories;
  }

  List<Gift> _giftsFor(String category) {
    if (category == 'Tümü') return _gifts;
    if (category == 'Popüler') {
      return _gifts.where((gift) => gift.popular).toList();
    }
    return _gifts.where((gift) => gift.category == category).toList();
  }

  List<Gift> get _visibleGifts => _giftsFor(_category);

  void _selectCategory(String category) {
    final next = _giftsFor(category);
    var selected = _selected;
    if (selected == null || !next.any((gift) => gift.id == selected!.id)) {
      selected = next.isNotEmpty ? next.first : null;
    }
    setState(() {
      _category = category;
      _selected = selected;
    });
  }

  void _setQty(int value) {
    setState(() => _qty = value.clamp(1, 99));
  }

  Future<bool> _confirm(Gift gift, int total) async {
    if (!ref.read(appSettingsProvider).giftConfirm) return true;
    final answer = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hediyeyi gönder'),
        content: Text(
          '${gift.name} × $_qty, $total jeton karşılığında '
          '${widget.toName.isEmpty ? 'alıcıya' : widget.toName} gönderilsin mi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Gönder'),
          ),
        ],
      ),
    );
    return answer == true;
  }

  Future<void> _send() async {
    final gift = _selected;
    if (_sending || gift == null) return;
    if (widget.toUserId.isEmpty) {
      _notice('Hediye göndermek için bir alıcı seç.');
      return;
    }
    final total = gift.cost * _qty;
    if (total > _coins) {
      _notice('Bu hediye için yeterli jetonun yok.');
      return;
    }
    if (!await _confirm(gift, total)) return;
    if (!mounted) return;

    setState(() => _sending = true);
    try {
      final args = <String, dynamic>{
        'to_user': widget.toUserId,
        'gift_id': gift.id,
        'qty': _qty,
        'context': widget.giftContext,
      };
      if (widget.roomId?.isNotEmpty == true) {
        args['room_id'] = widget.roomId;
      }
      if (widget.conversationId?.isNotEmpty == true) {
        args['conversation_id'] = widget.conversationId;
      }
      final res = await ref.read(appApiProvider).call('gift_send', args);
      if (!mounted) return;
      final map = res is Map
          ? Map<String, dynamic>.from(res)
          : const <String, dynamic>{};
      setState(() {
        _coins = (map['coins'] as num?)?.toInt() ?? (_coins - total);
        _sending = false;
      });
      widget.onSent?.call();
      ref.invalidate(appQueryProvider(AppQuery('wallet')));
      ref.invalidate(appQueryProvider(AppQuery('me')));
      ref.invalidate(appQueryProvider(AppQuery('stats')));

      unawaited(_shareEffect(gift, _qty));
      if (ref.read(appSettingsProvider).giftAnimations) {
        showGiftCelebration(
          context,
          gift: gift,
          qty: _qty,
          caption: 'Sen → ${widget.toName}',
        );
      } else {
        _notice('${gift.name} × $_qty gönderildi.');
      }
      if (widget.closeOnSend && mounted) {
        Navigator.of(context).maybePop(true);
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      _notice(appErrorText(error));
    }
  }

  /// Efekti diğer tarafa canlı iletir: DM ve görüntülü eşleşmede yalnızca
  /// alıcıya, sesli odada odadaki herkese.
  Future<void> _shareEffect(Gift gift, int qty) async {
    final me = cachedQueryResult(AppQuery('me'));
    final myMap = me is Map ? me : const <String, dynamic>{};
    final myId = myMap['id']?.toString() ?? '';
    final myName = myMap['name']?.toString().trim().isNotEmpty == true
        ? myMap['name'].toString().trim()
        : 'Biri';
    final rt = ref.read(realtimeClientProvider);
    final room = widget.roomId ?? '';
    final payload = <String, dynamic>{
      'kind': 'gift_fx',
      'gift': {'id': gift.id, 'name': gift.name, 'asset': gift.asset},
      'qty': qty,
      'from': myName,
      'to': widget.toName,
      'scope': room.isNotEmpty ? 'room' : 'private',
    };
    try {
      if (room.isNotEmpty) {
        final res = await ref.read(appApiProvider).call('room_poll', {
          'room_id': room,
        });
        final members = res is Map ? res['members'] : null;
        final ids = <String>{};
        if (members is List) {
          for (final m in members) {
            final user = m is Map ? m['user'] : null;
            final id = user is Map ? user['id']?.toString() ?? '' : '';
            if (id.isNotEmpty && id != myId) ids.add(id);
          }
        }
        rt.broadcast(ids.toList(), payload);
      } else if (widget.toUserId.isNotEmpty) {
        rt.send(widget.toUserId, payload);
      }
    } on Object {
      // Canlı efekt başarısız olsa da hediye gönderildi.
    }
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            if (widget.showTitle) _handle(context),
            if (widget.showTitle) _title(context),
            _recipient(context),
            if (_loading)
              const Expanded(child: ShimmerSkeleton(rows: 5))
            else if (_error != null)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: context.text.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        FilledButton.tonal(
                          onPressed: _load,
                          child: const Text('Tekrar dene'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (widget.toUserId.isEmpty)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Hediye göndermek için bir kullanıcı seç.',
                      textAlign: TextAlign.center,
                      style: context.text.bodyMedium,
                    ),
                  ),
                ),
              )
            else ...[
              _categoryBar(context),
              Expanded(
                child: _visibleGifts.isEmpty
                    ? Center(
                        child: Text(
                          'Bu kategoride hediye yok.',
                          style: context.text.bodyMedium,
                        ),
                      )
                    : _grid(context),
              ),
              _footer(context),
            ],
          ],
        ),
      ),
    );
  }

  Widget _handle(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 2),
      child: Container(
        width: 38,
        height: 4,
        decoration: BoxDecoration(
          color: context.colors.border,
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }

  Widget _title(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: Text('Hediye Gönder', style: context.text.headlineSmall),
          ),
          IconButton(
            tooltip: 'Kapat',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  Widget _recipient(BuildContext context) {
    final colors = context.colors;
    final name = widget.toName.trim().isEmpty ? 'Alıcı' : widget.toName.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.card_giftcard_rounded,
                color: colors.accent,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleSmall,
                  ),
                  Text('Hediye gönderimi', style: context.text.labelSmall),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.toll_rounded, size: 15, color: colors.accent),
                  const SizedBox(width: 4),
                  Text(
                    _coins.toString(),
                    style: context.text.labelLarge?.copyWith(
                      color: colors.accent,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryBar(BuildContext context) {
    final categories = _categories;
    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (_, index) {
          final category = categories[index];
          final selected = category == _category;
          return ChoiceChip(
            label: Text(category),
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => _selectCategory(category),
            labelStyle: context.text.labelMedium?.copyWith(
              color: selected
                  ? context.colors.onStrong
                  : context.colors.textSecondary,
            ),
            selectedColor: context.colors.strong,
            backgroundColor: context.colors.card,
            side: BorderSide(
              color: selected ? context.colors.strong : context.colors.border,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(99),
            ),
          );
        },
      ),
    );
  }

  Widget _grid(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 560 ? 4 : 3;
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 9,
            crossAxisSpacing: 9,
            childAspectRatio: 0.79,
          ),
          itemCount: _visibleGifts.length,
          itemBuilder: (context, index) {
            final gift = _visibleGifts[index];
            return _GiftTile(
              gift: gift,
              selected: gift.id == _selected?.id,
              onTap: () => setState(() => _selected = gift),
            );
          },
        );
      },
    );
  }

  Widget _footer(BuildContext context) {
    final colors = context.colors;
    final gift = _selected;
    final total = (gift?.cost ?? 0) * _qty;
    final canSend = gift != null && total <= _coins && !_sending;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.divider)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (gift != null)
            Row(
              children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: Image.asset(
                    gift.asset,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        Icon(Icons.card_giftcard_rounded, color: colors.accent),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        gift.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleSmall,
                      ),
                      Text(
                        '$total jeton',
                        style: context.text.labelMedium?.copyWith(
                          color: colors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
                _QtyButton(
                  icon: Icons.remove_rounded,
                  onPressed: _qty > 1 ? () => _setQty(_qty - 1) : null,
                ),
                SizedBox(
                  width: 30,
                  child: Text(
                    '$_qty',
                    textAlign: TextAlign.center,
                    style: context.text.titleSmall,
                  ),
                ),
                _QtyButton(
                  icon: Icons.add_rounded,
                  onPressed: _qty < 99 ? () => _setQty(_qty + 1) : null,
                ),
              ],
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: canSend ? _send : null,
              icon: _sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(
                gift == null
                    ? 'Hediye seç'
                    : total > _coins
                    ? 'Yetersiz jeton'
                    : 'Gönder · $total jeton',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GiftTile extends StatelessWidget {
  const _GiftTile({
    required this.gift,
    required this.selected,
    required this.onTap,
  });

  final Gift gift;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: '${gift.name}, ${gift.cost} jeton',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.fromLTRB(6, 7, 6, 6),
          decoration: BoxDecoration(
            color: selected ? colors.accentSoft : colors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? colors.accent : colors.border,
              width: selected ? 1.6 : 1,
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
                    color: colors.accent,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                gift.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: context.text.labelSmall?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 1),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.toll_rounded, size: 11, color: colors.accent),
                  const SizedBox(width: 2),
                  Text(
                    gift.cost.toString(),
                    style: context.text.labelSmall?.copyWith(
                      color: colors.accent,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        style: IconButton.styleFrom(
          backgroundColor: context.colors.card,
          foregroundColor: context.colors.textPrimary,
        ),
      ),
    );
  }
}
