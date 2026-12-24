import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../router/shell_tab.dart';
import '../theme/app_colors.dart';
import 'app_focus_title.dart';
import 'app_icon_action.dart';

/// Standard page scaffold with a screen title that takes initial focus.
class AppScreenScaffold extends StatelessWidget {
  const AppScreenScaffold({
    super.key,
    required this.title,
    required this.child,
    this.showBackButton = false,
    this.backLabel,
    this.backIcon = Icons.arrow_back,
    this.actions,
    this.shellTab,
  });

  final String title;
  final Widget child;
  final bool showBackButton;
  final String? backLabel;
  final IconData backIcon;
  final List<Widget>? actions;
  final ShellTab? shellTab;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: showBackButton
            ? AppIconAction(
                icon: backIcon,
                label: backLabel ?? context.l10n.actionBack,
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        title: AppFocusTitle(
          text: title,
          style: Theme.of(context).appBarTheme.titleTextStyle!
              .copyWith(color: colors.ink),
        ),
        actions: actions,
      ),
      body: SafeArea(top: false, child: child),
    );
  }
}
