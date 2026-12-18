import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/calls/presentation/calls_home_screen.dart';
import '../../features/calls/presentation/room_screen.dart';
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
      const open = {'/onboarding', '/login', '/register', '/forgot-password'};
      if (!complete && !open.contains(location)) return '/onboarding';
      if (complete && !loggedIn && !open.contains(location)) return '/login';
      if (loggedIn && location == '/onboarding') return '/discover';
      return null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (_, _) => const DesignPage('s01')),
      GoRoute(path: '/login', builder: (_, _) => const DesignPage('s02')),
      GoRoute(path: '/register', builder: (_, _) => const DesignPage('s03')),
      GoRoute(path: '/interests', builder: (_, _) => const DesignPage('s04')),
      GoRoute(path: '/discover', builder: (_, _) => const DesignPage('s05')),
      GoRoute(path: '/rooms', builder: (_, _) => const DesignPage('s06')),
      GoRoute(path: '/room-view', builder: (_, _) => const DesignPage('s07')),
      GoRoute(path: '/room-new', builder: (_, _) => const DesignPage('s08')),
      GoRoute(path: '/room-manage', builder: (_, _) => const DesignPage('s09')),
      GoRoute(path: '/room-level', builder: (_, _) => const DesignPage('s10')),
      GoRoute(path: '/live', builder: (_, _) => const DesignPage('s11')),
      GoRoute(path: '/live-watch', builder: (_, _) => const DesignPage('s12')),
      GoRoute(path: '/live-new', builder: (_, _) => const DesignPage('s13')),
      GoRoute(path: '/shorts', builder: (_, _) => const DesignPage('s14')),
      GoRoute(path: '/gifts', builder: (_, _) => const DesignPage('s15')),
      GoRoute(path: '/feed', builder: (_, _) => const DesignPage('s16')),
      GoRoute(path: '/post-new', builder: (_, _) => const DesignPage('s17')),
      GoRoute(path: '/post', builder: (_, _) => const DesignPage('s18')),
      GoRoute(path: '/messages', builder: (_, _) => const DesignPage('s19')),
      GoRoute(path: '/chat', builder: (_, _) => const DesignPage('s20')),
      GoRoute(path: '/incoming', builder: (_, _) => const DesignPage('s21')),
      GoRoute(path: '/call-voice', builder: (_, _) => const DesignPage('s22')),
      GoRoute(path: '/call-video', builder: (_, _) => const DesignPage('s23')),
      GoRoute(path: '/notifications', builder: (_, _) => const DesignPage('s24')),
      GoRoute(path: '/profile', builder: (_, _) => const DesignPage('s25')),
      GoRoute(path: '/profile-edit', builder: (_, _) => const DesignPage('s26')),
      GoRoute(path: '/friends', builder: (_, _) => const DesignPage('s27')),
      GoRoute(path: '/wallet', builder: (_, _) => const DesignPage('s28')),
      GoRoute(path: '/settings', builder: (_, _) => const DesignPage('s29')),
      GoRoute(path: '/safety', builder: (_, _) => const DesignPage('s30')),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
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
