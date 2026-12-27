import 'package:material_ui/material_ui.dart';

import 'premium_button.dart';

/// All primary actions use the same scalable painted ribbon.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading, expand;
  @override
  Widget build(BuildContext context) => PremiumButton(
    label: label,
    onPressed: onPressed,
    icon: icon,
    loading: loading,
    expand: expand,
  );
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;
  @override
  Widget build(BuildContext context) => PremiumButton(
    label: label,
    onPressed: onPressed,
    icon: icon,
    expand: expand,
    tone: PremiumTone.outline,
  );
}
