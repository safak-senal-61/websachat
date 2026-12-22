import 'package:animations/animations.dart';
import 'package:material_ui/material_ui.dart';

/// Rota adına göre farklı sayfa geçişi seçer; her ekran aynı animasyonu
/// kullanmaz.
class RouteTransitionsBuilder extends PageTransitionsBuilder {
  const RouteTransitionsBuilder();

  static const _slideUp = {
    '/gifts',
    '/post-new',
    '/live-new',
    '/room-new',
    '/friends',
    '/wallet',
    '/room-level',
    '/room-manage',
  };
  static const _zoom = {
    '/room-view',
    '/live-watch',
    '/match',
    '/call-voice',
    '/call-video',
    '/incoming',
    '/shorts',
  };
  static const _scaled = {
    '/settings',
    '/profile-edit',
    '/safety',
    '/moderation-history',
    '/gift-collection',
  };
  static const _vertical = {'/chat', '/post'};
  static const _fade = {'/notifications', '/interests', '/live'};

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
    if (_slideUp.contains(name)) {
      final slide = Tween<Offset>(
        begin: const Offset(0, 0.14),
        end: Offset.zero,
      ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animation);
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: SlideTransition(position: slide, child: child),
      );
    }
    if (_zoom.contains(name)) {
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
        child: child,
      );
    }
    // Profiller, listeler ve geri kalan sayfalar: yana kayarak gelir.
    final slide = Tween<Offset>(
      begin: const Offset(0.22, 0),
      end: Offset.zero,
    ).chain(CurveTween(curve: Curves.easeOutQuart)).animate(animation);
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: SlideTransition(position: slide, child: child),
    );
  }
}
