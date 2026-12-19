import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_api.dart';
import '../../core/widgets/floating_navigation.dart';
import '../realtime/realtime_client.dart';
import '../social/data/social_repository.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;
  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _creating = false;
  StreamSubscription<RealtimeMessage>? _rtSub;

  @override
  void initState() {
    super.initState();
    _rtSub = ref.read(realtimeClientProvider).messages.listen((msg) {
      final payload = msg.payload;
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

  @override
  void dispose() {
    _rtSub?.cancel();
    super.dispose();
  }

  Future<void> _create() async {
    if (_creating) return;
    setState(() => _creating = true);
    try {
      await context.push('/post-new');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.navigationShell;
    // Another member's profile is a detail route with its own design bar.
    if (GoRouterState.of(context).uri.queryParameters['u'] != null) {
      return shell;
    }
    final unread = ref.watch(unreadMessagesProvider);
    return PopScope<Object?>(
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && shell.currentIndex != 0) shell.goBranch(0);
      },
      child: Scaffold(
        body: FloatingNavigation(
          body: shell,
          selectedIndex: shell.currentIndex,
          onSelected: (index) => shell.goBranch(index),
          onCreate: _creating ? null : _create,
          unreadCount: unread,
        ),
      ),
    );
  }
}
