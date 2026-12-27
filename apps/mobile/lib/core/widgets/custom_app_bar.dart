import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Başlık + isteğe bağlı alt başlık, otomatik geri düğmesi ve eylemler.
/// Davranışı AppBar ile aynıdır; yalnızca görünümü standartlaştırır.
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.leading,
    this.showBack = true,
    this.onBack,
    this.bottom,
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? leading;
  final bool showBack;
  final VoidCallback? onBack;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize => Size.fromHeight(
    AppSizes.topBarHeight + (bottom?.preferredSize.height ?? 0),
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final canPop = Navigator.of(context).canPop();
    return AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: showBack && canPop ? 0 : AppSpacing.md,
      leading:
          leading ??
          (showBack && canPop
              ? IconButton(
                  tooltip: 'Geri',
                  onPressed: onBack ?? () => context.pop(),
                  icon: const Icon(LucideIcons.arrowLeft),
                )
              : null),
      title: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.titleLarge,
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
        ],
      ),
      actions: [
        ...actions,
        const SizedBox(width: AppSpacing.xxs),
      ],
      bottom: bottom,
    );
  }
}
