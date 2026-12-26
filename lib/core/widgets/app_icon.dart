import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// Decorative Material icon excluded from semantics by default.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size = SaldovoSizes.icon,
    this.color,
  });

  final IconData icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Icon(icon, size: size, color: color),
    );
  }
}
