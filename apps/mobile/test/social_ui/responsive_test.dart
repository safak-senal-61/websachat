import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:websachat/core/app/app_api.dart';
import 'package:websachat/core/theme/app_theme.dart';
import 'package:websachat/core/theme/theme_controller.dart';
import 'package:websachat/features/auth/presentation/forgot_password_screen.dart';
import 'package:websachat/features/auth/presentation/password_code_screen.dart';
import 'package:websachat/features/auth/presentation/reset_password_screen.dart';
import 'package:websachat/features/auth/presentation/signup_code_screen.dart';
import 'package:websachat/features/calls/presentation/calls_home_screen.dart';
import 'package:websachat/features/calls/presentation/room_screen.dart';
import 'package:websachat/features/calls/presentation/video_match_screen.dart';
import 'package:websachat/features/gifts/presentation/gift_collection_screen.dart';
import 'package:websachat/features/gifts/presentation/gift_screen.dart';
import 'package:websachat/features/moderation/presentation/moderation_history_screen.dart';
import 'package:websachat/features/notifications/presentation/notifications_screen.dart';
import 'package:websachat/features/settings/presentation/settings_screen.dart';
import 'package:websachat/features/social/presentation/dm_chat_screen.dart';
import 'package:websachat/features/social/presentation/follow_list_screen.dart';
import 'package:websachat/features/social/presentation/user_search_screen.dart';
import 'package:websachat/social_ui/pages.dart';

import 'tap_test.dart' show FakeApi, settle;

Future<void> _loadFonts() async {
  final nunito = FontLoader('Nunito');
  for (final w in [500, 700, 900]) {
    nunito.addFont(rootBundle.load('assets/social/nunito$w.ttf'));
  }
  await nunito.load();
  const fonts = {
    'Inter': ['Inter-Regular.ttf', 'Inter-SemiBold.ttf', 'Inter-Bold.ttf'],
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

/// Every routed screen of the app, keyed by a readable label.
Map<String, Widget Function()> _screens() {
  final screens = <String, Widget Function()>{};
  for (var i = 1; i <= 30; i++) {
    final id = 's${i.toString().padLeft(2, '0')}';
    screens[id] = () => DesignPage(
      id,
      key: ValueKey(id),
      params: const {'id': 'r1', 'c': 'c1', 'u': 'u1', 'to': 'u1'},
    );
  }
  screens['video-match'] = () => const VideoMatchScreen();
  screens['calls-home'] = () => const CallsHomeScreen();
  screens['room'] = () => const RoomScreen();
  screens['notifications'] = () => const NotificationsScreen();
  screens['settings'] = () => const SettingsScreen();
  screens['user-search'] = () => const UserSearchScreen();
  screens['follow-list'] = () => const FollowListScreen(
    userId: 'u1',
    kind: 'followers',
    name: 'Aras Demir',
  );
  screens['gift-collection'] = () =>
      const GiftCollectionScreen(userId: 'u1', name: 'Aras Demir');
  screens['moderation-history'] = () => const ModerationHistoryScreen();
  screens['gift-send'] = () =>
      const GiftScreen(toUserId: 'u1', toName: 'Aras Demir');
  screens['dm-chat'] = () => const DmChatScreen(conversationId: 'c1');
  screens['forgot-password'] = () => const ForgotPasswordScreen();
  screens['password-code'] = () => const PasswordCodeScreen(email: 'a@b.co');
  screens['reset-password'] = () =>
      const ResetPasswordScreen(accessToken: 'token');
  screens['signup-code'] = () =>
      const SignupCodeScreen(email: 'a@b.co', name: 'Aras', handle: 'aras');
  return screens;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.llfbandit.record/messages'),
          (call) async => null,
        );
  });

  for (final config in const [
    (Size(640, 1136), 1.0, false, 'small phone'),
    (Size(720, 1280), 1.3, false, 'phone with 1.3x text'),
    (Size(640, 1136), 1.0, true, 'small phone dark'),
    (Size(720, 1280), 1.3, true, 'phone dark with 1.3x text'),
    (Size(720, 1280), 1.6, false, 'phone with 1.6x text'),
  ]) {
    testWidgets('all screens fit ${config.$4}', (tester) async {
      final overflows = <String>[];
      var current = '';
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
          overflows.add('$current | ${why.trim()} | ${where.trim()}');
        } else {
          old!(d);
        }
      };
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final screens = _screens();
      final order = screens.keys.toList();
      final currentScreen = ValueNotifier<String>(order.first);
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
            themeMode: config.$3 ? ThemeMode.dark : ThemeMode.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(config.$2)),
              child: child!,
            ),
            home: ValueListenableBuilder<String>(
              valueListenable: currentScreen,
              builder: (_, id, _) =>
                  KeyedSubtree(key: ValueKey(id), child: screens[id]!()),
            ),
          ),
        ),
      );
      for (final id in order) {
        current = id;
        currentScreen.value = id;
        await settle(tester);
      }
      FlutterError.onError = old;
      // ignore: avoid_print
      print('OVERFLOWS ${config.$4}: $overflows');
      expect(overflows, isEmpty);
    });
  }
}
