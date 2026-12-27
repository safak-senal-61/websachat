import 'social_art.dart';
import 'pressable.dart';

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
    const labels = ['Ana Sayfa', 'Keşfet', 'Oluştur', 'Mesajlar', 'Profil'];
    final colors = context.colors;
    return Column(
      children: [
        Expanded(child: body),
        Material(
          color: colors.surface,
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                for (int i = 0; i < 5; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == selectedIndex && i != 2,
                      label: i == 2 ? labels[i] : null,
                      child: Pressable(
                        onTap: i == 2 ? onCreate : () => onSelected(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 7,
                            horizontal: 2,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (i == 2)
                                art(nav[i], 58)
                              else ...[
                                SizedBox(
                                  height: 36,
                                  child: Center(
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        art(nav[i], 32),
                                        if (i == 3 && unreadCount > 0)
                                          Positioned(
                                            top: -4,
                                            right: -8,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                color: colors.strong,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 5,
                                                    ),
                                                child: Text(
                                                  unreadCount > 99
                                                      ? '99+'
                                                      : '$unreadCount',
                                                  style: context.text.labelSmall
                                                      ?.copyWith(
                                                        color: colors.onStrong,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    labels[i],
                                    style: context.text.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: i == selectedIndex
                                          ? (Theme.of(context).brightness ==
                                                    Brightness.dark
                                                ? gold
                                                : colors.strong)
                                          : colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
