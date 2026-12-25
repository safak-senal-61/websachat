import 'package:flutter_floating_bottom_bar/flutter_floating_bottom_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../motion/motion_system.dart';
import '../theme/app_theme.dart';

/// Visual presentation only. The shell owns routes and unread state.
class FloatingNavigation extends StatelessWidget {
  const FloatingNavigation({
    super.key,
    required this.body,
    required this.selectedIndex,
    required this.onSelected,
    required this.onCreate,
    this.unreadCount = 0,
    this.hasUpdates = false,
  });
  final Widget body;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback? onCreate;
  final int unreadCount;
  final bool hasUpdates;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final surface = BottomBarSurface.glass(
      blur: const bool.fromEnvironment('LOW_EFFECTS') ? 0 : 10,
      saturation: 1,
      tint: colors.surfaceElevated,
      fillOpacity: .94,
      fallbackColor: colors.surfaceElevated,
      border: Border.all(color: colors.border.withValues(alpha: .7)),
      edgeHighlight: Colors.white.withValues(alpha: .12),
      shadows: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .12),
          blurRadius: 20,
          offset: const Offset(0, 6),
        ),
      ],
    );
    return BottomBar(
      key: const Key('floating-navigation'),
      layout: const BottomBarLayout.adaptive(
        maxWidth: 440,
        offset: 12,
        borderRadius: BorderRadius.all(Radius.circular(40)),
      ),
      scrollBehavior: const BottomBarScrollBehavior(hideOnScroll: false),
      showIcon: false,
      theme: BottomBarThemeData(
        surface: surface,
        scrollEdgeSurface: surface,
        items: BottomBarItemThemeData(
          color: colors.textSecondary,
          selectedColor: colors.accent,
          iconSize: 23,
          selectedIconSize: 23,
          labelStyle: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
          labelBehavior: BottomBarLabelBehavior.alwaysShow,
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
          pressedScale: 1.0,
          haptics: BottomBarHaptics.selectionClick,
          splashFactory: NoSplash.splashFactory,
        ),
      ),
      body: BottomBarBodyPadding(child: body),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            child: BottomBarItems(
              selectedIndex: selectedIndex,
              onSelected: (index) {
                if (index != selectedIndex) onSelected(index);
              },
              indicator: BottomBarIndicator.none(),
              children: [
                _item('home', 'Ana sayfa', LucideIcons.house, LucideIcons.house,
                    selected: selectedIndex == 0),
                _item(
                  'explore',
                  'Keşfet',
                  LucideIcons.compass,
                  LucideIcons.compass,
                  selected: selectedIndex == 1,
                  badge: BottomBarBadge.dot(
                    show: hasUpdates,
                    semanticLabel: 'Yeni içerik',
                  ),
                ),
                _item(
                  'users',
                  'Kişiler',
                  LucideIcons.userSearch,
                  LucideIcons.userSearch,
                  selected: selectedIndex == 2,
                ),
                _item(
                  'messages',
                  'Mesajlar',
                  LucideIcons.messageCircle,
                  LucideIcons.messageCircle,
                  selected: selectedIndex == 3,
                  badge: BottomBarBadge.count(
                    unreadCount,
                    max: 99,
                    semanticLabel: '$unreadCount okunmamış mesaj',
                  ),
                ),
                _item(
                  'profile',
                  'Profil',
                  LucideIcons.circleUser,
                  LucideIcons.circleUser,
                  selected: selectedIndex == 4,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  BottomBarItem _item(
    String id,
    String label,
    IconData icon,
    IconData selectedIcon, {
    required bool selected,
    Widget? badge,
  }) => BottomBarItem(
    key: Key('nav-$id'),
    icon: _NavIcon(icon: icon, selected: false),
    selectedIcon: _NavIcon(icon: selectedIcon, selected: true),
    label: AnimatedDefaultTextStyle(
      duration: MotionSpec.standard,
      curve: MotionSpec.emphasized,
      style: TextStyle(
        fontFamily: 'Manrope',
        fontSize: 10,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
      ),
      child: Text(label),
    ),
    semanticLabel: label,
    tooltip: label,
    badge: badge,
  );
}

/// Seçili sekmenin ikonu hafifçe büyür; değişim spring ile oturur.
class _NavIcon extends StatelessWidget {
  const _NavIcon({required this.icon, required this.selected});

  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: selected ? 0.86 : 1.0, end: 1.0),
      duration: MotionSpec.of(context, MotionSpec.standard),
      curve: MotionSpec.spring,
      builder: (context, value, child) =>
          Transform.scale(scale: selected ? value * 1.06 : 1, child: child),
      child: Icon(icon),
    );
  }
}
