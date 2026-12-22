import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app_router.dart';

/// `websachat://app/...` bağlantılarını uygulama içi rotalara çevirir.
///
/// Android tarafı (MainActivity) bağlantıyı `websachat/deeplink` kanalıyla
/// iletir; uygulama kapalıyken gelen bağlantı `initial` çağrısıyla alınır.
class DeepLinkHost extends ConsumerStatefulWidget {
  const DeepLinkHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<DeepLinkHost> createState() => _DeepLinkHostState();
}

class _DeepLinkHostState extends ConsumerState<DeepLinkHost> {
  static const _channel = MethodChannel('websachat/deeplink');

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'link' && call.arguments is String) {
        _open(call.arguments as String);
      }
      return null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        final initial = await _channel.invokeMethod<String>('initial');
        if (initial != null) _open(initial);
      } on PlatformException {
        // Kanal yoksa (ör. masaüstü) bağlantı beklenmiyor.
      } on MissingPluginException {
        // Test ve masaüstü çalıştırmalarında kanal bulunmaz.
      }
    });
  }

  static const _hosts = {'websachat.com', 'www.websachat.com'};

  void _open(String raw) {
    final uri = Uri.tryParse(raw);
    if (uri == null) return;
    final router = ref.read(routerProvider);
    final isWeb =
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        _hosts.contains(uri.host.toLowerCase());
    if (isWeb || uri.scheme == 'websachat') {
      final seg = uri.pathSegments.where((e) => e.isNotEmpty).toList();
      // https://websachat.com/p/<id> -> gönderi, /u/<id> -> profil.
      if (seg.length >= 2 && seg.first == 'p') {
        router.push('/post?id=${Uri.encodeQueryComponent(seg[1])}');
        return;
      }
      if (seg.length >= 2 && (seg.first == 'u' || seg.first == 'profile')) {
        router.push('/member?u=${Uri.encodeQueryComponent(seg[1])}');
        return;
      }
      // Eski biçim: websachat.com/?p=<id>
      final legacy = uri.queryParameters['p'];
      if (legacy != null && legacy.isNotEmpty) {
        router.push('/post?id=${Uri.encodeQueryComponent(legacy)}');
        return;
      }
    }
    if (uri.scheme != 'websachat') return;
    final path = uri.path.isEmpty ? '/' : uri.path;
    if (path == '/') return;
    final target = uri.hasQuery ? '$path?${uri.query}' : path;
    router.go(target);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
