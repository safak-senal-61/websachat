import 'package:websachat/core/widgets/social_decoration.dart';
import 'package:websachat/core/widgets/social_scaffold.dart';

import 'dart:async';
import 'dart:io';

import 'package:emoji_picker_flutter/emoji_picker_flutter.dart'
    show
        BottomActionBarConfig,
        CategoryViewConfig,
        Config,
        EmojiPicker,
        EmojiViewConfig,
        SearchViewConfig;
import 'package:flutter/services.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/audio/ui_sounds.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';

import '../../../core/app/app_api.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/network/api_client.dart';
import '../../gifts/presentation/gift_picker.dart';
import '../../realtime/realtime_client.dart';
import '../data/media_uploader.dart';
import 'photo_crop_screen.dart';
import 'recording_indicator.dart';
import 'voice_message_bubble.dart';
import '../../../core/media/media_image.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/custom_bottom_sheet.dart';

class DmChatScreen extends ConsumerStatefulWidget {
  const DmChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<DmChatScreen> createState() => _DmChatScreenState();
}

class _DmChatScreenState extends ConsumerState<DmChatScreen>
    with WidgetsBindingObserver {
  final InMemoryChatController _chatCtrl = InMemoryChatController();
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final FocusNode _inputFocus = FocusNode();
  final ImagePicker _picker = ImagePicker();
  final AudioRecorder _recorder = AudioRecorder();
  double _lastInset = 0;

  Timer? _pollTimer;
  Timer? _presenceTimer;
  Timer? _typingExpire;
  DateTime _lastTypingSent = DateTime.fromMillisecondsSinceEpoch(0);
  bool _peerTyping = false;
  bool _wsOnline = false;
  bool _emojiOpen = false;
  Timer? _recordTimer;
  StreamSubscription<RealtimeMessage>? _rtSub;
  StreamSubscription<Amplitude>? _ampSub;

  Map<String, dynamic> _peer = const {};
  bool _loading = true;
  bool _busy = false;
  bool _recording = false;
  Duration _recordDuration = Duration.zero;
  final List<double> _liveAmps = [];
  String _lastSig = '';

  /// Yuklenmekte olan gorsellerin yerel onizlemesi (mesaj kimligi -> bayt).
  final Map<String, Uint8List> _localImages = {};

  String? _replyToId;
  String? _replyPreview;
  String? _chatNotice;
  bool _noticeIsModeration = false;
  Timer? _noticeTimer;

  bool get _isPeerOnline => _wsOnline || _peer['online'] == true;

  String get _myId => ref.read(sessionControllerProvider)?.userId ?? 'me';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _inputFocus.addListener(() {
      if (_inputFocus.hasFocus) _scheduleScrollToBottom();
    });
    _loadThread();
    // Anlık iletim WebSocket ile gelir; yoklama yalnızca yedek.
    _pollTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) _loadThread(silent: true);
    });
    _presenceTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _refreshPresence(),
    );
    _inputCtrl.addListener(_onInputChanged);
    _rtSub = ref.read(realtimeClientProvider).messages.listen((msg) {
      final p = msg.payload;
      if (p is! Map ||
          p['conversation_id']?.toString() != widget.conversationId) {
        return;
      }
      if (p['kind'] == 'dm_notify') {
        _setPeerTyping(false);
        UiSounds.instance.play(UiSound.notify);
        // Gonderen mesaji WebSocket yukunun icinde yolluyor; boylece karsi
        // tarafta ekstra HTTP turu beklemeden aninda gorunuyor.
        final body = p['message'];
        if (body is Map) {
          final map = Map<String, dynamic>.from(body)..['mine'] = false;
          unawaited(_appendIncoming(map));
        } else {
          _loadThread(silent: true);
        }
      } else if (p['kind'] == 'typing') {
        _setPeerTyping(p['active'] != false);
      }
    });
  }

  void _setPeerTyping(bool value) {
    _typingExpire?.cancel();
    if (value) {
      _typingExpire = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _peerTyping = false);
      });
    }
    if (mounted && _peerTyping != value) setState(() => _peerTyping = value);
  }

  void _onInputChanged() {
    final peerId = _peer['id']?.toString() ?? '';
    if (peerId.isEmpty) return;
    final empty = _inputCtrl.text.trim().isEmpty;
    final now = DateTime.now();
    if (!empty &&
        now.difference(_lastTypingSent) > const Duration(milliseconds: 2500)) {
      _lastTypingSent = now;
      ref.read(realtimeClientProvider).send(peerId, {
        'kind': 'typing',
        'conversation_id': widget.conversationId,
        'active': true,
      });
    } else if (empty &&
        now.difference(_lastTypingSent) < const Duration(seconds: 5)) {
      _lastTypingSent = DateTime.fromMillisecondsSinceEpoch(0);
      ref.read(realtimeClientProvider).send(peerId, {
        'kind': 'typing',
        'conversation_id': widget.conversationId,
        'active': false,
      });
    }
  }

  Future<void> _refreshPresence() async {
    final peerId = _peer['id']?.toString() ?? '';
    if (peerId.isEmpty || !mounted) return;
    final online = await ref.read(realtimeClientProvider).presence([peerId]);
    if (mounted && _wsOnline != (online[peerId] == true)) {
      setState(() => _wsOnline = online[peerId] == true);
    }
  }

  @override
  void didChangeMetrics() {
    final view = WidgetsBinding.instance.platformDispatcher.views.firstOrNull;
    final inset = view?.viewInsets.bottom ?? 0;
    if (inset > _lastInset) {
      _scheduleScrollToBottom();
    }
    _lastInset = inset;
  }

  /// Klavye acilirken girdi kutusu ile son mesaj ayni karede hizalansin diye
  /// animasyonsuz kaydirma yapar; yeni mesajda yumusak kaydirma kullanilir.
  void _scheduleScrollToBottom({bool animate = false}) {
    void go() {
      if (!mounted || !_scrollCtrl.hasClients) return;
      final max = _scrollCtrl.position.maxScrollExtent;
      if (_scrollCtrl.offset >= max - 1) return;
      if (animate && !context.reduceMotion) {
        _scrollCtrl.animateTo(
          max,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      } else {
        _scrollCtrl.jumpTo(max);
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => go());
    Future.delayed(const Duration(milliseconds: 90), go);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _presenceTimer?.cancel();
    _typingExpire?.cancel();
    _inputCtrl.removeListener(_onInputChanged);
    _recordTimer?.cancel();
    _noticeTimer?.cancel();
    _rtSub?.cancel();
    _ampSub?.cancel();
    _recorder.dispose();
    _inputFocus.dispose();
    _scrollCtrl.dispose();
    _inputCtrl.dispose();
    _chatCtrl.dispose();
    super.dispose();
  }

  /// Sunucudan gelen sohbet yukunu ekrana uygular. Hem ilk yukleme hem de
  /// gonderim yaniti bu yolu kullanir; boylece gonderimden sonra ikinci bir
  /// istek atilmaz.
  Future<void> _applyThreadPayload({
    required Map<String, dynamic> peer,
    required List<Map<String, dynamic>> rawMsgs,
    bool force = false,
  }) async {
    final sig = rawMsgs
        .map((m) => '${m['id']}:${m['body']}:${m['edited']}')
        .join('|');
    if (force || sig != _lastSig) {
      _lastSig = sig;
      final mapped = <Message>[];
      for (final m in rawMsgs) {
        mapped.add(await _toChatMessage(m, peer));
      }
      await _chatCtrl.setMessages(mapped);
    }
    if (!mounted) return;
    final firstPeer = _peer['id'] == null;
    setState(() {
      _peer = peer;
      _loading = false;
    });
    if (firstPeer) _refreshPresence();
  }

  /// Karsi taraftan WebSocket ile gelen mesaji dogrudan listeye ekler.
  Future<void> _appendIncoming(Map<String, dynamic> raw) async {
    final id = raw['id']?.toString() ?? '';
    if (id.isEmpty) return;
    try {
      final msg = await _toChatMessage(raw, _peer);
      final existing = _chatCtrl.messages.any((m) => m.id == id);
      if (existing) return;
      await _chatCtrl.insertMessage(msg);
      _scheduleScrollToBottom(animate: true);
    } on Object {
      // Cozumlenemeyen yukte tam yenileme yedek yol olarak kalir.
      _loadThread(silent: true);
    }
  }

  Future<void> _loadThread({bool silent = false, bool force = false}) async {
    if (widget.conversationId.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final res = await ref.read(appApiProvider).call('dm_thread', {
        'conversation_id': widget.conversationId,
      });
      if (!mounted || res is! Map) return;
      final peer = res['peer'] is Map
          ? Map<String, dynamic>.from(res['peer'] as Map)
          : const <String, dynamic>{};
      final rawMsgs = res['messages'] is List
          ? (res['messages'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : const <Map<String, dynamic>>[];

      await _applyThreadPayload(peer: peer, rawMsgs: rawMsgs, force: force);
    } on Object catch (e) {
      if (!silent && mounted) {
        setState(() => _loading = false);
        _showSendError(e);
      }
    }
  }

  Future<Message> _toChatMessage(
    Map<String, dynamic> m,
    Map<String, dynamic> peer,
  ) async {
    final id =
        m['id']?.toString() ?? '${DateTime.now().microsecondsSinceEpoch}';
    final mine = m['mine'] == true;
    final authorId = mine ? _myId : (peer['id']?.toString() ?? 'peer');
    final createdAt =
        DateTime.tryParse(m['created_at']?.toString() ?? '')?.toLocal() ??
        DateTime.now();
    final kind = m['kind']?.toString() ?? 'text';
    final mediaId = m['media_id']?.toString() ?? '';
    final replyToId = m['reply_to_id']?.toString();
    final meta = <String, dynamic>{
      'reply_preview': m['reply_preview']?.toString(),
      'edited': m['edited'] == true,
      if (mediaId.isNotEmpty) 'media_id': mediaId,
    };

    if (kind == 'audio' && mediaId.isNotEmpty) {
      final durMs = (m['duration_ms'] as num?)?.toInt() ?? 5000;
      final wfRaw = m['waveform'];
      final wf = wfRaw is List
          ? wfRaw.whereType<num>().map((e) => e.toDouble()).toList()
          : null;
      return Message.audio(
        id: id,
        authorId: authorId,
        createdAt: createdAt,
        replyToMessageId: replyToId,
        source: mediaId,
        duration: Duration(milliseconds: durMs),
        waveform: wf,
        text: m['body']?.toString(),
        metadata: meta,
      );
    }

    if (kind == 'image' && mediaId.isNotEmpty) {
      String url = '';
      try {
        url = await ref.read(mediaUrlProvider(mediaId).future);
      } on Object {
        // Fallback handled in imageMessageBuilder.
      }
      return Message.image(
        id: id,
        authorId: authorId,
        createdAt: createdAt,
        replyToMessageId: replyToId,
        source: url,
        text: m['body']?.toString(),
        metadata: meta,
      );
    }

    return Message.text(
      id: id,
      authorId: authorId,
      createdAt: createdAt,
      replyToMessageId: replyToId,
      text: m['body']?.toString() ?? '',
      metadata: meta,
    );
  }

  void _openGiftPicker() {
    final peerId = _peer['id']?.toString() ?? '';
    if (peerId.isEmpty) return;
    final peerName = _peer['name']?.toString() ?? 'Sohbet';
    showGiftPicker(
      context,
      toUserId: peerId,
      toName: peerName,
      conversationId: widget.conversationId,
      giftContext: 'chat',
      onSent: () {
        _notifyPeer();
        _loadThread(silent: true, force: true);
      },
    );
  }

  void _notifyPeer({Map<String, dynamic>? message}) {
    final peerId = _peer['id']?.toString() ?? '';
    if (peerId.isEmpty) return;
    ref.read(realtimeClientProvider).send(peerId, {
      'kind': 'dm_notify',
      'conversation_id': widget.conversationId,
      'message': ?message,
    });
  }

  void _showChatNotice(String message, {bool moderation = false}) {
    _noticeTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _chatNotice = message;
      _noticeIsModeration = moderation;
    });
    _noticeTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() {
          _chatNotice = null;
          _noticeIsModeration = false;
        });
      }
    });
  }

  void _showSendError(Object error) {
    final moderation =
        error is ApiException &&
        (error.message?.toLowerCase().contains('tehdit') == true ||
            error.message?.toLowerCase().contains('hakaret') == true ||
            error.message?.toLowerCase().contains('uygunsuz') == true);
    _showChatNotice(
      moderation
          ? '*** Mesaj gönderilmedi. Tehdit veya hakaret içeren mesajlar moderasyon ekibine bildirildi.'
          : appErrorText(error),
      moderation: moderation,
    );
  }

  /// Gonderim yanitindaki sohbet yukunu uygular ve ham mesaj listesini
  /// dondurur. Boylece mesaj, ayri bir `dm_thread` istegi beklemeden gorunur.
  Future<List<Map<String, dynamic>>> _applySendResponse(
    Object? res, {
    bool force = false,
  }) async {
    if (res is! Map) return const [];
    final peer = res['peer'] is Map
        ? Map<String, dynamic>.from(res['peer'] as Map)
        : _peer;
    final rawMsgs = res['messages'] is List
        ? (res['messages'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
        : const <Map<String, dynamic>>[];
    if (rawMsgs.isNotEmpty || res['peer'] is Map) {
      await _applyThreadPayload(peer: peer, rawMsgs: rawMsgs, force: force);
    }
    return rawMsgs;
  }

  /// Iyimser eklenen yerel mesaji listeden kaldirir.
  Future<void> _removeLocal(String id) async {
    for (final m in _chatCtrl.messages) {
      if (m.id == id) {
        await _chatCtrl.removeMessage(m, animated: false);
        return;
      }
    }
  }

  /// Sunucuya yazilan mesajin WebSocket yuku. Karsi taraf bunu alinca
  /// mesaji ekstra istek atmadan ekler.
  Map<String, dynamic>? _sentPayload(
    List<Map<String, dynamic>> raw,
    String body,
  ) {
    for (final m in raw.reversed) {
      if (m['mine'] != true) continue;
      if ((m['body']?.toString() ?? '') != body) continue;
      return {
        'id': m['id']?.toString(),
        'body': m['body']?.toString(),
        'kind': m['kind']?.toString() ?? 'text',
        'created_at': m['created_at']?.toString(),
        'reply_to_id': m['reply_to_id']?.toString(),
        'duration_ms': m['duration_ms'],
        'media_id': m['media_id']?.toString(),
      };
    }
    return null;
  }

  Future<void> _sendText(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || widget.conversationId.isEmpty) return;
    final replyId = _replyToId;
    final replyPreview = _replyPreview;
    _inputCtrl.clear();
    if (mounted && replyId != null) {
      setState(() {
        _replyToId = null;
        _replyPreview = null;
      });
    }
    // Iyimser gonderim: mesaj sunucu yanitini beklemeden listede gorunur.
    final tempId = 'local-${DateTime.now().microsecondsSinceEpoch}';
    await _chatCtrl.insertMessage(
      Message.text(
        id: tempId,
        authorId: _myId,
        createdAt: DateTime.now(),
        text: trimmed,
        replyToMessageId: replyId,
        metadata: {'reply_preview': ?replyPreview, 'edited': false},
      ),
    );
    _scheduleScrollToBottom(animate: true);
    try {
      final res = await ref.read(appApiProvider).call('dm_send', {
        'conversation_id': widget.conversationId,
        'body': trimmed,
        'reply_to_id': ?replyId,
      });
      await _removeLocal(tempId);
      final raw = await _applySendResponse(res, force: true);
      _notifyPeer(message: _sentPayload(raw, trimmed));
    } on Object catch (e) {
      await _removeLocal(tempId);
      if (mounted) {
        _showSendError(e);
      }
    }
  }

  Future<void> _pickAndSendImage() async {
    if (_busy || widget.conversationId.isEmpty) return;
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    final raw = await picked.readAsBytes();
    if (raw.isEmpty || !mounted) return;
    final cropped = await PhotoCropScreen.open(context, raw);
    if (cropped == null || !mounted) return;

    final replyId = _replyToId;
    setState(() {
      _busy = true;
      _replyToId = null;
      _replyPreview = null;
    });
    // Fotograf yuklenirken sohbette hemen gorunsun: yerel onizleme eklenir.
    final tempId = 'local-${DateTime.now().microsecondsSinceEpoch}';
    _localImages[tempId] = cropped;
    await _chatCtrl.insertMessage(
      Message.image(
        id: tempId,
        authorId: _myId,
        createdAt: DateTime.now(),
        source: '',
        replyToMessageId: replyId,
        metadata: const {'edited': false},
      ),
    );
    _scheduleScrollToBottom(animate: true);
    try {
      final mediaId = await ref
          .read(mediaUploaderProvider)
          .uploadPhoto(bytes: cropped, mimeType: 'image/png');
      final res = await ref.read(appApiProvider).call('dm_send', {
        'conversation_id': widget.conversationId,
        'kind': 'image',
        'media_id': mediaId,
        'body': '📷 Fotoğraf',
        'reply_to_id': ?replyId,
      });
      await _removeLocal(tempId);
      final raw = await _applySendResponse(res, force: true);
      _notifyPeer(message: _sentPayload(raw, '📷 Fotoğraf'));
    } on Object catch (e) {
      await _removeLocal(tempId);
      if (mounted) {
        _showSendError(e);
      }
    } finally {
      _localImages.remove(tempId);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startRecording() async {
    if (_recording || _busy || widget.conversationId.isEmpty) return;
    final hasPerm = await _recorder.hasPermission();
    if (!hasPerm) {
      if (mounted) {
        _showChatNotice('Sesli mesaj için mikrofon izni gerekli.');
      }
      return;
    }
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    _liveAmps.clear();
    _recordDuration = Duration.zero;
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );
    _ampSub?.cancel();
    _ampSub = _recorder
        .onAmplitudeChanged(const Duration(milliseconds: 90))
        .listen((amp) {
          if (!mounted) return;
          final norm = ((amp.current + 50) / 50).clamp(0.12, 1.0);
          setState(() {
            _liveAmps.add(norm);
            if (_liveAmps.length > 36) _liveAmps.removeAt(0);
          });
        });
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _recordDuration += const Duration(seconds: 1);
      });
    });
    if (mounted) setState(() => _recording = true);
  }

  /// Kayit sirasindaki dalga icin son 22 genligi dondurur. Kayit yeni
  /// basladiysa sifira yakin bir taban cizgisi gosterilir.
  List<double> _recordBars() {
    if (_liveAmps.isEmpty) {
      return const [0.18, 0.3, 0.22, 0.35, 0.25, 0.4, 0.24, 0.33];
    }
    final recent = _liveAmps.length <= 22
        ? _liveAmps
        : _liveAmps.sublist(_liveAmps.length - 22);
    return recent;
  }

  Future<void> _stopRecording({bool send = true}) async {
    _recordTimer?.cancel();
    _ampSub?.cancel();
    final path = await _recorder.stop();
    final durMs = _recordDuration.inMilliseconds < 800
        ? 1000
        : _recordDuration.inMilliseconds;
    final amps = List<double>.from(_liveAmps);
    if (mounted) setState(() => _recording = false);
    if (!send || path == null || path.isEmpty) return;

    final replyId = _replyToId;
    setState(() {
      _busy = true;
      _replyToId = null;
      _replyPreview = null;
    });
    try {
      final bytes = await File(path).readAsBytes();
      if (bytes.isEmpty) return;
      final mediaId = await ref
          .read(mediaUploaderProvider)
          .uploadPhoto(bytes: bytes, mimeType: 'audio/mp4');
      final res = await ref.read(appApiProvider).call('dm_send', {
        'conversation_id': widget.conversationId,
        'kind': 'audio',
        'media_id': mediaId,
        'duration_ms': durMs,
        'waveform': amps.isEmpty ? [0.4, 0.7, 0.5, 0.8, 0.4] : amps,
        'body': '🎤 Sesli mesaj',
        'reply_to_id': ?replyId,
      });
      final raw = await _applySendResponse(res, force: true);
      _notifyPeer(message: _sentPayload(raw, '🎤 Sesli mesaj'));
    } on Object catch (e) {
      if (mounted) {
        _showSendError(e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _startReply(Message msg) {
    final text = switch (msg) {
      TextMessage m => m.text,
      AudioMessage _ => '🎤 Sesli mesaj',
      ImageMessage _ => '📷 Fotoğraf',
      _ => 'Mesaj',
    };
    setState(() {
      _replyToId = msg.id;
      _replyPreview = text;
    });
    _inputFocus.requestFocus();
  }

  void _onLongPressMessage(Message msg) {
    final mine = msg.authorId == _myId;
    showCustomBottomSheet<void>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(LucideIcons.reply),
            title: const Text('Yanıtla'),
            onTap: () {
              Navigator.pop(ctx);
              _startReply(msg);
            },
          ),
          if (msg is TextMessage)
            ListTile(
              leading: const Icon(LucideIcons.copy),
              title: const Text('Kopyala'),
              onTap: () async {
                Navigator.pop(ctx);
                await Clipboard.setData(ClipboardData(text: msg.text));
                if (mounted) {
                  _showChatNotice('Mesaj kopyalandı.');
                }
              },
            ),
          if (mine && msg is TextMessage)
            ListTile(
              leading: const Icon(LucideIcons.pencil),
              title: const Text('Düzenle'),
              onTap: () {
                Navigator.pop(ctx);
                _editMessageDialog(msg);
              },
            ),
          if (mine)
            ListTile(
              leading: const Icon(
                LucideIcons.undo2,
                color: Colors.orangeAccent,
              ),
              title: const Text('Herkesten Geri Çek'),
              onTap: () async {
                Navigator.pop(ctx);
                await _runMessageAction('dm_unsend', {'message_id': msg.id});
              },
            ),
          ListTile(
            leading: const Icon(LucideIcons.trash2, color: Colors.redAccent),
            title: const Text('Benden Sil'),
            onTap: () async {
              Navigator.pop(ctx);
              await _runMessageAction('dm_delete_for_me', {
                'message_id': msg.id,
              });
            },
          ),
        ],
      ),
    );
  }

  Future<void> _editMessageDialog(TextMessage msg) async {
    final editCtrl = TextEditingController(text: msg.text);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mesajı Düzenle'),
        content: TextField(
          controller: editCtrl,
          autofocus: true,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'Yeni mesaj…'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, editCtrl.text.trim()),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    editCtrl.dispose();
    if (updated == null || updated.isEmpty || updated == msg.text) return;
    await _runMessageAction('dm_edit', {'message_id': msg.id, 'body': updated});
  }

  Future<void> _runMessageAction(String fn, Map<String, dynamic> args) async {
    try {
      await ref.read(appApiProvider).call(fn, args);
      _notifyPeer();
      await _loadThread(silent: true, force: true);
    } on Object catch (e) {
      if (mounted) {
        _showSendError(e);
      }
    }
  }

  void _toggleEmoji() {
    if (_emojiOpen) {
      setState(() => _emojiOpen = false);
      _inputFocus.requestFocus();
    } else {
      _inputFocus.unfocus();
      setState(() => _emojiOpen = true);
      _scheduleScrollToBottom();
    }
  }

  Widget _buildEmojiPanel(Color panel, Color lime) {
    final colors = context.colors;
    return SafeArea(
      top: false,
      child: EmojiPicker(
        textEditingController: _inputCtrl,
        config: Config(
          height: 300,
          emojiViewConfig: EmojiViewConfig(
            backgroundColor: panel,
            columns: 8,
            emojiSizeMax: 30,
          ),
          categoryViewConfig: CategoryViewConfig(
            backgroundColor: panel,
            indicatorColor: lime,
            iconColor: colors.textSecondary,
            iconColorSelected: lime,
            backspaceColor: lime,
          ),
          bottomActionBarConfig: BottomActionBarConfig(
            backgroundColor: panel,
            buttonColor: panel,
            buttonIconColor: lime,
          ),
          searchViewConfig: SearchViewConfig(
            backgroundColor: panel,
            buttonIconColor: colors.textSecondary,
            hintText: 'Emoji ara',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bg = colors.background;
    final surface = colors.surface;
    final lime = colors.accent;
    final peerName = _peer['name']?.toString() ?? 'Sohbet';
    final peerHandle = _peer['handle']?.toString() ?? '';
    final peerAvatarId = _peer['avatar_media_id']?.toString() ?? '';
    final peerAvatarUrl = peerAvatarId.isEmpty
        ? null
        : mediaUrlOf(ref, peerAvatarId);

    final baseDark = ChatTheme.dark();
    final theme = baseDark.copyWith(
      colors: baseDark.colors.copyWith(
        surface: bg,
        primary: lime,
        onPrimary: colors.onAccent,
        surfaceContainer: surface,
        surfaceContainerHigh: colors.surfaceElevated,
      ),
      shape: const BorderRadius.all(Radius.circular(AppRadii.media)),
    );

    return PopScope<Object?>(
      canPop: !_emojiOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _emojiOpen) setState(() => _emojiOpen = false);
      },
      child: SocialScaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(LucideIcons.arrowLeft),
            onPressed: () {
              ref.invalidate(appQueryProvider(AppQuery('dm_unread_count')));
              ref.invalidate(appQueryProvider(AppQuery('dm_list')));
              context.go('/messages');
            },
          ),
          titleSpacing: 0,
          title: InkWell(
            onTap: _peer['id'] == null
                ? null
                : () => context.push('/member?u=${_peer['id']}'),
            child: Row(
              children: [
                ProfileAvatar(
                  name: peerName,
                  imageUrl: peerAvatarUrl,
                  size: 36,
                  online: _isPeerOnline,
                  heroTag: _peer['id'] == null ? null : 'avatar-${_peer['id']}',
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        peerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleSmall,
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: _peerTyping
                            ? Row(
                                key: const ValueKey('typing'),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'yazıyor',
                                    style: context.text.labelSmall?.copyWith(
                                      color: lime,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  _TypingDots(color: lime, size: 4),
                                ],
                              )
                            : Row(
                                key: ValueKey(_isPeerOnline),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_isPeerOnline)
                                    Container(
                                      width: 7,
                                      height: 7,
                                      margin: const EdgeInsets.only(right: 5),
                                      decoration: SocialDecoration(
                                        color: colors.success,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  Text(
                                    _isPeerOnline
                                        ? 'Şu an aktif'
                                        : (peerHandle.isEmpty
                                              ? ''
                                              : '@$peerHandle'),
                                    style: context.text.labelSmall?.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        body: _loading
            ? const ShimmerSkeleton(rows: 7)
            : Column(
                children: [
                  if (_chatNotice != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.sm,
                        AppSpacing.xs,
                        AppSpacing.sm,
                        0,
                      ),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: SocialDecoration(
                          color: _noticeIsModeration
                              ? colors.error.withValues(alpha: .1)
                              : colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(AppRadii.control),
                          border: Border.all(
                            color: _noticeIsModeration
                                ? colors.error.withValues(alpha: .4)
                                : colors.divider,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _noticeIsModeration
                                  ? LucideIcons.shield
                                  : LucideIcons.info,
                              size: 17,
                              color: _noticeIsModeration
                                  ? colors.error
                                  : colors.textSecondary,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                _chatNotice!,
                                style: context.text.bodySmall?.copyWith(
                                  color: _noticeIsModeration
                                      ? colors.error
                                      : colors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Expanded(
                    child: Chat(
                      currentUserId: _myId,
                      chatController: _chatCtrl,
                      theme: theme,
                      backgroundColor: bg,
                      resolveUser: (id) async =>
                          User(id: id, name: id == _myId ? 'Sen' : peerName),
                      onMessageSend: _sendText,
                      onMessageLongPress: (
                        _,
                        msg, {
                        required details,
                        required index,
                      }) => _onLongPressMessage(msg),
                      builders: Builders(
                        chatAnimatedListBuilder: (_, itemBuilder) =>
                            ChatAnimatedList(
                              scrollController: _scrollCtrl,
                              itemBuilder: itemBuilder,
                              bottomPadding: 12,
                            ),
                        emptyChatListBuilder: (_) => Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                'assets/ui/stickers/kit_sticker_gg.png',
                                width: 104,
                                height: 96,
                                fit: BoxFit.contain,
                                semanticLabel: 'Sohbet çıkartması',
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Henüz mesaj yok. Merhaba de!',
                                style: context.text.bodyMedium?.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        chatMessageBuilder:
                            (
                              _,
                              msg,
                              index,
                              animation,
                              child, {
                              isRemoved,
                              required isSentByMe,
                              groupStatus,
                            }) => _SwipeTimestampWrapper(
                              time: msg.createdAt,
                              edited: msg.metadata?['edited'] == true,
                              isSentByMe: isSentByMe,
                              onSwipeReply: () => _startReply(msg),
                              child: ChatMessage(
                                message: msg,
                                index: index,
                                animation: animation,
                                isRemoved: isRemoved,
                                groupStatus: groupStatus,
                                child: child,
                              ),
                            ),
                        textMessageBuilder:
                            (
                              _,
                              msg,
                              index, {
                              required isSentByMe,
                              groupStatus,
                            }) {
                              final replyPrev = msg.metadata?['reply_preview']
                                  ?.toString();
                              return SimpleTextMessage(
                                message: msg,
                                index: index,
                                showTime: false,
                                showStatus: false,
                                topWidget:
                                    replyPrev != null && replyPrev.isNotEmpty
                                    ? Container(
                                        margin: const EdgeInsets.only(
                                          bottom: 6,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: SocialDecoration(
                                          color: Colors.black.withValues(
                                            alpha: 0.14,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border(
                                            left: BorderSide(
                                              color: isSentByMe
                                                  ? colors.onAccent
                                                  : lime,
                                              width: 2.5,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          replyPrev,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: isSentByMe
                                                ? colors.onAccent.withValues(
                                                    alpha: 0.8,
                                                  )
                                                : colors.textSecondary,
                                          ),
                                        ),
                                      )
                                    : null,
                              );
                            },
                        audioMessageBuilder:
                            (_, msg, _, {required isSentByMe, groupStatus}) =>
                                VoiceMessageBubble(
                                  mediaId: msg.source,
                                  duration: msg.duration,
                                  isSentByMe: isSentByMe,
                                  waveform: msg.waveform,
                                ),
                        imageMessageBuilder:
                            (_, msg, _, {required isSentByMe, groupStatus}) {
                              final local = _localImages[msg.id];
                              if (local != null) {
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Image.memory(
                                        local,
                                        width: 220,
                                        height: 220,
                                        fit: BoxFit.cover,
                                      ),
                                      const ColoredBox(
                                        color: Color(0x33000000),
                                      ),
                                      SizedBox(
                                        width: 26,
                                        height: 26,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: colors.onStrong,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              return GestureDetector(
                                onTap: msg.source.isEmpty
                                    ? null
                                    : () => showDialog<void>(
                                        context: context,
                                        builder: (_) => Dialog(
                                          backgroundColor: Colors.black,
                                          child: InteractiveViewer(
                                            child: mediaImage(msg.source),
                                          ),
                                        ),
                                      ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: msg.source.isEmpty
                                      ? const SizedBox(
                                          width: 180,
                                          height: 140,
                                          child: Center(
                                            child: Icon(LucideIcons.imageOff),
                                          ),
                                        )
                                      : mediaImage(
                                          msg.source,
                                          width: 220,
                                          height: 220,
                                          fit: BoxFit.cover,
                                        ),
                                ),
                              );
                            },
                        composerBuilder: (_) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOut,
                    alignment: Alignment.bottomLeft,
                    child: _replyPreview == null
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
                              decoration: SocialDecoration(
                                color: colors.accentSoft,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.control,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 3,
                                    height: 34,
                                    decoration: SocialDecoration(
                                      color: colors.accent,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              LucideIcons.reply,
                                              size: 13,
                                              color: colors.accent,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Yanıtlanıyor',
                                              style: context.text.labelSmall
                                                  ?.copyWith(
                                                    color: colors.accent,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: .3,
                                                  ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _replyPreview!,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: context.text.bodySmall
                                              ?.copyWith(
                                                color: colors.textPrimary,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Yanıtı iptal et',
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      LucideIcons.x,
                                      size: 17,
                                      color: colors.textSecondary,
                                    ),
                                    onPressed: () => setState(() {
                                      _replyToId = null;
                                      _replyPreview = null;
                                    }),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    alignment: Alignment.bottomLeft,
                    child: _peerTyping
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 2),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: SocialDecoration(
                                  color: colors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.media,
                                  ),
                                  border: Border.all(color: colors.divider),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '$peerName yazıyor',
                                      style: context.text.labelSmall?.copyWith(
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    _TypingDots(color: lime, size: 5),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                  _buildComposer(surface, lime, bg),
                  if (_emojiOpen) _buildEmojiPanel(surface, lime),
                ],
              ),
      ),
    );
  }

  Future<void> _openAttachmentMenu() async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.image),
              title: const Text('Fotoğraf Gönder'),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndSendImage();
              },
            ),
            ListTile(
              leading: const Icon(LucideIcons.smile),
              title: const Text('Emoji Ekle'),
              onTap: () {
                Navigator.pop(ctx);
                _toggleEmoji();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposer(Color surface, Color lime, Color bg) {
    final colors = context.colors;
    final accentText = colors.onAccent;
    final m = _recordDuration.inMinutes.toString();
    final s = (_recordDuration.inSeconds % 60).toString().padLeft(2, '0');
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: SocialDecoration(
            color: surface.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: _recording ? lime.withValues(alpha: 0.55) : colors.divider,
            ),
          ),
          child: _recording
              ? Row(
                  children: [
                    IconButton(
                      tooltip: 'İptal',
                      onPressed: () => _stopRecording(send: false),
                      icon: Icon(LucideIcons.trash2, color: colors.error),
                    ),
                    RecordingIndicator(color: colors.error),
                    const SizedBox(width: 6),
                    Text(
                      '$m:$s',
                      style: context.text.labelLarge?.copyWith(
                        color: colors.error,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 34,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            for (final (i, amp) in _recordBars().indexed)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 1.5,
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 110),
                                  curve: Curves.easeOut,
                                  width: 3,
                                  height: 5 + amp * 27,
                                  decoration: SocialDecoration(
                                    // Yeni ornekler daha belirgin: kayit
                                    // ilerledikce dalga sönümleniyor gibi
                                    // görünür.
                                    color: lime.withValues(
                                      alpha: 0.35 + 0.65 * (i / 21),
                                    ),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: lime,
                        foregroundColor: accentText,
                        shape: const CircleBorder(),
                        padding: const EdgeInsets.all(10),
                        minimumSize: Size.zero,
                      ),
                      onPressed: () => _stopRecording(send: true),
                      child: const Icon(LucideIcons.send, size: 18),
                    ),
                  ],
                )
              : Row(
                  children: [
                    IconButton(
                      tooltip: 'Ekle',
                      onPressed: _busy ? null : _openAttachmentMenu,
                      icon: const Icon(LucideIcons.plus, size: 24),
                    ),
                    IconButton(
                      tooltip: 'Hediye gönder',
                      onPressed: _peer['id'] == null ? null : _openGiftPicker,
                      icon: Icon(LucideIcons.gift, size: 21, color: lime),
                    ),
                    IconButton(
                      tooltip: 'Emoji',
                      onPressed: _toggleEmoji,
                      icon: const Icon(LucideIcons.smile, size: 22),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        focusNode: _inputFocus,
                        textInputAction: TextInputAction.send,
                        onTap: () {
                          if (_emojiOpen) setState(() => _emojiOpen = false);
                          _scheduleScrollToBottom();
                        },
                        onSubmitted: _sendText,
                        decoration: const InputDecoration(
                          hintText: 'Mesaj yaz…',
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _inputCtrl,
                      builder: (_, val, _) {
                        final hasText = val.text.trim().isNotEmpty;
                        return FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: lime,
                            foregroundColor: accentText,
                            shape: const CircleBorder(),
                            padding: const EdgeInsets.all(10),
                            minimumSize: Size.zero,
                          ),
                          onPressed: _busy
                              ? null
                              : (hasText
                                    ? () => _sendText(_inputCtrl.text)
                                    : _startRecording),
                          child: _busy
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: accentText,
                                  ),
                                )
                              : Icon(
                                  hasText ? LucideIcons.send : LucideIcons.mic,
                                  size: 19,
                                ),
                        );
                      },
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Swipe right reveals timestamp; swipe left triggers reply.
class _SwipeTimestampWrapper extends StatefulWidget {
  const _SwipeTimestampWrapper({
    required this.child,
    required this.time,
    required this.edited,
    required this.isSentByMe,
    required this.onSwipeReply,
  });

  final Widget child;
  final DateTime? time;
  final bool edited;
  final bool isSentByMe;
  final VoidCallback onSwipeReply;

  @override
  State<_SwipeTimestampWrapper> createState() => _SwipeTimestampWrapperState();
}

class _SwipeTimestampWrapperState extends State<_SwipeTimestampWrapper> {
  double _dx = 0;

  String _fmt(DateTime? t) {
    if (t == null) return '';
    final l = t.toLocal();
    final hh = l.hour.toString().padLeft(2, '0');
    final mm = l.minute.toString().padLeft(2, '0');
    return widget.edited ? '$hh:$mm · düzenlendi' : '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final label = _fmt(widget.time);
    final timeProgress = (_dx / 54).clamp(0.0, 1.0);
    final replyProgress = (-_dx / 44).clamp(0.0, 1.0);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: (d) {
        setState(() {
          _dx = (_dx + d.delta.dx).clamp(-68.0, 68.0);
        });
      },
      onHorizontalDragEnd: (_) {
        if (_dx <= -44) {
          HapticFeedback.selectionClick();
          widget.onSwipeReply();
        }
        setState(() => _dx = 0);
      },
      onHorizontalDragCancel: () => setState(() => _dx = 0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (label.isNotEmpty && timeProgress > 0.05)
            Positioned(
              left: 12,
              child: Opacity(
                opacity: timeProgress,
                child: Text(
                  label,
                  style: context.text.labelSmall?.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
            ),
          if (replyProgress > 0.05)
            Positioned(
              right: 12,
              child: Opacity(
                opacity: replyProgress,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: SocialDecoration(
                    color: context.colors.accent.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.reply,
                    size: 16,
                    color: context.colors.accent,
                  ),
                ),
              ),
            ),
          AnimatedContainer(
            duration: _dx == 0
                ? const Duration(milliseconds: 180)
                : Duration.zero,
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(_dx, 0, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

/// Üç noktalı "yazıyor" animasyonu.
class _TypingDots extends StatefulWidget {
  const _TypingDots({required this.color, this.size = 5});

  final Color color;
  final double size;

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: EdgeInsets.only(right: i == 2 ? 0 : widget.size * .55),
              child: Transform.translate(
                offset: Offset(0, -widget.size * _bounce(_c.value - i * .16)),
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: SocialDecoration(
                    color: widget.color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  double _bounce(double t) {
    final x = (t % 1 + 1) % 1;
    return x < .4 ? (1 - (x / .2 - 1).abs()).clamp(0.0, 1.0) : 0;
  }
}
