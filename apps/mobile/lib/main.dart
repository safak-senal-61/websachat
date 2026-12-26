import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/audio/ui_sounds.dart';
import 'core/cache/local_cache.dart';
import 'core/config/api_config.dart';
import 'core/notifications/one_signal_service.dart';
import 'core/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  UiSounds.instance.attach();
  OneSignalService.instance.initialize(ApiConfig.oneSignalAppId);
  final preferences = await SharedPreferences.getInstance();
  LocalCache.attach(preferences);

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      child: const WebsachatApp(),
    ),
  );
}
