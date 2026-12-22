import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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
      _floating.add(_FloatingReaction(id: id, emoji: emoji, rightOffset: right));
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
    setState(() => _loading = true);
    try {
      final res = await ref.read(appApiProvider).call('match_candidates', {});
      if (!mounted) return;
      final list = res is List
          ? res.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : <Map<String, dynamic>>[];
      setState(() {
        _candidates = list;
        _index = 0;
        _loading = false;
      });
    } on Object {
      if (mounted) setState(() => _loading = false);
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(appErrorText(e))),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(appErrorText(e))),
        );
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
              ListTile(
                title: Text(r),
                onTap: () => Navigator.pop(ctx, r),
              ),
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Şikayetin iletildi.')),
      );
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
    final meAsync = ref.watch(appQueryProvider(AppQuery('me')));
    final me = meAsync.value is Map
        ? Map<String, dynamic>.from(meAsync.value as Map)
        : const <String, dynamic>{};
    final myName = (me['name']?.toString().trim() ?? '').isNotEmpty
        ? me['name'].toString().trim()
        : 'Sen';
    final myHandle = me['handle']?.toString().trim() ?? '';
    final myAvatarId = me['avatar_media_id']?.toString() ?? '';
    final myAvatarUrl = myAvatarId.isEmpty
        ? null
        : mediaUrlOf(ref, myAvatarId);

    final peer = _current;
    final avatarId = peer?['avatar_media_id']?.toString() ?? '';
    final avatarUrl =
        avatarId.isEmpty ? null : mediaUrlOf(ref, avatarId);
    final rawName = peer?['name']?.toString().trim() ?? '';
    final rawHandle = peer?['handle']?.toString().trim() ?? '';
    final displayName = rawName.isEmpty ? 'Kullanıcı' : rawName;
    final bio = peer?['bio']?.toString().trim() ?? '';
    final interests = (peer?['interests'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .take(3)
            .toList() ??
        const <String>[];
    final followed = peer?['followed'] == true;
    const bg = Color(0xFF14111D);
    const surface = Color(0xFF211E2D);
    const lime = Color(0xFFD8FF76);
    const pink = Color(0xFFFF8DBA);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        title: const Text('Görüntülü Eşleş'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (peer != null)
            IconButton(
              tooltip: 'Hediye gönder',
              icon: const Icon(Icons.card_giftcard_rounded),
              onPressed: _openGiftPicker,
            ),
          if (peer != null)
            IconButton(
              tooltip: 'Şikayet Et',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => _reportUser(peer['id'].toString()),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : peer == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Şu an eşleşilecek aktif kullanıcı bulunamadı.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _loadCandidates,
                    child: const Text('Yenile'),
                  ),
                ],
              ),
            )
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  children: [
                    // My profile status bar (proves real user name & avatar)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: const Color(0xFF2D2742),
                            backgroundImage: myAvatarUrl != null
                                ? mediaImageProvider(myAvatarUrl)
                                : null,
                            child: myAvatarUrl == null
                                ? Text(
                                    myName.characters.first.toUpperCase(),
                                    style: const TextStyle(
                                      color: lime,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  myName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                if (myHandle.isNotEmpty)
                                  Text(
                                    '@$myHandle · Eşleşmeye hazır',
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 11,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: lime.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${(_index % _candidates.length) + 1} / ${_candidates.length}',
                              style: const TextStyle(
                                color: lime,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Compact sleek candidate card (not oversized empty box)
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 410),
                          child: GestureDetector(
                            onHorizontalDragEnd: (details) {
                              if ((details.primaryVelocity ?? 0) < -200) {
                                _nextCandidate();
                              } else if ((details.primaryVelocity ?? 0) > 200) {
                                _startMatchCall();
                              }
                            },
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              child: Container(
                                key: ValueKey(peer['id']),
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: surface,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    if (avatarUrl != null)
                                      mediaImage(
                                        avatarUrl,
                                        fit: BoxFit.cover,
                                        gaplessPlayback: true,
                                      )
                                    else
                                      Image.asset(
                                        'assets/images/post_studio.jpg',
                                        fit: BoxFit.cover,
                                      ),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.black.withValues(alpha: 0.25),
                                            Colors.black.withValues(alpha: 0.18),
                                            Colors.black.withValues(alpha: 0.88),
                                          ],
                                          stops: const [0.0, 0.42, 1.0],
                                        ),
                                      ),
                                    ),
                                    if (avatarUrl == null)
                                      Center(
                                        child: Container(
                                          width: 84,
                                          height: 84,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: surface.withValues(alpha: 0.85),
                                            border: Border.all(
                                              color: lime,
                                              width: 2,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            displayName.characters.first
                                                .toUpperCase(),
                                            style: const TextStyle(
                                              color: lime,
                                              fontSize: 34,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    Positioned(
                                      left: 14,
                                      top: 14,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(
                                            alpha: 0.52,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: BoxDecoration(
                                                color: peer['online'] == true
                                                    ? lime
                                                    : Colors.white54,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              peer['online'] == true
                                                  ? 'ÇEVRİMİÇİ'
                                                  : 'EŞLEŞMEYE HAZIR',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      left: 16,
                                      right: 16,
                                      bottom: 16,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            displayName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 21,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            '@$rawHandle',
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 13,
                                            ),
                                          ),
                                          if (bio.isNotEmpty) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              bio,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12.5,
                                              ),
                                            ),
                                          ],
                                          if (interests.isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 6,
                                              children: [
                                                for (final tag in interests)
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 4,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white
                                                          .withValues(
                                                            alpha: 0.14,
                                                          ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            999,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      tag,
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                          onPressed: _connecting ? null : _nextCandidate,
                          icon: const Icon(Icons.skip_next_rounded, size: 20),
                          label: const Text(
                            'Sonraki',
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: followed ? 'Takipten Çık' : 'Takip Et',
                          style: IconButton.styleFrom(
                            backgroundColor: surface,
                            foregroundColor: followed ? pink : Colors.white,
                            padding: const EdgeInsets.all(14),
                          ),
                          onPressed: () => _toggleFollow(peer),
                          icon: Icon(
                            followed
                                ? Icons.favorite_rounded
                                : Icons.person_add_alt_1_rounded,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: lime,
                              foregroundColor: bg,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: _connecting ? null : _startMatchCall,
                            icon: _connecting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: bg,
                                    ),
                                  )
                                : const Icon(Icons.videocam_rounded),
                            label: const Text(
                              'Görüntülü Bağlan',
                              maxLines: 1,
                              softWrap: false,
                            ),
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
    const pink = Color(0xFFFF8DBA);

    return Scaffold(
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
              : const ColoredBox(
                  color: Color(0xFF1E1B2E),
                  child: Center(
                    child: Icon(Icons.videocam_off, color: Colors.white54),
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
                      (_pipOffset.dx + d.delta.dx)
                          .clamp(8.0, screen.width - pipW - 8),
                      (_pipOffset.dy + d.delta.dy)
                          .clamp(48.0, screen.height - pipH - 180),
                    );
                  }),
                  onTap: () => setState(() => _swapVideos = !_swapVideos),
                  onDoubleTap: () =>
                      setState(() => _pipExpanded = !_pipExpanded),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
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
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Icon(
                                _pipExpanded
                                    ? Icons.close_fullscreen_rounded
                                    : Icons.open_in_full_rounded,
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
                        icon: const Icon(Icons.card_giftcard_rounded),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        tooltip: 'Şikayet Et',
                        onPressed: peer == null
                            ? null
                            : () => _reportUser(peer['id'].toString()),
                        icon: const Icon(Icons.flag_outlined),
                      ),
                      const SizedBox(width: 6),
                      FilledButton.tonalIcon(
                        onPressed: () => _endAndNext(next: true),
                        icon: const Icon(Icons.skip_next_rounded),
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
                          foregroundColor: followed ? pink : Colors.white,
                        ),
                        onPressed: () => _toggleFollow(peer),
                        icon: Icon(
                          followed
                              ? Icons.favorite_rounded
                              : Icons.person_add_alt_1_rounded,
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
                            decoration: BoxDecoration(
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
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.35),
                        Colors.black.withValues(alpha: 0.65),
                      ],
                    ),
                  ),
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
                              child: ShaderMask(
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Colors.white,
                                      ],
                                      stops: [0.0, 0.22],
                                    ).createShader(bounds),
                                blendMode: BlendMode.dstIn,
                                child: ListView.builder(
                                  shrinkWrap: true,
                                  reverse: true,
                                  itemCount: _chatMessages.length,
                                  itemBuilder: (_, i) {
                                    final m = _chatMessages[
                                        _chatMessages.length - 1 - i];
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
                                        decoration: BoxDecoration(
                                          color: mine
                                              ? colors.primary.withValues(
                                                  alpha: 0.68,
                                                )
                                              : Colors.black.withValues(
                                                  alpha: 0.45,
                                                ),
                                          borderRadius:
                                              BorderRadius.circular(14),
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
                            ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      Colors.black.withValues(alpha: 0.45),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: ctrl.toggleMic,
                                icon: Icon(
                                  media.micOn ? Icons.mic : Icons.mic_off,
                                ),
                              ),
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      Colors.black.withValues(alpha: 0.45),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: ctrl.toggleCamera,
                                icon: Icon(
                                  media.cameraOn
                                      ? Icons.videocam
                                      : Icons.videocam_off,
                                ),
                              ),
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      Colors.black.withValues(alpha: 0.45),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: ctrl.switchCamera,
                                icon: const Icon(Icons.cameraswitch_outlined),
                              ),
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      Colors.black.withValues(alpha: 0.45),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: peer == null ? null : _openGiftPicker,
                                icon: const Icon(Icons.card_giftcard_rounded),
                              ),
                              IconButton.filled(
                                style: IconButton.styleFrom(
                                  backgroundColor: colors.error,
                                ),
                                onPressed: () => _endAndNext(),
                                icon: const Icon(Icons.call_end),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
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
                                    Icons.emoji_emotions_outlined,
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
                                    Icons.send_rounded,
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
