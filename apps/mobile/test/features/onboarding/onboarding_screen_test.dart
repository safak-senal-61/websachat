import 'package:flutter_test/flutter_test.dart';
import 'package:websachat/features/onboarding/presentation/onboarding_screen.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('moves through onboarding and opens the feed', (tester) async {
    final preferences = await pumpWebsachatApp(tester);

    expect(find.text('Sohbet burada başlar.'), findsOneWidget);

    await tester.tap(find.text('Başlayalım'));
    await tester.pumpAndSettle();
    expect(find.text('İlk yankını bırak.').hitTestable(), findsOneWidget);

    await tester.tap(find.text('Başlayalım'));
    await tester.pumpAndSettle();
    expect(find.text('Seni ne çeker?').hitTestable(), findsOneWidget);

    await tester.tap(find.text('Devam et'));
    await tester.pumpAndSettle();

    expect(find.text('Bugün'), findsOneWidget);
    expect(preferences.getBool(onboardingCompleteKey), isTrue);
  });

  testWidgets('skip completes onboarding', (tester) async {
    final preferences = await pumpWebsachatApp(tester);

    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();

    expect(find.text('Bugün'), findsOneWidget);
    expect(preferences.getBool(onboardingCompleteKey), isTrue);
  });
}
