import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:websachat/core/app/app_api.dart';
import 'package:websachat/core/theme/app_theme.dart';
import 'package:websachat/features/calls/presentation/video_match_screen.dart';
import 'package:websachat/core/theme/theme_controller.dart';
import 'package:websachat/figma/pages.dart';

import 'tap_test.dart' show FakeApi, settle;

Future<void> _loadFonts() async {
  const fonts = {
    'Inter': [
      'Inter-Regular.ttf',
      'Inter-SemiBold.ttf',
      'Inter-Bold.ttf',
    ],
    'Manrope': ['Manrope-Variable.ttf'],
    'Fraunces': ['Fraunces-Variable.ttf'],
    'Space Mono': ['SpaceMono-Regular.ttf'],
  };
  for (final entry in fonts.entries) {
    final loader = FontLoader(entry.key);
    for (final file in entry.value) {
      loader.addFont(rootBundle.load('assets/fonts/$file'));
    }
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  for (final config in const [
    (Size(640, 1136), 1.0, 'small phone'),
    (Size(720, 1280), 1.0, 'phone'),
    (Size(720, 1280), 1.3, 'phone with 1.3x text'),
  ]) {
    testWidgets('s01-s30 fit ${config.$3}', (tester) async {
      final overflows = <String>[];
      var currentId = '';
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        final text = d.toString();
        if (text.contains('overflowed')) {
          final lines = text.split('\n');
          final why = lines.firstWhere(
            (l) => l.contains('overflowed by'),
            orElse: () => '',
          );
          final where = lines.firstWhere(
            (l) => l.contains('lib/') && l.contains('.dart'),
            orElse: () => '',
          );
          overflows.add('$currentId | ${why.trim()} | ${where.trim()}');
        } else {
          old!(d);
        }
      };
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final current = ValueNotifier('s01');
      tester.view.physicalSize = config.$1;
      tester.view.devicePixelRatio = 2;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appApiProvider.overrideWithValue(FakeApi()),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(config.$2)),
              child: child!,
            ),
            home: ValueListenableBuilder<String>(
              valueListenable: current,
              builder: (_, id, _) => DesignPage(
                id,
                key: ValueKey(id),
                params: const {'id': 'r1', 'c': 'c1', 'u': 'u1', 'to': 'u1'},
              ),
            ),
          ),
        ),
      );
      for (var i = 1; i <= 30; i++) {
        final id = 's${i.toString().padLeft(2, '0')}';
        currentId = id;
        current.value = id;
        await settle(tester);
      }
      FlutterError.onError = old;
      // ignore: avoid_print
      print('OVERFLOWS ${config.$3}: $overflows');
      expect(overflows, isEmpty);
    });
  }

  for (final config in const [
    (Size(640, 1136), 1.0, 'small phone'),
    (Size(720, 1280), 1.3, 'phone with 1.3x text'),
  ]) {
    testWidgets('video match fits ${config.$3}', (tester) async {
      final overflows = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        final text = d.toString();
        if (text.contains('overflowed')) {
          overflows.add(text.split('\n').firstWhere(
            (l) => l.contains('overflowed by'),
            orElse: () => text,
          ));
        } else {
          old!(d);
        }
      };
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = config.$1;
      tester.view.devicePixelRatio = 2;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appApiProvider.overrideWithValue(FakeApi()),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(config.$2)),
              child: child!,
            ),
            home: const VideoMatchScreen(),
          ),
        ),
      );
      await settle(tester);
      expect(find.text('Aras Demir'), findsOneWidget);
      FlutterError.onError = old;
      expect(overflows, isEmpty);
    });
  }
}
