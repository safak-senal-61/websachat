import 'package:material_ui/material_ui.dart' show MaterialPage;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/signup_code_screen.dart';
import '../../features/auth/presentation/password_code_screen.dart';
import '../../features/auth/presentation/reset_password_screen.dart';
import '../../features/calls/presentation/calls_home_screen.dart';
import '../../features/calls/presentation/room_screen.dart';
import '../../features/calls/presentation/video_match_screen.dart';
import '../../features/gifts/presentation/gift_collection_screen.dart';
import '../../features/gifts/presentation/gift_screen.dart';
import '../../features/moderation/presentation/moderation_history_screen.dart';
import '../../features/navigation/app_shell.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/social/presentation/dm_chat_screen.dart';
import '../../features/social/presentation/follow_list_screen.dart';
import '../../features/social/presentation/user_search_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../figma/pages.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../auth/session_controller.dart';
import '../theme/theme_controller.dart';

final rootNavigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (ref) => GlobalKey<NavigatorState>(debugLabel: 'root'),
);

final routerProvider = Provider<GoRouter>((ref) {
  final preferences = ref.watch(sharedPreferencesProvider);
  final onboardingComplete =
      preferences.getBool(onboardingCompleteKey) ?? false;

  final refresh = _RouterRefresh();
  ref.listen<Session?>(sessionControllerProvider, (previous, next) {
    refresh.refresh();
  });
  final session = ref.read(sessionControllerProvider);

  final router = GoRouter(
    navigatorKey: ref.watch(rootNavigatorKeyProvider),
    refreshListenable: refresh,
    initialLocation: !onboardingComplete
        ? '/onboarding'
        : session == null
        ? '/login'
        : '/discover',
    redirect: (_, state) {
      final location = state.matchedLocation;
      final complete = preferences.getBool(onboardingCompleteKey) ?? false;
      final loggedIn = ref.read(sessionControllerProvider) != null;
      const open = {
        '/onboarding',
        '/login',
        '/register',
        '/forgot-password',
        '/password-code',
        '/reset-password',
        '/signup-code',
      };
      if (!complete && !open.contains(location)) return '/onboarding';
      if (complete && !loggedIn && !open.contains(location)) return '/login';
      if (loggedIn && location == '/onboarding') return '/discover';
      if (location == '/profile' &&
          state.uri.queryParameters.containsKey('u')) {
        final u = Uri.encodeQueryComponent(state.uri.queryParameters['u']!);
        return '/user?u=$u';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (_, state) => DesignPage(
          's01',
          params: state.uri.queryParameters,
          key: ValueKey('s01\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/login',
        builder: (_, state) => DesignPage(
          's02',
          params: state.uri.queryParameters,
          key: ValueKey('s02\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (_, state) => DesignPage(
          's03',
          params: state.uri.queryParameters,
          key: ValueKey('s03\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/interests',
        builder: (_, state) => DesignPage(
          's04',
          params: state.uri.queryParameters,
          key: ValueKey('s04\${state.uri}'),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/feed',
                builder: (_, state) => DesignPage(
                  's16',
                  params: state.uri.queryParameters,
                  showBottomBar: false,
                  key: ValueKey('s16\${state.uri}'),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/discover',
                builder: (_, state) => DesignPage(
                  's05',
                  params: state.uri.queryParameters,
                  showBottomBar: false,
                  key: ValueKey('s05\${state.uri}'),
                ),
                routes: [
                  // Rooms stay inside the shell so the floating navigation is
                  // the only bottom bar. The old design bar must not stack on
                  // top of it when the search button opens rooms.
                  GoRoute(
                    path: 'rooms',
                    builder: (_, state) => DesignPage(
                      's06',
                      params: state.uri.queryParameters,
                      showBottomBar: false,
                      key: ValueKey('s06\${state.uri}'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/users',
                builder: (_, _) => const UserSearchScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/messages',
                builder: (_, state) => DesignPage(
                  's19',
                  params: state.uri.queryParameters,
                  showBottomBar: false,
                  key: ValueKey('s19\${state.uri}'),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, state) => DesignPage(
                  's25',
                  params: state.uri.queryParameters,
                  showBottomBar: false,
                  key: ValueKey('s25\${state.uri}'),
                ),
              ),
              // Member profiles stay in the profile branch so every screen
              // keeps the same floating navigation instead of opening a new
              // page layer above the app.
              GoRoute(
                path: '/user',
                builder: (_, state) => DesignPage(
                  's25',
                  params: state.uri.queryParameters,
                  showBottomBar: false,
                  key: ValueKey('user:${state.uri}'),
                ),
              ),
            ],
          ),
        ],
      ),
      // Older links keep working; rooms itself lives in the discover shell
      // branch so it always uses the floating navigation.
      GoRoute(path: '/rooms', redirect: (_, _) => '/discover/rooms'),
      GoRoute(
        path: '/match',
        builder: (_, _) => const VideoMatchScreen(),
      ),
      GoRoute(
        path: '/room-view',
        builder: (_, state) => DesignPage(
          's07',
          params: state.uri.queryParameters,
          key: ValueKey('s07\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/room-new',
        builder: (_, state) => DesignPage(
          's08',
          params: state.uri.queryParameters,
          key: ValueKey('s08\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/room-manage',
        builder: (_, state) => DesignPage(
          's09',
          params: state.uri.queryParameters,
          key: ValueKey('s09\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/room-level',
        builder: (_, state) => DesignPage(
          's10',
          params: state.uri.queryParameters,
          key: ValueKey('s10\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/live',
        builder: (_, state) => DesignPage(
          's11',
          params: state.uri.queryParameters,
          key: ValueKey('s11\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/live-watch',
        builder: (_, state) => DesignPage(
          's12',
          params: state.uri.queryParameters,
          key: ValueKey('s12\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/live-new',
        builder: (_, state) => DesignPage(
          's13',
          params: state.uri.queryParameters,
          key: ValueKey('s13\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/shorts',
        builder: (_, state) => DesignPage(
          's14',
          params: state.uri.queryParameters,
          key: ValueKey('s14\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/gift-collection',
        builder: (_, state) => GiftCollectionScreen(
          userId: state.uri.queryParameters['u'] ?? '',
          name: state.uri.queryParameters['name'] ?? '',
        ),
      ),
      GoRoute(
        path: '/moderation-history',
        builder: (_, _) => const ModerationHistoryScreen(),
      ),
      GoRoute(
        path: '/gifts',
        builder: (_, state) {
          final query = state.uri.queryParameters;
          return GiftScreen(
            toUserId: query['to'] ?? '',
            toName: query['name'] ?? 'Hediye',
            roomId: query['room'],
            conversationId: query['conversation'],
            giftContext: query['context'] ?? 'profile',
          );
        },
      ),
      GoRoute(
        path: '/post-new',
        builder: (_, state) => DesignPage(
          's17',
          params: state.uri.queryParameters,
          key: ValueKey('s17\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/post',
        builder: (_, state) => DesignPage(
          's18',
          params: state.uri.queryParameters,
          key: ValueKey('s18\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/follows',
        builder: (_, state) => FollowListScreen(
          userId: state.uri.queryParameters['u'] ?? '',
          kind: state.uri.queryParameters['kind'] ?? 'followers',
          name: state.uri.queryParameters['name'] ?? '',
          key: ValueKey('follows:${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/member',
        builder: (_, state) => DesignPage(
          's25',
          params: state.uri.queryParameters,
          showBottomBar: false,
          key: ValueKey('member:${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/chat',
        pageBuilder: (_, state) => MaterialPage(
          key: ValueKey(
            'chat:${state.uri.queryParameters['c'] ?? ''}:${state.pageKey.value}',
          ),
          child: DmChatScreen(
            conversationId: state.uri.queryParameters['c'] ?? '',
            key: ValueKey(
              'chat:${state.uri.queryParameters['c'] ?? ''}:${state.pageKey.value}',
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/incoming',
        builder: (_, state) => DesignPage(
          's21',
          params: state.uri.queryParameters,
          key: ValueKey('s21\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/call-voice',
        builder: (_, state) => DesignPage(
          's22',
          params: state.uri.queryParameters,
          key: ValueKey('s22\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/call-video',
        builder: (_, state) => DesignPage(
          's23',
          params: state.uri.queryParameters,
          key: ValueKey('s23\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/profile-edit',
        builder: (_, state) => DesignPage(
          's26',
          params: state.uri.queryParameters,
          key: ValueKey('s26\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/friends',
        builder: (_, state) => DesignPage(
          's27',
          params: state.uri.queryParameters,
          key: ValueKey('s27\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/wallet',
        builder: (_, state) => DesignPage(
          's28',
          params: state.uri.queryParameters,
          key: ValueKey('s28\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/safety',
        builder: (_, state) => DesignPage(
          's30',
          params: state.uri.queryParameters,
          key: ValueKey('s30\${state.uri}'),
        ),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/password-code',
        builder: (_, state) => PasswordCodeScreen(
          email: state.uri.queryParameters['email'] ?? '',
        ),
      ),
      GoRoute(
        path: '/signup-code',
        builder: (_, state) => SignupCodeScreen(
          email: state.uri.queryParameters['email'] ?? '',
          name: state.uri.queryParameters['name'] ?? '',
          handle: state.uri.queryParameters['handle'] ?? '',
        ),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (_, state) =>
            ResetPasswordScreen(accessToken: state.uri.queryParameters['access_token']),
      ),
      GoRoute(
        path: '/calls',
        redirect: (_, _) =>
            ref.read(sessionControllerProvider) == null ? '/login' : null,
        builder: (_, _) => const CallsHomeScreen(),
      ),
      GoRoute(
        path: '/room',
        redirect: (_, _) =>
            ref.read(sessionControllerProvider) == null ? '/login' : null,
        builder: (_, _) => const RoomScreen(),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});

class _RouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}
