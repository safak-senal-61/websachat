import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/call_invites.dart';
import '../domain/call_mode.dart';
import 'call_controller.dart';
import 'call_failure_text.dart';

class CallsHomeScreen extends ConsumerStatefulWidget {
  const CallsHomeScreen({super.key});

  @override
  ConsumerState<CallsHomeScreen> createState() => _CallsHomeScreenState();
}

class _CallsHomeScreenState extends ConsumerState<CallsHomeScreen> {
  final _code = TextEditingController();
  final _handle = TextEditingController();
  CallMode _ringMode = CallMode.voice;
  String? _message;
  String? _pending;

  @override
  void initState() {
    super.initState();
    // Clear a finished call so the buttons are usable again.
    Future.microtask(() {
      if (mounted) ref.read(callControllerProvider.notifier).reset();
    });
  }

  @override
  void dispose() {
    _code.dispose();
    _handle.dispose();
    super.dispose();
  }

  Future<void> _host(CallMode mode) async {
    setState(() {
      _message = null;
      _pending = 'host-${mode.name}';
    });
    await ref.read(callControllerProvider.notifier).host(mode);
    _afterOpen();
  }

  Future<void> _joinByCode() async {
    final room = RoomCode.tryParse(_code.text);
    if (room == null) {
      setState(() => _message = 'Oda kodu geçersiz.');
      return;
    }
    setState(() {
      _message = null;
      _pending = 'join';
    });
    await ref.read(callControllerProvider.notifier).join(room);
    _afterOpen();
  }

  Future<void> _ring() async {
    final invites = ref.read(callInvitesProvider);
    setState(() {
      _message = null;
      _pending = 'ring';
    });
    try {
      final userId = await invites.lookup(_handle.text);
      if (userId == null) {
        setState(() {
          _message = 'Kullanıcı bulunamadı.';
          _pending = null;
        });
        return;
      }
      await ref.read(callControllerProvider.notifier).host(_ringMode);
      final state = ref.read(callControllerProvider);
      if (state.phase != CallPhase.active) {
        _afterOpen();
        return;
      }
      final result = await invites.ring(userId, state.room!);
      if (!mounted) return;
      switch (result) {
        case RingResult.sent:
          break;
        case RingResult.offline:
          _notify('Kullanıcı çevrimdışı. Oda kodunu elle paylaşabilirsin.');
        case RingResult.noConnection:
          _notify('Gerçek zamanlı bağlantı yok, arama iletilemedi.');
      }
      _afterOpen();
    } on Object {
      if (mounted) {
        setState(() {
          _message = 'Arama başlatılamadı.';
          _pending = null;
        });
      }
    }
  }

  void _notify(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _afterOpen() {
    if (!mounted) return;
    setState(() => _pending = null);
    final state = ref.read(callControllerProvider);
    if (state.phase == CallPhase.active) {
      context.go('/room');
    } else {
      setState(() => _message = failureText(state.failure));
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy =
        ref.watch(callControllerProvider).phase == CallPhase.connecting;
    // Only the pressed button spins; the others are merely disabled.
    bool spin(String id) => busy && _pending == id;
    VoidCallback? act(VoidCallback fn) => busy ? null : fn;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Görüşmeler'),
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => context.go('/discover'),
          icon: const Icon(LucideIcons.arrowLeft),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          Text('Oda aç', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: 'Sesli oda aç',
            icon: LucideIcons.mic,
            loading: spin('host-voice'),
            onPressed: act(() => _host(CallMode.voice)),
          ),
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: 'Görüntülü görüşme aç',
            icon: LucideIcons.video,
            loading: spin('host-video'),
            onPressed: act(() => _host(CallMode.video)),
          ),
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: 'Görüntülü yayın aç',
            icon: LucideIcons.podcast,
            loading: spin('host-broadcast'),
            onPressed: act(() => _host(CallMode.broadcast)),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text('Odaya katıl', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _code,
            decoration: const InputDecoration(labelText: 'Oda kodu'),
          ),
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: 'Katıl',
            loading: spin('join'),
            onPressed: act(_joinByCode),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text('Kişiyi ara', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _handle,
            decoration: const InputDecoration(labelText: 'Kullanıcı adı'),
          ),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<CallMode>(
            segments: const [
              ButtonSegment(value: CallMode.voice, label: Text('Sesli')),
              ButtonSegment(value: CallMode.video, label: Text('Görüntülü')),
            ],
            selected: {_ringMode},
            onSelectionChanged: (value) =>
                setState(() => _ringMode = value.first),
          ),
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: 'Ara',
            icon: LucideIcons.phone,
            loading: spin('ring'),
            onPressed: act(_ring),
          ),
          if (_message != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              _message!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }
}

/// Copies a room code to the clipboard.
Future<void> copyRoomCode(String code) =>
    Clipboard.setData(ClipboardData(text: code));
