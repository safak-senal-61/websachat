import 'package:animations/animations.dart';
import 'package:material_ui/material_ui.dart';

import '../motion/motion_system.dart';

/// Rota adına göre farklı sayfa geçişi seçer; her ekran aynı animasyonu
/// kullanmaz. Tüm eğriler [MotionSpec] üzerinden gelir; hareket azaltma
/// açıksa platformun varsayılan (animasyonsuz) davranışı uygulanır.
class PerRouteTransitions extends PageTransitionsBuilder {
  const PerRouteTransitions();

  static const _slideUp = {
    '/gifts',
    '/post-new',
    '/live-new',
    '/room-new',
    '/friends',
    '/wallet',
    '/room-level',
    '/room-manage',
    '/calls',
  };
  static const _zoom = {
    '/room-view',
    '/live-watch',
    '/match',
    '/call-voice',
    '/call-video',
    '/incoming',
    '/shorts',
    '/room',
  };
  static const _scaled = {
    '/settings',
    '/profile-edit',
    '/safety',
    '/moderation-history',
    '/gift-collection',
    '/follows',
  };
  static const _vertical = {'/chat', '/post'};
  static const _fade = {
    '/notifications',
    '/interests',
    '/live',
    '/users',
    '/register',
    '/forgot-password',
    '/password-code',
    '/signup-code',
    '/reset-password',
  };

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final name = route.settings.name ?? '';
    if (route.isFirst) return child;
    // Respect reduced motion: keep the platform default without extra slides.
    if (MediaQuery.of(context).disableAnimations) {
      return FadeTransition(opacity: animation, child: child);
    }
    if (_slideUp.contains(name)) {
      // Sheet-like routes rise with a soft spring.
      final slide = Tween<Offset>(
        begin: const Offset(0, 0.14),
        end: Offset.zero,
      ).chain(CurveTween(curve: MotionSpec.springSoft)).animate(animation);
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: SlideTransition(position: slide, child: child),
      );
    }
    if (_zoom.contains(name)) {
      // Media and call surfaces pop in from slightly below.
      return FadeScaleTransition(animation: animation, child: child);
    }
    if (_scaled.contains(name)) {
      return SharedAxisTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        transitionType: SharedAxisTransitionType.scaled,
        child: child,
      );
    }
    if (_vertical.contains(name)) {
      return SharedAxisTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        transitionType: SharedAxisTransitionType.vertical,
        child: child,
      );
    }
    if (_fade.contains(name)) {
      return FadeThroughTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        fillColor: Theme.of(context).scaffoldBackgroundColor,
        child: child,
      );
    }
    // Profiller, listeler ve geri kalan sayfalar: yana kayarak gelir.
    final slide = Tween<Offset>(
      begin: const Offset(0.22, 0),
      end: Offset.zero,
    ).chain(CurveTween(curve: MotionSpec.emphasized)).animate(animation);
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: SlideTransition(position: slide, child: child),
    );
  }
}
