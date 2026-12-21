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

  void _open(String raw) {
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.scheme != 'websachat') return;
    final path = uri.path.isEmpty ? '/' : uri.path;
    if (path == '/') return;
    final target = uri.hasQuery ? '$path?${uri.query}' : path;
    ref.read(routerProvider).go(target);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
