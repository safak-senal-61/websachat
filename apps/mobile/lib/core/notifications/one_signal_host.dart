import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/session_controller.dart';
import '../routing/app_router.dart';
import 'one_signal_service.dart';

/// Keeps the OneSignal identity in sync with the signed-in account, asks for
/// push permission once per install and routes notification taps into the app.
class OneSignalHost extends ConsumerStatefulWidget {
  const OneSignalHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<OneSignalHost> createState() => _OneSignalHostState();
}

class _OneSignalHostState extends ConsumerState<OneSignalHost> {
  bool _permissionRequested = false;

  @override
  void initState() {
    super.initState();
    OneSignalService.instance.addClickListener(_handleNotificationTap);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncSession(ref.read(sessionControllerProvider));
    });
  }

  void _syncSession(Session? session) {
    final userId = session?.userId;
    if (userId == null || userId.isEmpty) {
      OneSignalService.instance.logout();
      return;
    }
    OneSignalService.instance.login(userId);
    if (!_permissionRequested) {
      _permissionRequested = true;
      unawaited(OneSignalService.instance.requestPermissionIfNeeded());
    }
  }

  void _handleNotificationTap(Map<String, dynamic> data) {
    if (!mounted) return;
    final route = data['route'];
    final target = route is String && route.startsWith('/')
        ? route
        : '/notifications';
    ref.read(routerProvider).go(target);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<Session?>(sessionControllerProvider, (_, next) {
      _syncSession(next);
    });
    return widget.child;
  }
}
