import 'package:websachat/core/widgets/social_decoration.dart';
import 'package:websachat/core/widgets/social_scaffold.dart';

import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/app/app_api.dart';
import '../../calls/data/call_engine.dart';
import '../../calls/data/call_invites.dart';
import '../../calls/domain/call_mode.dart';
import '../../calls/presentation/call_controller.dart';
import '../../calls/presentation/call_failure_text.dart';
import '../../gifts/presentation/gift_picker.dart';
import '../../realtime/realtime_client.dart';
import '../../social/data/media_uploader.dart';
import '../../../core/media/media_image.dart';
import '../../../core/motion/motion_system.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/animated_icon_button.dart';
import '../../../core/widgets/inline_notice.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';

class _FloatingReaction {
  _FloatingReaction({
    required this.id,
    required this.emoji,
    required this.rightOffset,
  });

  final int id;
  final String emoji;
  final double rightOffset;
}

class VideoMatchScreen extends ConsumerStatefulWidget {
  const VideoMatchScreen({super.key});

  @override
  ConsumerState<VideoMatchScreen> createState() => _VideoMatchScreenState();
}

class _VideoMatchScreenState extends ConsumerState<VideoMatchScreen> {
  final _msgCtrl = TextEditingController();
  final _rng = Random();
  List<Map<String, dynamic>> _candidates = const [];
  int _index = 0;
  bool _loading = true;
  bool _connecting = false;
  String? _loadError;
  String? _conversationId;
  List<Map<String, dynamic>> _chatMessages = const [];
  StreamSubscription<RealtimeMessage>? _rtSub;

  // WhatsApp-style PiP state
  Offset _pipOffset = const Offset(12, 68);
  bool _swapVideos = false;
  bool _pipExpanded = false;

  // Floating emoji reactions
  final List<_FloatingReaction> _floating = [];
  int _reactionSeq = 0;

  @override
  void initState() {
    super.initState();
    _loadCandidates();
    _rtSub = ref.read(realtimeClientProvider).messages.listen((msg) {
      final p = msg.payload;
      if (p is! Map) return;
      if (p['kind'] == 'dm_notify' &&
          p['conversation_id']?.toString() == _conversationId) {
        _refreshChat();
      } else if (p['kind'] == 'room_reaction') {
        final emoji = p['emoji']?.toString();
        if (emoji != null && emoji.isNotEmpty) {
          _spawnFloatingEmoji(emoji);
        }
      }
    });
  }

  @override
  void dispose() {
    _rtSub?.cancel();
    _msgCtrl.dispose();
    super.dispose();
  }

  void _spawnFloatingEmoji(String emoji) {
    if (!mounted) return;
    final id = ++_reactionSeq;
    final right = 18.0 + _rng.nextInt(48);
    setState(() {
      _floating.add(
        _FloatingReaction(id: id, emoji: emoji, rightOffset: right),
      );
    });
    Future.delayed(const Duration(milliseconds: 1900), () {
      if (!mounted) return;
      setState(() {
        _floating.removeWhere((e) => e.id == id);
      });
    });
  }

  void _sendReaction(String emoji) {
    _spawnFloatingEmoji(emoji);
    final peerId = _current?['id']?.toString() ?? '';
    if (peerId.isNotEmpty) {
      ref.read(realtimeClientProvider).send(peerId, {
        'kind': 'room_reaction',
        'emoji': emoji,
      });
    }
  }

  void _openGiftPicker() {
    final peer = _current;
    final peerId = peer?['id']?.toString() ?? '';
    if (peerId.isEmpty) return;
    showGiftPicker(
      context,
      toUserId: peerId,
      toName: peer?['name']?.toString() ?? 'Kullanıcı',
      conversationId: _conversationId,
      giftContext: 'video_match',
      onSent: _refreshChat,
    );
  }

