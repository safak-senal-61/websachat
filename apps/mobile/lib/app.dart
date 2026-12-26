import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/audio/ui_sounds.dart';
import 'core/notifications/one_signal_host.dart';
import 'core/routing/deep_link_host.dart';
import 'core/routing/app_router.dart';
import 'features/calls/presentation/incoming_call_host.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/settings/data/app_settings.dart';

class WebsachatApp extends ConsumerWidget {
  const WebsachatApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    // The interface sounds follow the user's choice in Settings.
    UiSounds.instance.enabled = ref.watch(
      appSettingsProvider.select((settings) => settings.uiSounds),
    );

    return MaterialApp.router(
      title: 'Websachat',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      themeAnimationDuration: const Duration(milliseconds: 240),
      themeAnimationCurve: Curves.easeOutCubic,
      routerConfig: router,
      builder: (context, child) => OneSignalHost(
        child: DeepLinkHost(
          child: IncomingCallHost(child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }
}
