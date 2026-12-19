import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/floating_navigation.dart';
import '../social/data/social_repository.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;
  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _creating = false;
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
