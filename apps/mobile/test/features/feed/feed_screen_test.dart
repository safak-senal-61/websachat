import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:websachat/features/onboarding/presentation/onboarding_screen.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('renders the feed and toggles a like', (tester) async {
    await pumpWebsachatApp(tester, preferences: {onboardingCompleteKey: true});

    expect(find.text('Bugün'), findsOneWidget);
    expect(find.text('1.284 beğeni'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('like-post-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('like-post-1')));
    await tester.pumpAndSettle();

    expect(find.text('1.285 beğeni'), findsOneWidget);
  });

  testWidgets('opens the appearance sheet and switches theme', (tester) async {
    final preferences = await pumpWebsachatApp(
      tester,
      preferences: {onboardingCompleteKey: true},
    );

    await tester.tap(find.byIcon(Icons.contrast));
    await tester.pumpAndSettle();

    expect(find.text('Görünüm'), findsOneWidget);

    await tester.tap(find.text('Koyu'));
    await tester.pumpAndSettle();

    final context = tester.element(find.text('Bugün'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(preferences.getString('appearance.theme_mode'), 'dark');
  });

  testWidgets('adds a comment from the comment sheet', (tester) async {
    await pumpWebsachatApp(tester, preferences: {onboardingCompleteKey: true});

    await tester.ensureVisible(find.byKey(const Key('comments-post-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('comments-post-1')));
    await tester.pumpAndSettle();

    expect(find.text('Yorumlar'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('comment-field')),
      'Bu gerçekten iyi.',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('send-comment')));
    await tester.pumpAndSettle();

    expect(find.text('Bu gerçekten iyi.'), findsOneWidget);
  });

  testWidgets('fits a compact phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpWebsachatApp(tester, preferences: {onboardingCompleteKey: true});

    expect(find.text('Bugün'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
