import 'package:material_ui/material_ui.dart';

import '../motion/motion_system.dart';
import '../theme/app_theme.dart';
import 'glossy_icon.dart';
import 'pressable.dart';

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
  final int selectedIndex, unreadCount;
  final ValueChanged<int> onSelected;
  final VoidCallback? onCreate;
  final bool hasUpdates;
  static const labels = [
    'Ana Sayfa',
    'Keşfet',
    'Oluştur',
    'Mesajlar',
    'Profil',
  ];
  static const icons = [
    Icons.home_rounded,
    Icons.explore_rounded,
    Icons.add_rounded,
    Icons.chat_bubble_rounded,
    Icons.person_rounded,
  ];
  static const hues = [
    Color(0xFFFFB32C),
    Color(0xFF18BFC9),
    Color(0xFFFF3D8A),
    Color(0xFF8D63DF),
    Color(0xFF8D63DF),
  ];
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        Expanded(child: body),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(12, 4, 12, 9),
          child: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: c.border),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5B398C).withValues(alpha: .09),
                  blurRadius: 24,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                for (int i = 0; i < 5; i++) Expanded(child: _item(context, i)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _item(BuildContext context, int i) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: i == selectedIndex && i != 2,
      label: labels[i],
      excludeSemantics: true,
      child: Pressable(
        haptic: false,
        onTap: () {
          MotionFeedback.navigate();
          if (i == 2) {
            onCreate?.call();
          } else {
            onSelected(i);
          }
        },
        child: i == 2
            ? Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFF78B0), Color(0xFFEB2479)],
                    ),
                    border: Border.all(
                      color: const Color(0xFFFFB2D2),
                      width: 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: hues[i].withValues(alpha: .22),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    size: 35,
                    color: Colors.white,
                  ),
                ),
              )
            : AnimatedContainer(
                duration: MotionSpec.of(context, MotionSpec.short),
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: i == selectedIndex
                      ? hues[i].withValues(alpha: .10)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(21),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedScale(
                          scale: i == selectedIndex ? 1.08 : 1,
                          duration: MotionSpec.of(context, MotionSpec.short),
                          child: GlossyIcon(icons[i], size: 29, color: hues[i]),
                        ),
                        if (i == 3 && unreadCount > 0)
                          Positioned(
                            right: -8,
                            top: -3,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: c.strong,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                unreadCount > 99 ? '99+' : '$unreadCount',
                                style: context.text.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontSize: 9,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      child: Text(
                        labels[i],
                        style: context.text.labelSmall?.copyWith(
                          fontWeight: i == selectedIndex
                              ? FontWeight.w900
                              : FontWeight.w700,
                          color: i == selectedIndex
                              ? c.textPrimary
                              : c.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
