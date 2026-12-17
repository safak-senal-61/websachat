import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/login_screen.dart';
import '../../features/calls/presentation/call_screen.dart';
import '../../features/feed/presentation/feed_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../auth/session_controller.dart';
import '../theme/theme_controller.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final preferences = ref.watch(sharedPreferencesProvider);
  final onboardingComplete =
      preferences.getBool(onboardingCompleteKey) ?? false;

  final router = GoRouter(
    initialLocation: onboardingComplete ? '/feed' : '/onboarding',
    routes: [
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/feed', builder: (_, _) => const FeedScreen()),
      GoRoute(
        path: '/calls',
        redirect: (_, _) =>
            ref.read(sessionControllerProvider) == null ? '/login' : null,
        builder: (_, _) => const CallScreen(),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
