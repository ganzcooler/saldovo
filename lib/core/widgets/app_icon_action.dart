import 'package:material_ui/material_ui.dart';

import 'app_icon.dart';

/// Icon-only action with an explicit semantic label and button role.
class AppIconAction extends StatelessWidget {
  const AppIconAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.focusNode,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: IconButton(
        tooltip: label,
        focusNode: focusNode,
        onPressed: onPressed,
        icon: AppIcon(icon),
      ),
    );
  }
}
