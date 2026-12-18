import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:websachat/core/routing/app_router.dart';
import 'package:websachat/core/theme/app_theme.dart';
import 'package:websachat/core/widgets/floating_navigation.dart';
import 'package:websachat/features/onboarding/presentation/onboarding_screen.dart';
import 'package:websachat/features/social/data/social_repository.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets(
    'preserves feed scroll and likes between branches; Android back returns home',
    (tester) async {
      await pumpWebsachatApp(
        tester,
        preferences: {onboardingCompleteKey: true},
      );
      await tester.ensureVisible(find.byKey(const Key('like-post-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('like-post-1')));
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const PageStorageKey('feed-list')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final offset = scroll.position.pixels;
      await tester.tap(find.byKey(const Key('nav-explore')));
      await tester.pumpAndSettle();
      expect(find.text('Frekansını bul.'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('1.285 beğeni'), findsOneWidget);
      expect(scroll.position.pixels, offset);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'create opens once, hides nav and saves a UTF-8 post into the real feed',
    (tester) async {
      await pumpWebsachatApp(
        tester,
        preferences: {onboardingCompleteKey: true},
      );
      await tester.tap(find.byKey(const Key('nav-create')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('nav-home')).hitTestable(), findsNothing);
      await tester.enterText(
        find.byKey(const Key('post-caption')),
        'Çığ, şüphe, öğle: İı Şş Ğğ Üü Öö Çç',
      );
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('submit-post')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('submit-post')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('nav-create')).hitTestable(), findsOneWidget);
      expect(
        find.textContaining('Çığ, şüphe, öğle:', findRichText: true),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'messages read updates badge; composer saves and back restores inbox',
    (tester) async {
      await pumpWebsachatApp(
        tester,
        preferences: {onboardingCompleteKey: true},
      );
      final ref = ProviderScope.containerOf(
        tester.element(find.byType(FloatingNavigation)),
      );
      expect(ref.read(unreadMessagesProvider), 1);
      await tester.tap(find.byKey(const Key('nav-messages')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('conversation-preview-duru')));
      await tester.pumpAndSettle();
      expect(ref.read(unreadMessagesProvider), 0);
      expect(find.byKey(const Key('nav-home')).hitTestable(), findsNothing);
      await tester.enterText(
        find.byKey(const Key('message-text')),
        'İyi akşamlar, görüşürüz!',
      );
      await tester.tap(find.byKey(const Key('send-message')));
      await tester.pumpAndSettle();
      expect(find.text('İyi akşamlar, görüşürüz!'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('conversation-preview-duru')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'deep links select a branch and create can return from a cold route',
    (tester) async {
      await pumpWebsachatApp(
        tester,
        preferences: {onboardingCompleteKey: true},
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(FloatingNavigation)),
      );
      final router = container.read(routerProvider);
      router.go('/profile');
      await tester.pumpAndSettle();
      expect(find.text('Görünen ad'), findsOneWidget);
      router.go('/create');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kapat'));
      await tester.pumpAndSettle();
      expect(find.text('Bugün'), findsOneWidget);
      router.go('/calls');
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/login');
      expect(find.byKey(const Key('nav-home')).hitTestable(), findsNothing);
    },
  );

  for (final width in [320.0, 390.0, 430.0]) {
    for (final dark in [false, true]) {
      testWidgets('bar layout $width dark=$dark at 2x text and safe inset', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.dark : AppTheme.light,
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 844),
                padding: const EdgeInsets.only(bottom: 34),
                textScaler: TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: Scaffold(
                body: FloatingNavigation(
                  selectedIndex: 2,
                  onSelected: (_) {},
                  onCreate: () {},
                  unreadCount: 120,
                  body: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('99+'), findsWidgets);
        final create = tester.getRect(find.byKey(const Key('nav-create')));
        expect(create.bottom, lessThan(844 - 34));
        expect(create.width, greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
