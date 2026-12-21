import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/session_controller.dart';
import '../routing/app_router.dart';
import 'one_signal_service.dart';

/// Keeps OneSignal identity in sync with the signed-in account and shows the
/// one-time SDK verification dialog after a server-assigned subscription lands.
class OneSignalHost extends ConsumerStatefulWidget {
  const OneSignalHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<OneSignalHost> createState() => _OneSignalHostState();
}

class _OneSignalHostState extends ConsumerState<OneSignalHost> {
  bool _dialogShown = false;
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    OneSignalService.instance.addPushSubscriptionObserver(_handleSubscription);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncSession(ref.read(sessionControllerProvider));
      _maybeShowVerificationDialog(OneSignalService.instance.pushSubscriptionId);
    });
  }

  void _syncSession(Session? session) {
    final userId = session?.userId;
    if (userId == null || userId.isEmpty) {
      OneSignalService.instance.logout();
      return;
    }
    OneSignalService.instance.login(userId);
  }

  void _handleSubscription(String? subscriptionId) {
    _maybeShowVerificationDialog(subscriptionId);
  }

  bool _isRegistered(String? subscriptionId) =>
      subscriptionId != null &&
      subscriptionId.isNotEmpty &&
      !subscriptionId.startsWith('local-');

  void _maybeShowVerificationDialog(String? subscriptionId) {
    if (!mounted || _dialogShown || _dialogOpen) return;
    if (!_isRegistered(subscriptionId)) return;
    final navigator = ref.read(rootNavigatorKeyProvider).currentContext;
    if (navigator == null || !navigator.mounted) return;

    _dialogShown = true;
    _dialogOpen = true;
    showDialog<void>(
      context: navigator,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Your OneSignal SDK integration is complete!'),
        content: const Text(
          'You can now send Push Notifications & In-App Messages through '
          'OneSignal. Tap below to enable push notifications.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              unawaited(OneSignalService.instance.requestPermission());
            },
            child: const Text('Got it'),
          ),
        ],
      ),
    ).whenComplete(() {
      _dialogOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<Session?>(sessionControllerProvider, (_, next) {
      _syncSession(next);
    });
    return widget.child;
  }
}
