import 'package:flutter_floating_bottom_bar/flutter_floating_bottom_bar.dart';
import 'package:material_ui/material_ui.dart';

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
          centerAction: BottomBarCenterAction(
            key: const Key('nav-create'),
            icon: const Icon(Icons.add_rounded, size: 28),
            tooltip: 'Gönderi oluştur',
            semanticLabel: 'Gönderi oluştur',
            backgroundColor: colors.accent,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            shape: const CircleBorder(),
            size: 48,
            onPressed: onCreate,
          ),
          children: [
            _item('home', 'Ana sayfa', Icons.home_outlined, Icons.home_rounded),
            _item(
              'explore',
              'Keşfet',
              Icons.explore_outlined,
              Icons.explore_rounded,
              badge: BottomBarBadge.dot(
                show: hasUpdates,
                semanticLabel: 'Yeni içerik',
              ),
            ),
            _item(
              'messages',
              'Mesajlar',
              Icons.chat_bubble_outline_rounded,
              Icons.chat_bubble_rounded,
              badge: BottomBarBadge.count(
                unreadCount,
                max: 99,
                semanticLabel: '$unreadCount okunmamış mesaj',
              ),
            ),
                _item(
                  'profile',
                  'Profil',
                  Icons.account_circle_outlined,
                  Icons.account_circle_rounded,
                ),
              ],
            ),
          ),
          if (onCreate != null)
            SizedBox(
              width: 48,
              height: 48,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onCreate,
                child: const SizedBox.expand(),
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
    IconData selected, {
    Widget? badge,
  }) => BottomBarItem(
    key: Key('nav-$id'),
    icon: Icon(icon),
    selectedIcon: Icon(selected),
    label: Text(label),
    semanticLabel: label,
    tooltip: label,
    badge: badge,
  );
}
