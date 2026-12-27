import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:websachat/core/app/app_api.dart';
import 'package:websachat/core/theme/app_theme.dart';
import 'package:websachat/core/theme/theme_controller.dart';
import 'package:websachat/core/widgets/floating_navigation.dart';
import 'package:websachat/social_ui/pages.dart';

import 'tap_test.dart' show FakeApi, settle;

class EmptyRooms extends FakeApi {
  @override
  Future<dynamic> call(
    String fn, [
    Map<String, dynamic> args = const {},
  ]) async {
    if (fn == 'rooms') return [];
    return super.call(fn, args);
  }
}

void main() {
  for (final empty in [false, true]) {
    testWidgets(
      'Ana sayfa sunucu verilerini ve oluşturma düğmesini kullanır (boş oda listesi $empty)',
      (t) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final api = empty ? EmptyRooms() : FakeApi();
        var created = false;
        t.view.physicalSize = const Size(780, 1688);
        t.view.devicePixelRatio = 2;
        await t.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              appApiProvider.overrideWithValue(api),
            ],
            child: MaterialApp(
              theme: AppTheme.dark,
              home: FloatingNavigation(
                body: const DesignPage('s16'),
                selectedIndex: 0,
                onSelected: (_) {},
                onCreate: () {
                  created = true;
                },
              ),
            ),
          ),
        );
        await settle(t);
        expect(
          api.calls,
          containsAll(['me', 'friends', 'notifications', 'feed']),
        );
        expect(find.text('Kamp Ateşi'), findsNothing);
        if (empty) {
          expect(find.text('Oda aç'), findsOneWidget);
        } else {
          expect(api.calls.where((fn) => fn == 'rooms'), hasLength(2));
          expect(find.text('Gece Odası'), findsWidgets);
          expect(find.text('Mikrofon Açık'), findsOneWidget);
        }
        await t.tap(find.bySemanticsLabel('Oluştur'));
        expect(created, isTrue);
      },
    );
  }
}
