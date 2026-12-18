import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/calls/presentation/calls_home_screen.dart';
import '../../features/calls/presentation/room_screen.dart';
import '../../features/feed/presentation/feed_screen.dart';
import '../../features/feed/presentation/explore_screen.dart';
import '../../features/navigation/app_shell.dart';
import '../../features/social/presentation/social_screens.dart';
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

  final router = GoRouter(
    navigatorKey: ref.watch(rootNavigatorKeyProvider),
    initialLocation: onboardingComplete ? '/feed' : '/onboarding',
    routes: [
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(path: '/home', redirect: (_, _) => '/feed'),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/feed', builder: (_, _) => const FeedScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (_, _) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/messages',
                builder: (_, _) => const MessagesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/create', builder: (_, _) => const CreatePostScreen()),
      GoRoute(
        path: '/messages/:id',
        builder: (_, state) =>
            ConversationScreen(id: state.pathParameters['id']!),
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