  Future<void> _loadCandidates() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final res = await ref.read(appApiProvider).call('match_candidates', {});
      if (!mounted) return;
      final list = res is List
          ? res
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : <Map<String, dynamic>>[];
      setState(() {
        _candidates = list;
        _index = 0;
        _loading = false;
      });
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = appErrorText(e);
        });
      }
    }
  }

  Map<String, dynamic>? get _current =>
      _candidates.isEmpty ? null : _candidates[_index % _candidates.length];

  void _nextCandidate() {
    if (_candidates.isEmpty) return;
    setState(() {
      _index = (_index + 1) % _candidates.length;
    });
  }

  Future<void> _toggleFollow(Map<String, dynamic> peer) async {
    final uid = peer['id']?.toString() ?? '';
    if (uid.isEmpty) return;
    final prev = peer['followed'] == true;
    try {
      final res = await ref.read(appApiProvider).call('follow_toggle', {
        'user_id': uid,
      });
      if (!mounted) return;
      final followed = res is Map ? res['followed'] == true : !prev;
      setState(() {
        peer['followed'] = followed;
      });
      if (followed) _spawnFloatingEmoji('❤️');
      ref.invalidate(appQueryProvider);
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(appErrorText(e))));
      }
    }
  }

  Future<void> _startMatchCall() async {
    final peer = _current;
    if (peer == null || _connecting) return;
    final peerId = peer['id']?.toString() ?? '';
    if (peerId.isEmpty) return;
    setState(() => _connecting = true);
    try {
      final ctrl = ref.read(callControllerProvider.notifier);
      if (ref.read(callControllerProvider).room != null) {
        await ctrl.end();
        ctrl.reset();
      }
      await ctrl.host(CallMode.video);
      final st = ref.read(callControllerProvider);
      final err = failureText(st.failure);
      if (err != null || st.room == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(err ?? 'Görüntülü bağlantı kurulamadı.')),
          );
        }
        ctrl.reset();
        return;
      }
      await ref.read(callInvitesProvider).ring(peerId, st.room!);
      final dm = await ref.read(appApiProvider).call('dm_open', {
        'user_id': peerId,
      });
      if (!mounted) return;
      if (dm is Map && dm['conversation_id'] != null) {
        _conversationId = dm['conversation_id'].toString();
        await _refreshChat();
      }
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _refreshChat() async {
    final cid = _conversationId;
    if (cid == null) return;
    try {
      final res = await ref.read(appApiProvider).call('dm_thread', {
        'conversation_id': cid,
      });
      if (!mounted || res is! Map) return;
      final msgs = res['messages'];
      if (msgs is List) {
        setState(() {
          _chatMessages = msgs
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        });
      }
    } on Object {
      // Ignore transient chat poll errors during video call.
    }
  }

  Future<void> _sendCallMessage() async {
    final text = _msgCtrl.text.trim();
    final cid = _conversationId;
    final peerId = _current?['id']?.toString() ?? '';
    if (text.isEmpty || cid == null) return;
    _msgCtrl.clear();
    try {
      await ref.read(appApiProvider).call('dm_send', {
        'conversation_id': cid,
        'body': text,
      });
      if (peerId.isNotEmpty) {
        ref.read(realtimeClientProvider).send(peerId, {
          'kind': 'dm_notify',
          'conversation_id': cid,
        });
      }
      await _refreshChat();
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(appErrorText(e))));
      }
    }
  }

  Future<void> _reportUser(String userId) async {
    const reasons = [
      'Uygunsuz davranış',
      'Spam veya dolandırıcılık',
      'Taciz veya hakaret',
      'Sahte profil',
    ];
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Kullanıcıyı Şikayet Et')),
            for (final r in reasons)
              ListTile(title: Text(r), onTap: () => Navigator.pop(ctx, r)),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    await ref.read(appApiProvider).call('report_create', {
      'user_id': userId,
      'kind': 'user',
      'reason': picked,
    });
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Şikayetin iletildi.')));
    }
  }

  Future<void> _endAndNext({bool next = false}) async {
    final ctrl = ref.read(callControllerProvider.notifier);
    await ctrl.end();
    ctrl.reset();
    _conversationId = null;
    _chatMessages = const [];
    _swapVideos = false;
    if (next) _nextCandidate();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final call = ref.watch(callControllerProvider);
    final ctrl = ref.read(callControllerProvider.notifier);
    final engine = ctrl.engine;

    if (call.phase == CallPhase.active && engine != null) {
      return _buildWhatsAppStyleVideoChat(context, engine, ctrl);
    }
    return _buildDiscoveryDeck(context);
  }

  Widget _buildDiscoveryDeck(BuildContext context) {
    final colors = context.colors;
    final peer = _current;
    final gutter = context.pageGutter;
    final avatarId = peer?['avatar_media_id']?.toString() ?? '';
    final avatarUrl = avatarId.isEmpty ? null : mediaUrlOf(ref, avatarId);
    final rawName = peer?['name']?.toString().trim() ?? '';
    final rawHandle = peer?['handle']?.toString().trim() ?? '';
    final displayName = rawName.isEmpty ? 'Kullanıcı' : rawName;
    final bio = peer?['bio']?.toString().trim() ?? '';
    final interests =
        (peer?['interests'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .take(4)
            .toList() ??
        const <String>[];
    final followed = peer?['followed'] == true;
    final position = _candidates.isEmpty
        ? 0
        : (_index % _candidates.length) + 1;

    final header = Padding(
      padding: EdgeInsets.fromLTRB(gutter - 12, AppSpacing.xxs, gutter - 12, 0),
      child: SizedBox(
        height: AppSizes.minTapTarget,
        child: Row(
          children: [
            AnimatedIconButton(
              icon: LucideIcons.arrowLeft,
              semanticLabel: 'Geri',
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/discover');
                }
              },
            ),
            Expanded(
              child: Text(
                'Görüntülü Eşleş',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (peer != null)
              AnimatedIconButton(
                icon: LucideIcons.gift,
                semanticLabel: 'Hediye gönder',
                onPressed: _openGiftPicker,
              ),
            if (peer != null)
              AnimatedIconButton(
                icon: LucideIcons.flag,
                semanticLabel: 'Şikâyet et',
                onPressed: () => _reportUser(peer['id'].toString()),
              ),
          ],
        ),
      ),
    );

    Widget body;
    if (_loading) {
      body = Padding(
        padding: EdgeInsets.symmetric(horizontal: gutter),
        child: const SkeletonShimmer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: AppSpacing.sm),
              SkeletonBox(height: 26, width: 210),
              SizedBox(height: AppSpacing.xs),
              SkeletonBox(height: 13, width: 240),
              SizedBox(height: AppSpacing.lg),
              SkeletonBox(height: 360, radius: AppRadii.media),
              SizedBox(height: AppSpacing.md),
              SkeletonBox(height: 22, width: 160),
              SizedBox(height: AppSpacing.xs),
              SkeletonBox(height: 13, width: 220),
            ],
          ),
        ),
      );
    } else if (peer == null) {
      body = Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: gutter),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_loadError != null) ...[
                InlineNotice(message: _loadError!),
                const SizedBox(height: AppSpacing.md),
              ],
              EmptyState(
                icon: LucideIcons.video,
                title: 'Şu an eşleşilecek aktif kullanıcı bulunamadı.',
                message: 'Biraz sonra yeniden dene.',
                actionLabel: 'Yenile',
                onAction: _loadCandidates,
              ),
            ],
          ),
        ),
      );
    } else {
      body = SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          gutter,
          AppSpacing.sm,
          gutter,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const RevealOnMount(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DeckLabel('CANLI EŞLEŞME'),
                  SizedBox(height: AppSpacing.xs),
                  _DeckHeadline('Kamera aç, yeni biriyle tanış.'),
                  SizedBox(height: AppSpacing.sm),
                  _DeckLead(
                    'Beğendiğin profille hemen görüntülü konuşmaya başla.',
                  ),
                ],
              ),
            ),
            if (_loadError != null) ...[
              const SizedBox(height: AppSpacing.md),
              InlineNotice(message: _loadError!),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Text(
                  '$position / ${_candidates.length}',
                  style: context.text.labelSmall?.copyWith(
                    color: colors.textSecondary,
                    letterSpacing: 1,
                  ),
                ),
                const Spacer(),
                Text(
                  'Yana kaydırarak ilerle',
                  style: context.text.labelSmall?.copyWith(
                    color: colors.textDisabled,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity < -200) {
                  _nextCandidate();
                } else if (velocity > 200) {
                  _startMatchCall();
                }
              },
              child: AnimatedSwitcher(
                duration: MotionSpec.of(context, MotionSpec.standard),
                switchInCurve: MotionSpec.emphasized,
                switchOutCurve: MotionSpec.exit,
                child: Column(
                  key: ValueKey(peer['id']),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.media),
                      child: AspectRatio(
                        aspectRatio: 4 / 5,
                        child: avatarUrl != null
                            ? mediaImage(
                                avatarUrl,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                              )
                            : Image.asset(
                                'assets/images/post_studio.jpg',
                                fit: BoxFit.cover,
                                cacheWidth: 900,
                              ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.headlineMedium,
                          ),
                        ),
                        if (peer['online'] == true) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: SocialDecoration(
                              color: colors.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'ÇEVRİMİÇİ',
                            style: context.text.labelSmall?.copyWith(
                              color: colors.success,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (rawHandle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '@$rawHandle',
                        style: context.text.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                    if (bio.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(bio, style: context.text.bodyMedium),
                    ],
                    if (interests.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final tag in interests)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: AppSpacing.xxs,
                              ),
                              decoration: SocialDecoration(
                                border: Border.all(color: colors.border),
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                              ),
                              child: Text(
                                tag,
                                style: context.text.labelSmall?.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: 'Sonraki',
                    icon: LucideIcons.skipForward,
                    onPressed: _connecting ? null : _nextCandidate,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                AnimatedIconButton(
                  icon: LucideIcons.userPlus,
                  activeIcon: LucideIcons.heart,
                  active: followed,
                  activeColor: colors.accent,
                  semanticLabel: followed ? 'Takipten çık' : 'Takip et',
                  onPressed: () => _toggleFollow(peer),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            PremiumButton(
              label: 'Görüntülü bağlan',
              icon: LucideIcons.video,
              loading: _connecting,
              onPressed: _connecting ? null : _startMatchCall,
            ),
          ],
        ),
      );
    }

    return SocialScaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  /// WhatsApp-style video layout: draggable & swappable PiP, right-side follow
  /// & floating emoji reactions, and translucent bottom chat over live video.
  Widget _buildWhatsAppStyleVideoChat(
    BuildContext context,
    CallEngine engine,
    CallController ctrl,
  ) {
    final peer = _current;
    final colors = Theme.of(context).colorScheme;
    final screen = MediaQuery.sizeOf(context);
    final pipW = _pipExpanded ? 144.0 : 104.0;
    final pipH = _pipExpanded ? 200.0 : 146.0;
    final followed = peer?['followed'] == true;
    final followTint = context.colors.accent;

    return SocialScaffold(
      backgroundColor: Colors.black,
      body: ValueListenableBuilder<MediaState>(
        valueListenable: engine.state,
        builder: (context, media, _) {
          final remoteVideoPeer =
              media.peers.where((p) => p.hasVideo).firstOrNull ??
              media.peers.firstOrNull;

          Widget remoteSurface() => remoteVideoPeer != null
              ? engine.remoteView(remoteVideoPeer)
              : Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 12),
                      Text(
                        '${peer?['name'] ?? 'Kullanıcı'} bağlanıyor…',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                );

          Widget localSurface() => media.cameraOn
              ? engine.localView()
              : ColoredBox(
                  color: colors.surface,
                  child: const Center(
                    child: Icon(LucideIcons.videoOff, color: Colors.white54),
                  ),
                );

          final fullView = _swapVideos ? localSurface() : remoteSurface();
          final pipView = _swapVideos ? remoteSurface() : localSurface();

          return Stack(
            fit: StackFit.expand,
            children: [
              fullView,
              // Draggable, tap-to-swap, double-tap-to-resize WhatsApp-style PiP
              Positioned(
                left: _pipOffset.dx.clamp(8.0, screen.width - pipW - 8),
                top: _pipOffset.dy.clamp(48.0, screen.height - pipH - 180),
                width: pipW,
                height: pipH,
                child: GestureDetector(
                  onPanUpdate: (d) => setState(() {
                    _pipOffset = Offset(
                      (_pipOffset.dx + d.delta.dx).clamp(
                        8.0,
                        screen.width - pipW - 8,
                      ),
                      (_pipOffset.dy + d.delta.dy).clamp(
                        48.0,
                        screen.height - pipH - 180,
                      ),
                    );
                  }),
                  onTap: () => setState(() => _swapVideos = !_swapVideos),
                  onDoubleTap: () =>
                      setState(() => _pipExpanded = !_pipExpanded),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: SocialDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white70, width: 1.5),
                      boxShadow: const [
                        BoxShadow(color: Colors.black45, blurRadius: 12),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          pipView,
                          Positioned(
                            right: 4,
                            bottom: 4,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: SocialDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Icon(
                                _pipExpanded
                                    ? LucideIcons.minimize2
                                    : LucideIcons.maximize2,
                                size: 13,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Top bar
              Positioned(
                left: 12,
                right: 12,
                top: 12,
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    children: [
                      if (peer != null)
                        Chip(
                          backgroundColor: Colors.black45,
                          label: Text(
                            peer['name']?.toString() ?? '',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      const Spacer(),
                      IconButton.filledTonal(
                        tooltip: 'Hediye gönder',
                        onPressed: peer == null ? null : _openGiftPicker,
                        icon: const Icon(LucideIcons.gift),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        tooltip: 'Şikayet Et',
                        onPressed: peer == null
                            ? null
                            : () => _reportUser(peer['id'].toString()),
                        icon: const Icon(LucideIcons.flag),
                      ),
                      const SizedBox(width: 6),
                      FilledButton.tonalIcon(
                        onPressed: () => _endAndNext(next: true),
                        icon: const Icon(LucideIcons.skipForward),
                        label: const Text('Sonraki'),
                      ),
                    ],
                  ),
                ),
              ),
              // Floating emoji effect layer
              for (final item in _floating)
                _FloatingEmojiWidget(
                  key: ValueKey(item.id),
                  emoji: item.emoji,
                  right: item.rightOffset,
                ),
              // Right-side follow/heart & emoji reaction rail
              Positioned(
                right: 12,
                bottom: 295,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (peer != null)
                      IconButton.filledTonal(
                        tooltip: followed ? 'Takipten Çık' : 'Takip Et',
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black.withValues(alpha: 0.45),
                          foregroundColor: followed ? followTint : Colors.white,
                        ),
                        onPressed: () => _toggleFollow(peer),
                        icon: Icon(
                          followed
                              ? Icons.favorite_rounded
                              : LucideIcons.userPlus,
                        ),
                      ),
                    const SizedBox(height: 6),
                    for (final emoji in const ['❤️', '🔥', '👏', '😂'])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _sendReaction(emoji),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: SocialDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 18),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Transparent overlay messages + controls over live video (full width)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.55),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_chatMessages.isNotEmpty)
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 140),
                              child: ListView.builder(
                                shrinkWrap: true,
                                reverse: true,
                                itemCount: _chatMessages.length,
                                itemBuilder: (_, i) {
                                  final m =
                                      _chatMessages[_chatMessages.length -
                                          1 -
                                          i];
                                  final mine = m['mine'] == true;
                                  return Align(
                                    alignment: mine
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 3,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: SocialDecoration(
                                        color: mine
                                            ? colors.primary.withValues(
                                                alpha: 0.68,
                                              )
                                            : Colors.black.withValues(
                                                alpha: 0.45,
                                              ),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.14,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        m['body']?.toString() ?? '',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black.withValues(
                                    alpha: 0.45,
                                  ),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: ctrl.toggleMic,
                                icon: Icon(
                                  media.micOn
                                      ? LucideIcons.mic
                                      : LucideIcons.micOff,
                                ),
                              ),
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black.withValues(
                                    alpha: 0.45,
                                  ),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: ctrl.toggleCamera,
                                icon: Icon(
                                  media.cameraOn
                                      ? LucideIcons.video
                                      : LucideIcons.videoOff,
                                ),
                              ),
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black.withValues(
                                    alpha: 0.45,
                                  ),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: ctrl.switchCamera,
                                icon: const Icon(LucideIcons.switchCamera),
                              ),
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black.withValues(
                                    alpha: 0.45,
                                  ),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: peer == null
                                    ? null
                                    : _openGiftPicker,
                                icon: const Icon(LucideIcons.gift),
                              ),
                              IconButton.filled(
                                style: IconButton.styleFrom(
                                  backgroundColor: colors.error,
                                ),
                                onPressed: () => _endAndNext(),
                                icon: const Icon(LucideIcons.phoneOff),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: SocialDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  tooltip: 'Emoji',
                                  icon: const Icon(
                                    LucideIcons.smile,
                                    color: Colors.white70,
                                  ),
                                  onPressed: () {
                                    _msgCtrl.text = '${_msgCtrl.text}😊';
                                  },
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: _msgCtrl,
                                    style: const TextStyle(color: Colors.white),
                                    onSubmitted: (_) => _sendCallMessage(),
                                    decoration: const InputDecoration(
                                      hintText: 'Mesaj yaz…',
                                      hintStyle: TextStyle(
                                        color: Colors.white54,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Gönder',
                                  icon: Icon(
                                    LucideIcons.send,
                                    color: colors.primary,
                                  ),
                                  onPressed: _sendCallMessage,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DeckLabel extends StatelessWidget {
  const _DeckLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.text.labelSmall?.copyWith(
      color: context.colors.accent,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
    ),
  );
}

class _DeckHeadline extends StatelessWidget {
  const _DeckHeadline(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: context.text.headlineMedium);
}

class _DeckLead extends StatelessWidget {
  const _DeckLead(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.text.bodyMedium?.copyWith(
      color: context.colors.textSecondary,
    ),
  );
}

class _FloatingEmojiWidget extends StatelessWidget {
  const _FloatingEmojiWidget({
    super.key,
    required this.emoji,
    required this.right,
  });

  final String emoji;
  final double right;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1800),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Positioned(
          right: right + sin(t * pi * 2) * 14,
          bottom: 180 + t * 280,
          child: IgnorePointer(
            child: Opacity(
              opacity: (1.0 - t).clamp(0.0, 1.0),
              child: Transform.scale(
                scale: 0.85 + t * 0.55,
                child: Text(emoji, style: const TextStyle(fontSize: 30)),
              ),
            ),
          ),
        );
      },
    );
  }
}
