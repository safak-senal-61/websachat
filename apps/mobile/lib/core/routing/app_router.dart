import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/feed/presentation/feed_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../theme/theme_controller.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final preferences = ref.watch(sharedPreferencesProvider);
  final onboardingComplete =
      preferences.getBool(onboardingCompleteKey) ?? false;

  final router = GoRouter(
    initialLocation: onboardingComplete ? '/feed' : '/onboarding',
    routes: [
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/feed', builder: (_, _) => const FeedScreen()),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
