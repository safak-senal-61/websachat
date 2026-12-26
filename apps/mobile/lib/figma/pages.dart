import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../core/app/app_api.dart';
import '../core/config/api_config.dart';
import '../core/auth/session_controller.dart';
import '../core/media/media_image.dart';
import '../core/network/api_client.dart';
import '../core/network/http_client.dart';
import '../core/motion/motion_system.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../core/widgets/appearance_sheet.dart';
import '../core/widgets/double_tap_like.dart';
import '../core/widgets/gift_item.dart';
import '../core/widgets/animated_icon_button.dart';
import '../core/widgets/app_text_field.dart';
import '../core/widgets/inline_notice.dart';
import '../core/widgets/message_bubble.dart';
import '../core/widgets/notification_item.dart';
import '../core/widgets/pressable.dart';
import '../core/widgets/premium_button.dart';
import '../core/widgets/primary_button.dart';
import '../core/widgets/profile_avatar.dart';
import '../core/widgets/shimmer_skeleton.dart';
import '../core/widgets/state_views.dart';
import '../core/widgets/wordmark.dart';
import '../features/calls/data/call_engine.dart';
import '../features/calls/data/call_invites.dart';
import '../features/calls/domain/call_mode.dart';
import '../features/calls/presentation/call_controller.dart';
import '../features/calls/presentation/call_failure_text.dart';
import '../features/games/game_controller.dart';
import '../features/games/party_game_sheet.dart';
import '../features/onboarding/presentation/onboarding_keys.dart';
import '../features/realtime/realtime_client.dart';
import '../features/social/data/media_uploader.dart';
import '../features/social/presentation/photo_crop_screen.dart';
import 'figma_node.dart';
import 'figma_screen.dart';
import 'figma_view.dart';
import '../core/widgets/badges.dart';

part 'screens_auth.dart';
part 'screens_discover_native.dart';
part 'screens_live_native.dart';
part 'screens_feed_native.dart';
part 'screens_account_native.dart';
part 'screens_discover.dart';
part 'screens_rooms.dart';
part 'screens_social.dart';
part 'screens_account.dart';

const _lime = Color(0xFFD8FF76);
const _surface = Color(0xFF211E2D);
const _share = 'https://websachat.com';

/// Paylaşım bağlantıları websachat.com üzerinden açılır: `/p/<id>` gönderi,
/// `/u/<id>` profil. Uygulama yüklüyse Android bağlantıyı doğrudan açar.
String _postLink(String id) => '$_share/p/$id';
String _profileLink(String id) => '$_share/u/$id';

String _imageMimeType(XFile file) {
  final type = file.mimeType?.trim().toLowerCase();
  if (type != null && type.startsWith('image/')) return type;
  final name = file.name.toLowerCase();
  if (name.endsWith('.png')) return 'image/png';
  if (name.endsWith('.webp')) return 'image/webp';
  if (name.endsWith('.heic') || name.endsWith('.heif')) return 'image/heic';
  if (name.endsWith('.avif')) return 'image/avif';
  return 'image/jpeg';
}

/// Collects the interaction points of one screen.
class _H {
  final names = <String, VoidCallback>{};
  final labels = <String, VoidCallback>{};
  final ids = <String, VoidCallback>{};
  final inputs = <String, FigmaInput>{};
  final inputsById = <String, FigmaInput>{};
  final overrides = <String, String>{};
  final textById = <String, String>{};
  final lists = <String, List<FigmaList>>{};
  final hide = <String>{};
  final dim = <String>{};
  final restyle = <String, bool>{};
  final replace = <String, Widget Function(FigmaNode)>{};

  void list(String id, FigmaList list) => (lists[id] ??= []).add(list);

  FigmaHooks build() => FigmaHooks(
    onName: names,
    onLabel: labels,
    onId: ids,
    inputs: inputs,
    inputsById: inputsById,
    textOverrides: overrides,
    textById: textById,
    lists: lists,
    hideIds: hide,
    dimIds: dim,
    restyle: restyle,
    replace: replace,
  );
}

