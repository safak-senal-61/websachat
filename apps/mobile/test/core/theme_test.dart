import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:websachat/core/theme/app_colors.dart';
import 'package:websachat/core/theme/app_theme.dart';
import 'package:websachat/core/theme/theme_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppTheme', () {
    test('uses the Websachat blue palette in both brightnesses', () {
      final light = AppTheme.light.extension<WebsachatColors>();
      final dark = AppTheme.dark.extension<WebsachatColors>();

      expect(light, isNotNull);
      expect(dark, isNotNull);
      expect(light!.background, const Color(0xFFF5FAFF));
      expect(dark!.background, const Color(0xFF101A2D));
      expect(light.accent, const Color(0xFF08BFD0));
      expect(dark.accent, const Color(0xFF11C6D5));
    });

    test('keeps editorial and interface type families distinct', () {
      expect(AppTheme.light.textTheme.displayMedium?.fontFamily, 'Fraunces');
      expect(AppTheme.light.textTheme.bodyMedium?.fontFamily, 'Manrope');
      expect(AppTheme.light.textTheme.labelLarge?.fontFamily, 'Manrope');
    });
  });

  group('ThemeModeController', () {
    test('restores a stored preference', () async {
      SharedPreferences.setMockInitialValues({
        ThemeModeController.preferenceKey: 'dark',
      });
      final preferences = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      );
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.dark);
    });

    test('falls back to system for an unknown value', () async {
      SharedPreferences.setMockInitialValues({
        ThemeModeController.preferenceKey: 'sepia',
      });
      final preferences = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      );
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.system);
    });

    test('persists a new preference', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      );
      addTearDown(container.dispose);

      await container.read(themeModeProvider.notifier).setMode(ThemeMode.light);

      expect(container.read(themeModeProvider), ThemeMode.light);
      expect(preferences.getString(ThemeModeController.preferenceKey), 'light');
    });
  });
}
