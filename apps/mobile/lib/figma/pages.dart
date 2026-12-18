import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/auth/session_controller.dart';
import '../features/calls/domain/call_mode.dart';
import '../features/calls/presentation/call_controller.dart';
import '../features/calls/presentation/call_failure_text.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../core/theme/theme_controller.dart';
import 'figma_screen.dart';
import 'figma_view.dart';

const _lime = Color(0xFFD8FF76);
const _pink = Color(0xFFFF8DBA);

/// One page of the design (`assets/figma/<asset>.json`) wired to the app.
class DesignPage extends ConsumerStatefulWidget {
  const DesignPage(this.asset, {super.key});

  final String asset;

  @override
  ConsumerState<DesignPage> createState() => _DesignPageState();
}

class _DesignPageState extends ConsumerState<DesignPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _username = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  // ---- helpers -----------------------------------------------------------

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _push(String path) => context.push(path);

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/discover');
    }
  }

  void _soon(String what) => _snack('$what yakında.');

  Future<void> _open(CallMode mode) async {
    if (_busy) return;
    if (ref.read(sessionControllerProvider) == null) {
      _snack('Önce giriş yapmalısın.');
      context.go('/login');
      return;
    }
    setState(() => _busy = true);
    _snack('Bağlanıyor…');
    final controller = ref.read(callControllerProvider.notifier)..reset();
    await controller.host(mode);
    if (!mounted) return;
    setState(() => _busy = false);
    final state = ref.read(callControllerProvider);
    if (state.phase == CallPhase.active) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      context.go('/room');
    } else {
      _snack(failureText(state.failure) ?? 'Bağlantı kurulamadı.');
    }
  }

  Future<void> _signIn() async {
    if (_busy) return;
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

  Future<void> _signUp() async {
    if (_busy) return;
    final email = _email.text.trim();
    final password = _password.text;
    if (!email.contains('@')) {
      setState(() => _error = 'Geçerli bir e-posta adresi gir.');
      return;
    }
    if (password.length < 8) {
      setState(() => _error = 'Parola en az 8 karakter olmalı.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .signUp(email, password);
      await _completeOnboarding();
      if (mounted) context.go('/interests');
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
    'Odalar': () => context.go('/rooms'),
    'Akış': () => context.go('/feed'),
    'Mesajlar': () => context.go('/messages'),
    'Profil': () => context.go('/profile'),
  };

  FigmaHooks _hooks() {
    final names = <String, VoidCallback>{
      'back': _back,
      'bell': () => _push('/notifications'),
      'search': () => widget.asset == 's19' ? _push('/friends') : _push('/rooms'),
      'gear': () => _push('/settings'),
      'share': () async {
        await Clipboard.setData(
          const ClipboardData(text: 'https://safak-senal-61.github.io/websachat/'),
        );
        _snack('Bağlantı kopyalandı.');
      },
    };
    final labels = <String, VoidCallback>{};
    final inputs = <String, FigmaInput>{};
    final overrides = <String, String>{};
    final ids = <String, VoidCallback>{};

    switch (widget.asset) {
      case 's01':
        names['Ana eylem'] = () async {
          await _completeOnboarding();
          if (mounted) context.go('/register');
        };
        labels['Zaten bir hesabın var mı?*'] = () async {
          await _completeOnboarding();
          if (mounted) context.go('/login');
        };
      case 's02':
        names['back'] = () => context.go('/onboarding');
        names['Ana eylem'] = _signIn;
        inputs['ornek@eposta.com'] = FigmaInput(
          _email,
          keyboard: TextInputType.emailAddress,
        );
        inputs['••••••••'] = FigmaInput(
          _password,
          obscure: true,
          onSubmit: _signIn,
        );
        labels['Şifremi unuttum'] = () => _push('/forgot-password');
        labels['Google ile devam et'] = () => _soon('Google ile giriş');
        labels['Telefon numarasıyla giriş'] = () => _soon('Telefonla giriş');
      case 's03':
        names['back'] = () => context.go('/login');
        names['Ana eylem'] = _signUp;
        inputs['Adın ve soyadın'] = FigmaInput(_name);
        inputs['@kullaniciadi'] = FigmaInput(_username);
        inputs['ornek@eposta.com'] = FigmaInput(
          _email,
          keyboard: TextInputType.emailAddress,
        );
        inputs['En az 8 karakter'] = FigmaInput(
          _password,
          obscure: true,
          onSubmit: _signUp,
        );
      case 's04':
        names['back'] = () => context.go('/register');
        names['Ana eylem'] = () => context.go('/discover');
      case 's05':
        labels['Gece Frekansı|*'] = () => _push('/room-view');
        labels['Stüdyo Gece*'] = () => _push('/live-watch');
        labels['Şehrin sesi*'] = () => _push('/shorts');
        labels['Şu an yayında|Tümünü gör'] = () => context.go('/live');
      case 's06':
        names['plus'] = () => _push('/room-new');
        labels['Oda kur'] = () => _push('/room-new');
        labels['Oda veya konu ara'] = () => _push('/calls');
        labels['Oyun Molası*'] = () => _push('/room-view');
        labels['Sabaha Karşı*'] = () => _push('/room-view');
      case 's07':
        names['Odadan ayrıl'] = _back;
        names['more'] = () => _push('/room-manage');
        names['gift'] = () => _push('/gifts');
        labels['SEVİYE 07*'] = () => _push('/room-level');
      case 's08':
        names['Ana eylem'] = () => _open(CallMode.voice);
      case 's09':
        labels['Odayı kapat'] = _back;
        labels['Duru Yılmaz*'] = () => _push('/room-level');
      case 's10':
        names['Ana eylem'] = _back;
      case 's11':
        names['plus'] = () => _push('/live-new');
        labels['Yayın başlat'] = () => _push('/live-new');
        labels['Aras|*'] = () => _push('/live-watch');
        labels['Ece|*'] = () => _push('/live-watch');
        labels['CANLI*'] = () => _push('/live-watch');
      case 's12':
        names['gift'] = () => _push('/gifts');
      case 's13':
        names['Ana eylem'] = () => _open(CallMode.broadcast);
      case 's15':
        names['Ana eylem'] = () {
          _snack('Hediye gönderildi.');
          _back();
        };
      case 's16':
        names['plus'] = () => _push('/post-new');
        labels['Duru Yılmaz*'] = () => _push('/post');
        labels['Ece Kaya*'] = () => _push('/post');
      case 's17':
        names['Ana eylem'] = () {
          _snack('Gönderin paylaşıldı.');
          _back();
        };
      case 's19':
        labels['Aras Demir|Bu akşam*'] = () => _push('/chat');
        labels['Ece Kaya*'] = () => _push('/chat');
        labels['Deniz Aydın*'] = () => _push('/chat');
        labels['Aras Demir|Giden*'] = () => _push('/call-voice');
      case 's20':
        names['phone'] = () => _open(CallMode.voice);
        names['video'] = () => _open(CallMode.video);
        labels['Gece Frekansı*'] = () => _push('/room-view');
      case 's21':
        names['leave'] = _back;
        names['Yanıtla'] = () => context.pushReplacement('/call-voice');
      case 's22':
        names['Aramayı bitir'] = _back;
        names['video'] = () => context.pushReplacement('/call-video');
      case 's23':
        names['Aramayı bitir'] = _back;
      case 's24':
        labels['Aras Demir gönderini*'] = () => _push('/post');
        labels['Gece Frekansı*'] = () => _push('/room-level');
        labels['Ece Kaya seni*'] = () => _push('/friends');
        labels['Deniz Aydın odana*'] = () => _push('/room-manage');
      case 's25':
        labels['Profili düzenle'] = () => _push('/profile-edit');
        labels['Paylaş'] = () async {
          await Clipboard.setData(
            const ClipboardData(text: 'https://safak-senal-61.github.io/websachat/'),
          );
          _snack('Bağlantı kopyalandı.');
        };
        labels['Gece Frekansı|Odan*'] = () => _push('/room-manage');
        labels['Duru Yılmaz|@duru|SV. 12'] = () => _push('/room-level');
      case 's26':
        names['Ana eylem'] = () {
          _snack('Değişiklikler kaydedildi.');
          _back();
        };
      case 's27':
        labels['Aras Demir*'] = () => _push('/chat');
        labels['Ece Kaya*'] = () => _push('/chat');
        labels['Davet bağlantısını paylaş'] = () async {
          await Clipboard.setData(
            const ClipboardData(text: 'https://safak-senal-61.github.io/websachat/'),
          );
          _snack('Davet bağlantısı kopyalandı.');
        };
      case 's28':
        names['Ana eylem'] = () => _soon('Jeton satın alma');
        labels['200 jeton*'] = () => _soon('Jeton satın alma');
        labels['600 jeton*'] = () => _soon('Jeton satın alma');
        labels['1.500 jeton*'] = () => _soon('Jeton satın alma');
      case 's29':
        labels['Profil bilgileri*'] = () => _push('/profile-edit');
        labels['Gizlilik ve güvenlik*'] = () => _push('/safety');
        labels['Bildirimler|*'] = () => _push('/notifications');
        labels['Yardım merkezi*'] = () => _push('/safety');
        labels['Dil*'] = () => _snack('Şu anda yalnızca Türkçe var.');
        labels['Görünüm*'] = () => _snack('Koyu tema kullanılıyor.');
      case 's30':
        names['Ana eylem'] = () {
          _snack('Şikâyetin alındı.');
          _back();
        };
    }

    if (_isTab) names.addAll(_tabs);
    return FigmaHooks(
      onName: names,
      onLabel: labels,
      onId: ids,
      inputs: inputs,
      textOverrides: overrides,
    );
  }

  bool get _isTab => const {'s05', 's06', 's11', 's16', 's19', 's25'}
      .contains(widget.asset);

  Widget? _footer() {
    final a = widget.asset;
    if (a == 's02' || a == 's03') {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _pink, fontSize: 13),
                ),
              ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2, color: _lime),
                ),
              ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => context.go(a == 's02' ? '/register' : '/login'),
              child: Text(
                a == 's02' ? 'Hesabın yok mu? Kayıt ol' : 'Zaten hesabın var mı? Giriş yap',
                style: const TextStyle(color: _lime),
              ),
            ),
          ],
        ),
      );
    }
    if (a == 's29') {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: TextButton(
          onPressed: _signOut,
          child: const Text('Çıkış yap', style: TextStyle(color: _pink)),
        ),
      );
    }
    if (a == 's08' || a == 's13') {
      if (_busy) {
        return const Padding(
          padding: EdgeInsets.all(16),
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2, color: _lime),
            ),
          ),
        );
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(callControllerProvider);
    return FigmaScreen(widget.asset, hooks: _hooks(), footer: _footer());
  }
}
