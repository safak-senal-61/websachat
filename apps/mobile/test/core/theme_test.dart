import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:websachat/core/theme/theme_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeModeController', () {
    test(
      'new white design defaults to light even after an older dark preference',
      () async {
        SharedPreferences.setMockInitialValues({
          'appearance.theme_mode': 'dark',
        });
        final preferences = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
        );
        addTearDown(container.dispose);
        expect(container.read(themeModeProvider), ThemeMode.light);
      },
    );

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
