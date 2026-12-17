import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/session_controller.dart';
import '../../../core/routing/app_router.dart';
import '../../realtime/realtime_client.dart';
import '../data/call_invites.dart';
import 'call_controller.dart';

/// Keeps the realtime socket open while signed in and shows incoming calls.
class IncomingCallHost extends ConsumerStatefulWidget {
  const IncomingCallHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<IncomingCallHost> createState() => _IncomingCallHostState();
}

class _IncomingCallHostState extends ConsumerState<IncomingCallHost> {
  StreamSubscription<RealtimeMessage>? _subscription;
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  void _sync() {
    if (!mounted) return;
    final signedIn = ref.read(sessionControllerProvider) != null;
    if (signedIn && _subscription == null) {
      final client = ref.read(realtimeClientProvider);
      _subscription = client.messages.listen(_onMessage);
      unawaited(client.connect());
    } else if (!signedIn) {
      unawaited(_subscription?.cancel());
      _subscription = null;
    }
  }

  void _onMessage(RealtimeMessage message) {
    final invite = CallInvite.tryParse(message);
    if (invite == null || _dialogOpen) return;
    final phase = ref.read(callControllerProvider).phase;
    if (phase == CallPhase.connecting || phase == CallPhase.active) return;
    final navigator = ref.read(rootNavigatorKeyProvider).currentContext;
    if (navigator == null) return;
    _dialogOpen = true;
    showDialog<bool>(
      context: navigator,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Gelen arama'),
        content: Text(invite.room.mode.label),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Reddet'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cevapla'),
          ),
        ],
      ),
    ).then((accepted) async {
      _dialogOpen = false;
      if (accepted != true) return;
      await ref.read(callControllerProvider.notifier).join(invite.room);
      final root = ref.read(rootNavigatorKeyProvider).currentContext;
      if (root != null &&
          root.mounted &&
          ref.read(callControllerProvider).phase == CallPhase.active) {
        GoRouter.of(root).go('/room');
      }
    });
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionControllerProvider, (_, _) => _sync());
    return widget.child;
  }
}
