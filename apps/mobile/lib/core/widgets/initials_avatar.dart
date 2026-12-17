import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    required this.name,
    this.size = AppSizes.avatarSmall,
    super.key,
  });

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final initials = _initialsOf(name);

    return Semantics(
      label: name,
      image: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          shape: BoxShape.circle,
          border: Border.all(color: colors.border),
        ),
        child: Text(
          initials,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: size * 0.34,
            height: 1,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
            color: colors.textPrimary,
          ),
        ),
      ),
    );
  }

  String _initialsOf(String value) {
    final parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .toList();
    if (parts.isEmpty) {
      return '?';
    }
    return parts.map((part) => part.substring(0, 1).toUpperCase()).join();
  }
}