/// One page of the design (`assets/figma/<asset>.json`) wired to the app.
class DesignPage extends ConsumerStatefulWidget {
  const DesignPage(
    this.asset, {
    this.params = const {},
    this.showBottomBar = true,
    super.key,
  });

  final String asset;

  /// Query parameters of the route (room id, user id, ...).
  final Map<String, String> params;

  /// Shell tabs draw the floating navigation instead of the design bar.
  final bool showBottomBar;

  @override
  ConsumerState<DesignPage> createState() => _DesignPageState();
}

class _DesignPageState extends ConsumerState<DesignPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _search = TextEditingController();
  final _compose = TextEditingController();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _chat = TextEditingController();
  final _bio = TextEditingController();
  final _interestsText = TextEditingController();
  final _details = TextEditingController();
  final _photoPicker = ImagePicker();

  bool _busy = false;
  bool _postMediaBusy = false;
  int _registerStep = 0;
  String? _postMediaId;
  String _postFit = 'cover';
  String? _error;
  String? _notice;
  Timer? _poll;
  Timer? _debounce;
  String _query = '';
  bool _leaving = false;
  bool _roleSyncing = false;
  bool _prefilled = false;
  bool _discoverSearchOpen = false;
  bool _recordingVoice = false;
  AudioRecorder? _voiceRecorder;
  AudioPlayer? _voicePlayer;
  int _lastCount = 0;

  // Selections.
  final _picked = <String>{};
  String _roomFilter = 'Senin için';
  String _discoverFilter = 'SANA ÖZEL';
  String _liveFilter = 'Önerilen';
  String _feedMode = 'foryou';
  String _msgTab = 'Tümü';
  String _notifTab = 'Tümü';
  String _friendTab = 'Arkadaşlar';
  String _profileTab = 'Gönderiler';
  String _giftFilter = 'Popüler';
  String _category = 'Sohbet';
  int _capacity = 8;
  bool _public = true;
  bool _chatOpen = true;
  bool _micPref = true;
  bool _camPref = true;
  String _gift = 'gul';
  int _qty = 1;
  String _reportKind = 'Kullanıcı';
  String _reportReason = 'Taciz veya rahatsız etme';
  final _extra = <String, FigmaNode>{};

  String get _asset => widget.asset;
  Map<String, String> get _params => widget.params;

  @override
  void initState() {
    super.initState();
    _search.addListener(_onSearch);
    final every = switch (_asset) {
      's07' || 's09' || 's10' || 's12' || 's20' => 3,
      's19' || 's24' => 6,
      's05' || 's06' || 's11' || 's27' => 10,
      's16' || 's18' || 's25' => 20,
      _ => 0,
    };
    if (every > 0) {
      _poll = Timer.periodic(Duration(seconds: every), (_) {
        if (!mounted) return;
        if (ModalRoute.of(context)?.isCurrent != true) return;
        ref.invalidate(appQueryProvider);
      });
    }
    for (final id in _extraScreens) {
      FigmaNode.load(id).then((node) {
        if (mounted) setState(() => _extra[id] = node);
      });
    }
  }

  Set<String> get _extraScreens => switch (_asset) {
    's25' => {'s16'},
    _ => const {},
  };

  @override
  void dispose() {
    _poll?.cancel();
    _debounce?.cancel();
    _voiceRecorder?.dispose();
    _voicePlayer?.dispose();
    for (final c in [
      _email,
      _password,
      _name,
      _username,
      _search,
      _compose,
      _title,
      _desc,
      _chat,
      _bio,
      _interestsText,
      _details,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _onSearch() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted && _query != _search.text.trim()) {
        setState(() => _query = _search.text.trim());
      }
    });
  }

  // ---- helpers -----------------------------------------------------------

  void _set(VoidCallback f) => setState(f);

  AppApi get _api => ref.read(appApiProvider);

  void _showNotice(Object error) {
    final text = error is String ? error : appErrorText(error);
    if (!mounted || _notice == text) return;
    setState(() => _notice = text);
  }

  void _push(String path) {
    // Member profiles live inside a tab branch. From a page that sits above the
    // tabs (post detail, rooms, ...) pushing that branch route would only
    // change the hidden tab underneath, so use the stand-alone route instead.
    final outsideTabs = StatefulNavigationShell.maybeOf(context) == null;
    final isMember =
        path.startsWith('/profile?u=') || path.startsWith('/user?u=');
    if (outsideTabs && isMember) {
      context.push('/member${path.substring(path.indexOf('?'))}');
      return;
    }
    context.push(path);
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/discover');
    }
  }

  void _soon(String what) => _showNotice('$what yakında.');

  bool _loadingNow = false;

  dynamic _q(String fn, [Map<String, dynamic> args = const {}]) {
    final query = AppQuery(fn, args);
    final result = ref.watch(appQueryProvider(query));
    final error = result.error;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showNotice(error);
      });
    }
    final value = result.value ?? cachedQueryResult(query);
    if (value == null && result.isLoading) _loadingNow = true;
    return value;
  }

  Map<String, dynamic> _qm(String fn, [Map<String, dynamic> args = const {}]) {
    final v = _q(fn, args);
    return v is Map<String, dynamic> ? v : const {};
  }

  List<dynamic> _ql(String fn, [Map<String, dynamic> args = const {}]) {
    final v = _q(fn, args);
    return v is List ? v : const [];
  }

  /// Runs a write call, refreshes every cached read and reports failures.
  Future<dynamic> _act(
    String fn, [
    Map<String, dynamic> args = const {},
  ]) async {
    if (mounted) setState(() => _notice = null);
    try {
      final result = await _api.call(fn, args);
      ref.invalidate(appQueryProvider);
      return result ?? true;
    } on Object catch (e) {
      _showNotice(e);
      return null;
    }
  }

  Map<String, dynamic> _asMap(Object? v) =>
      v is Map<String, dynamic> ? v : const {};

  List<dynamic> _asList(Object? v) => v is List ? v : const [];

  String _s(Object? v, [String fallback = '']) =>
      v == null ? fallback : v.toString();

  String _first(String name) {
    final t = name.trim();
    return t.isEmpty ? '' : t.split(' ').first;
  }

  String _handle(Map<String, dynamic> p) => '@${_s(p['handle'])}';

  String? _mediaUrl(String? id) {
    final mediaId = id?.trim() ?? '';
    if (mediaId.isEmpty) return null;
    return mediaUrlOf(ref, mediaId);
  }

  String _ago(Object? iso) {
    final at = DateTime.tryParse(_s(iso))?.toLocal();
    if (at == null) return '';
    final d = DateTime.now().difference(at);
    if (d.inMinutes < 1) return 'şimdi';
    if (d.inMinutes < 60) return '${d.inMinutes} dk önce';
    if (d.inHours < 24) return '${d.inHours} sa önce';
    if (d.inHours < 48) return 'Dün';
    return '${at.day}.${at.month.toString().padLeft(2, '0')}';
  }

  String _clock(Object? iso) {
    final at = DateTime.tryParse(_s(iso))?.toLocal();
    if (at == null) return '';
    return '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
  }

  String _coins(num n) {
    final s = n.round().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }

  String _level(num n) => n.round().toString().padLeft(2, '0');

  /// Chip row items: the selected label uses the first template.
  List<FigmaItem> _chips(
    List<String> labels,
    String selected,
    void Function(String) onSelect, {
    String Function(String)? text,
  }) => [
    for (final l in labels)
      FigmaItem(
        texts: [text == null ? l : text(l)],
        variant: l == selected ? 0 : 1,
        onTap: () => onSelect(l),
      ),
  ];

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }

  Future<void> _signIn() async {
    if (_busy) return;
    _notice = null;
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'E-posta ve parola gerekli.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .signIn(_email.text, _password.text);
      await _completeOnboarding();
      if (mounted) context.go('/discover');
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Object {
      if (mounted) setState(() => _error = 'Giriş yapılamadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _normalizedHandle(String raw) {
    final value = raw.trim();
    return (value.startsWith('@') ? value.substring(1) : value).toLowerCase();
  }

  bool _validHandle(String handle) =>
      RegExp(r'^[a-z0-9_]{3,30}$').hasMatch(handle);

  Future<bool> _handleAvailable(String handle) async {
    final response = await ref
        .read(httpClientProvider)
        .get(
          ApiConfig.api('/v1/profiles/${Uri.encodeComponent(handle)}'),
          headers: const {'accept': 'application/json'},
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode == 404) return true;
    if (response.statusCode == 200) return false;
    throw ApiException(
      response.statusCode,
      'handle_check',
      'Kullanıcı adı kontrol edilemedi.',
    );
  }

  Future<void> _signUp() async {
    if (_busy) return;
    _notice = null;
    if (_registerStep == 0) {
      await _advanceRegistration();
      return;
    }
    await _createAccount();
  }

  Future<void> _advanceRegistration() async {
    final handle = _normalizedHandle(_username.text);
    if (!_validHandle(handle)) {
      _set(
        () => _error =
            'Kullanıcı adı 3-30 karakter; harf, rakam ve alt çizgi içerebilir.',
      );
      return;
    }
    _set(() {
      _busy = true;
      _error = null;
    });
    try {
      final available = await _handleAvailable(handle);
      if (!mounted) return;
      if (!available) {
        _set(() {
          _busy = false;
          _error = 'Bu kullanıcı adı alınmış.';
        });
        return;
      }
      _username.text = '@$handle';
      _set(() {
        _registerStep = 1;
        _busy = false;
        _error = null;
      });
    } on Object catch (e) {
      if (!mounted) return;
      _set(() {
        _busy = false;
        _error = e is ApiException
            ? e.message
            : 'Kullanıcı adı kontrol edilemedi. Bağlantını kontrol et.';
      });
    }
  }

  Future<void> _createAccount() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    final handle = _normalizedHandle(_username.text);
    if (name.isEmpty) {
      _set(() => _error = 'Adını gir.');
      return;
    }
    if (name.length > 80) {
      _set(() => _error = 'Ad en fazla 80 karakter olabilir.');
      return;
    }
    if (!email.contains('@')) {
      _set(() => _error = 'Geçerli bir e-posta adresi gir.');
      return;
    }
    if (password.length < 8) {
      _set(() => _error = 'Parola en az 8 karakter olmalı.');
      return;
    }
    if (!_validHandle(handle)) {
      _set(() {
        _registerStep = 0;
        _error = 'Kullanıcı adını yeniden kontrol et.';
      });
      return;
    }
    _set(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .signUp(email, password);
      if (mounted) {
        context.go(
          '/signup-code?email=${Uri.encodeQueryComponent(email)}'
          '&name=${Uri.encodeQueryComponent(name)}'
          '&handle=${Uri.encodeQueryComponent(handle)}',
        );
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Object {
      if (mounted) setState(() => _error = 'Kayıt oluşturulamadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _completeOnboarding() async {
    await ref
        .read(sharedPreferencesProvider)
        .setBool(onboardingCompleteKey, true);
  }

  Future<void> _signOut() async {
    await ref.read(sessionControllerProvider.notifier).signOut();
    if (mounted) context.go('/login');
  }

  // ---- per-screen wiring -------------------------------------------------

  Map<String, VoidCallback> get _tabs => {
    'Keşfet': () => context.go('/discover'),
    'Odalar': () => context.go('/discover/rooms'),
    'Akış': () => context.go('/feed'),
    'Mesajlar': () => context.go('/messages'),
    'Profil': () => context.go('/profile'),
  };

  bool get _isTab =>
      const {'s05', 's06', 's11', 's16', 's19', 's25'}.contains(_asset);

  FigmaHooks _hooks() {
    final h = _H();
    h.names.addAll({
      'back': _back,
      'bell': () => _push('/notifications'),
      'search': () =>
          _asset == 's19' ? _push('/friends') : context.go('/discover/rooms'),
      'gear': () => _push('/settings'),
      'share': () {
        final postId = _params['id'];
        final userId = _params['u'];
        if (_asset == 's18' && postId != null && postId.isNotEmpty) {
          _copy(_postLink(postId));
        } else if (_asset == 's25' && userId != null && userId.isNotEmpty) {
          _copy(_profileLink(userId));
        } else {
          _copy(_share);
        }
      },
    });
    h.overrides.addAll(const {
      'YANKI’YA HOŞ GELDİN': 'WEBSACHAT’E HOŞ GELDİN',
      'Yankı’ya katıl': 'Websachat’e katıl',
      'İlk yankını bırak.': 'İlk paylaşımını yap.',
      'YANKI ÜZERİNDEN': 'WEBSACHAT ÜZERİNDEN',
      'Yankı’da nelere izin verildiğini öğren.':
          'Websachat’te nelere izin verildiğini öğren.',
    });
    switch (_asset) {
      case 's01' || 's02' || 's03':
        _wireAuth(h);
      case 's04':
        _wireInterests(h);
      case 's05':
        _wireDiscover(h);
      case 's06':
        _wireRooms(h);
      case 's07':
        _wireRoomView(h);
      case 's08':
        _wireRoomNew(h);
      case 's09':
        _wireRoomManage(h);
      case 's10':
        _wireRoomLevel(h);
      case 's11':
        _wireLive(h);
      case 's12':
        _wireLiveWatch(h);
      case 's13':
        _wireLiveNew(h);
      case 's14':
        _wireShorts(h);
      case 's15':
        _wireGifts(h);
      case 's16':
        _wireFeed(h);
      case 's17':
        _wirePostNew(h);
      case 's18':
        _wirePost(h);
      case 's19':
        _wireMessages(h);
      case 's20':
        _wireChat(h);
      case 's21' || 's22' || 's23':
        _wireCallPages(h);
      case 's24':
        _wireNotifications(h);
      case 's25':
        _wireProfile(h);
      case 's26':
        _wireProfileEdit(h);
      case 's27':
        _wireFriends(h);
      case 's28':
        _wireWallet(h);
      case 's29':
        _wireSettings(h);
      case 's30':
        _wireSafety(h);
    }
    if (_isTab) h.names.addAll(_tabs);
    return h.build();
  }

  Widget? _footer() {
    final a = _asset;
    if (a == 's02') return _busy ? _spinner() : null;
    if (a == 's03') {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          children: [
            if (_busy) _spinner(),
            TextButton(
              onPressed: _busy ? null : () => context.go('/login'),
              child: const Text(
                'Zaten hesabın var mı? Giriş yap',
                style: TextStyle(color: _lime),
              ),
            ),
          ],
        ),
      );
    }
    if (a == 's17' && _postMediaId != null) return _postMediaFooter();
    if (_busy) return _spinner();
    return null;
  }

  Widget _spinner() => const Padding(
    padding: EdgeInsets.all(16),
    child: Center(
      child: SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2, color: _lime),
      ),
    ),
  );

  Object? get _stick => switch (_asset) {
    's20' || 's07' || 's12' => _lastCount,
    _ => null,
  };

  Widget _withSkeleton(Widget screen, bool loading) {
    final top = MediaQuery.paddingOf(context).top + 58;
    return Stack(
      children: [
        screen,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          top: top,
          child: IgnorePointer(
            ignoring: !loading,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: loading
                  ? const ShimmerSkeleton(key: ValueKey('skeleton'))
                  : const SizedBox.shrink(key: ValueKey('content')),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isAuthEditorial) return _authEditorial(context);
    if (_isDiscoverEditorial) return _discoverEditorial(context);
    if (_isLiveEditorial) return _liveEditorial(context);
    if (_isFeedEditorial) return _feedEditorial(context);
    if (_isAccountEditorial) return _accountEditorial(context);
    ref.watch(callControllerProvider);
    final message = _error ?? _notice;
    _loadingNow = false;
    final hooks = _hooks();
    final skeleton = _loadingNow;
    final screen = FigmaScreen(
      _asset,
      hooks: hooks,
      footer: _footer(),
      notice: message == null ? null : InlineNotice(message: message),
      showBottomBar: widget.showBottomBar,
      showBrand: _asset == 's29',
      stickKey: _stick,
    );
    if (_asset == 's07' || _asset == 's12') {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _leaveRoomUi();
        },
        child: _withSkeleton(screen, skeleton),
      );
    }
    return _withSkeleton(screen, skeleton);
  }
}
