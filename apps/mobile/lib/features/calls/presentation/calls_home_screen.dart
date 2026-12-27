import 'package:websachat/core/widgets/social_decoration.dart';
import 'package:websachat/core/widgets/social_scaffold.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/motion/motion_system.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/custom_app_bar.dart';
import '../../../core/widgets/inline_notice.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/premium_button.dart';
import '../data/call_invites.dart';
import '../domain/call_mode.dart';
import 'call_controller.dart';
import 'call_failure_text.dart';

/// Görüşme başlatma ekranı: oda aç, kodla katıl veya kişiyi ara.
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
      MotionFeedback.error();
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
        MotionFeedback.error();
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
          MotionFeedback.success();
        case RingResult.offline:
          _notify('Kullanıcı çevrimdışı. Oda kodunu elle paylaşabilirsin.');
        case RingResult.noConnection:
          _notify('Gerçek zamanlı bağlantı yok, arama iletilemedi.');
      }
      _afterOpen();
    } on Object {
      if (mounted) {
        MotionFeedback.error();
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
      final failure = failureText(state.failure);
      if (failure != null) MotionFeedback.error();
      setState(() => _message = failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy =
        ref.watch(callControllerProvider).phase == CallPhase.connecting;
    // Only the pressed button spins; the others are merely disabled.
    bool spin(String id) => busy && _pending == id;
    VoidCallback? act(VoidCallback fn) => busy ? null : fn;

    return SocialScaffold(
      backgroundColor: context.colors.background,
      appBar: CustomAppBar(
        title: 'Görüşmeler',
        onBack: () => context.go('/discover'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              context.pageGutter,
              AppSpacing.sm,
              context.pageGutter,
              AppSpacing.xxl,
            ),
            children: [
              if (_message != null) ...[
                InlineNotice(message: _message!),
                const SizedBox(height: AppSpacing.md),
              ],
              RevealOnMount(
                child: _Section(
                  icon: LucideIcons.radio,
                  title: 'Oda aç',
                  description: 'Sesli, görüntülü veya yayın odası başlat.',
                  children: [
                    PremiumButton(
                      label: 'Sesli oda aç',
                      icon: LucideIcons.mic,
                      loading: spin('host-voice'),
                      onPressed: act(() => _host(CallMode.voice)),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    PremiumButton(
                      label: 'Görüntülü görüşme aç',
                      icon: LucideIcons.video,
                      loading: spin('host-video'),
                      onPressed: act(() => _host(CallMode.video)),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    PremiumButton(
                      label: 'Görüntülü yayın aç',
                      icon: LucideIcons.podcast,
                      loading: spin('host-broadcast'),
                      onPressed: act(() => _host(CallMode.broadcast)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              RevealOnMount(
                delay: const Duration(milliseconds: 40),
                child: _Section(
                  icon: LucideIcons.keyRound,
                  title: 'Odaya katıl',
                  description: 'Elindeki oda kodunu gir ve bağlan.',
                  children: [
                    TextField(
                      controller: _code,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) {
                        if (!busy) _joinByCode();
                      },
                      decoration: const InputDecoration(
                        labelText: 'Oda kodu',
                        prefixIcon: Icon(LucideIcons.hash),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SecondaryButton(
                      label: spin('join') ? 'Katılınıyor…' : 'Katıl',
                      icon: LucideIcons.logIn,
                      onPressed: act(_joinByCode),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              RevealOnMount(
                delay: const Duration(milliseconds: 80),
                child: _Section(
                  icon: LucideIcons.phoneCall,
                  title: 'Kişiyi ara',
                  description:
                      'Kullanıcı adıyla sesli veya görüntülü arama yap.',
                  children: [
                    TextField(
                      controller: _handle,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) {
                        if (!busy) _ring();
                      },
                      decoration: const InputDecoration(
                        labelText: 'Kullanıcı adı',
                        prefixIcon: Icon(LucideIcons.atSign),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SegmentedButton<CallMode>(
                      segments: const [
                        ButtonSegment(
                          value: CallMode.voice,
                          icon: Icon(LucideIcons.mic, size: 18),
                          label: Text('Sesli'),
                        ),
                        ButtonSegment(
                          value: CallMode.video,
                          icon: Icon(LucideIcons.video, size: 18),
                          label: Text('Görüntülü'),
                        ),
                      ],
                      selected: {_ringMode},
                      onSelectionChanged: busy
                          ? null
                          : (value) {
                              MotionFeedback.select();
                              setState(() => _ringMode = value.first);
                            },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    PremiumButton(
                      label: 'Ara',
                      icon: LucideIcons.phone,
                      loading: spin('ring'),
                      onPressed: act(_ring),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bölüm kabuğu: ikon + başlık + açıklama, altında eylemler.
class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.description,
    required this.children,
  });

  final IconData icon;
  final String title;
  final String description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: SocialDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadii.media),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: SocialDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(AppRadii.control - 2),
                ),
                child: Icon(icon, size: 19, color: colors.accent),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.titleMedium),
                    Text(description, style: context.text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    );
  }
}

/// Copies a room code to the clipboard.
Future<void> copyRoomCode(String code) =>
    Clipboard.setData(ClipboardData(text: code));
