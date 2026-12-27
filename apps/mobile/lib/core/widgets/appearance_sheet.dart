import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';

Future<void> showAppearanceSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: false,
    builder: (_) => const SingleChildScrollView(child: AppearanceSheet()),
  );
}

class AppearanceSheet extends ConsumerWidget {
  const AppearanceSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final selected = ref.watch(themeModeProvider);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Görünüm', style: context.text.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Tema seçimi cihazında saklanır.',
              style: context.text.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            _AppearanceOption(
              label: 'Sistem',
              description: 'Cihazının açık veya koyu ayarını izle',
              icon: LucideIcons.sunMoon,
              mode: ThemeMode.system,
              selected: selected == ThemeMode.system,
            ),
            _AppearanceOption(
              label: 'Açık',
              description: 'Sıcak kâğıt zemin',
              icon: LucideIcons.sun,
              mode: ThemeMode.light,
              selected: selected == ThemeMode.light,
            ),
            _AppearanceOption(
              label: 'Koyu',
              description: 'Düşük ışıkta sakin yüzeyler',
              icon: LucideIcons.moon,
              mode: ThemeMode.dark,
              selected: selected == ThemeMode.dark,
            ),
          ],
        ),
      ),
    );
  }
}

class _AppearanceOption extends ConsumerWidget {
  const _AppearanceOption({
    required this.label,
    required this.description,
    required this.icon,
    required this.mode,
    required this.selected,
  });

  final String label;
  final String description;
  final IconData icon;
  final ThemeMode mode;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;

    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: () {
          ref.read(themeModeProvider.notifier).setMode(mode);
          Navigator.of(context).pop();
        },
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              Icon(
                icon,
                size: 21,
                color: selected ? colors.accent : colors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: context.text.titleSmall),
                    const SizedBox(height: 2),
                    Text(description, style: context.text.bodySmall),
                  ],
                ),
              ),
              if (selected)
                Icon(LucideIcons.check, size: 20, color: colors.accent),
            ],
          ),
        ),
      ),
    );
  }
}
