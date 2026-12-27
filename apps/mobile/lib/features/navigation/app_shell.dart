import 'package:websachat/core/widgets/social_scaffold.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_api.dart';
import '../../core/widgets/floating_navigation.dart';
import '../realtime/realtime_client.dart';
import '../gifts/domain/gift.dart';
import '../gifts/presentation/gift_celebration.dart';
import '../settings/data/app_settings.dart';
import '../social/data/social_repository.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;
  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  StreamSubscription<RealtimeMessage>? _rtSub;
  Timer? _notificationsPoll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshNotifications();
    _notificationsPoll = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _refreshNotifications(),
    );
    _rtSub = ref.read(realtimeClientProvider).messages.listen((msg) {
      final payload = msg.payload;
      if (payload is Map && payload['kind'] == 'gift_fx') {
        _playIncomingGift(payload);
        return;
      }
      if (payload is Map && payload['kind'] == 'dm_notify') {
        ref.invalidate(appQueryProvider(AppQuery('dm_unread_count')));
        ref.invalidate(appQueryProvider(AppQuery('dm_list')));
        final cid = payload['conversation_id']?.toString();
        if (cid != null && cid.isNotEmpty) {
          ref.invalidate(
            appQueryProvider(AppQuery('dm_thread', {'conversation_id': cid})),
          );
        }
      }
    });
  }

  void _playIncomingGift(Map<dynamic, dynamic> payload) {
    if (!ref.read(appSettingsProvider).giftAnimations) return;
    final raw = payload['gift'];
    if (raw is! Map) return;
    final gift = Gift.fromMap(Map<String, dynamic>.from(raw));
    final qty = (payload['qty'] as num?)?.toInt() ?? 1;
    final from = payload['from']?.toString() ?? 'Biri';
    final to = payload['to']?.toString() ?? '';
    final room = payload['scope'] == 'room';
    final caption = room && to.isNotEmpty ? '$from → $to' : '$from gönderdi';
    showGiftCelebration(context, gift: gift, qty: qty, caption: caption);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshNotifications();
  }

  /// Gift and message notifications are stored server-side while the app is
  /// offline. Refreshing on resume and periodically brings that inbox back
  /// without relying on a push provider.
  void _refreshNotifications() {
    if (!mounted) return;
    ref.invalidate(appQueryProvider(AppQuery('notifications')));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notificationsPoll?.cancel();
    _rtSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.navigationShell;
    final unread = ref.watch(unreadMessagesProvider);
    final showBadge = ref.watch(appSettingsProvider).navigationBadge;
    return PopScope<Object?>(
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && shell.currentIndex != 0) shell.goBranch(0);
      },
      child: SocialScaffold(
        body: FloatingNavigation(
          body: shell,
          selectedIndex: shell.currentIndex,
          onSelected: (index) => shell.goBranch(index),
          onCreate: () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            builder: (sheet) => SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final item in const [
                      ('Gönderi paylaş', '/post-new', Icons.edit),
                      ('Sesli oda aç', '/room-new', Icons.mic),
                      ('Canlı yayın başlat', '/live-new', Icons.videocam),
                      ('Kişi ara', '/users', Icons.search),
                    ])
                      ListTile(
                        leading: Icon(item.$3),
                        title: Text(item.$1),
                        onTap: () {
                          Navigator.of(sheet).pop();
                          if (item.$2 == '/users') {
                            shell.goBranch(2);
                          } else {
                            context.push(item.$2);
                          }
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
          unreadCount: showBadge ? unread : 0,
        ),
      ),
    );
  }
}
