import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../router/shell_tab.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import 'app_focus_title.dart';
import 'app_icon_action.dart';
import 'app_tappable.dart';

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
    this.titleKey,
    this.onTitleTap,
  });

  final String title;
  final Widget child;
  final bool showBackButton;
  final String? backLabel;
  final IconData backIcon;
  final List<Widget>? actions;
  final ShellTab? shellTab;

  /// Optional key and tap action for an interactive screen title (e.g. the
  /// monthly report's month picker).
  final Key? titleKey;
  final VoidCallback? onTitleTap;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final TextStyle titleStyle = Theme.of(context).appBarTheme.titleTextStyle!
        .copyWith(color: colors.ink);
    final Widget titleWidget = AppFocusTitle(
      key: onTitleTap == null ? titleKey : null,
      text: title,
      style: titleStyle,
      shellTab: shellTab,
    );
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
        title: onTitleTap == null
            ? titleWidget
            : AppTappable(
                key: titleKey,
                onTap: onTitleTap,
                semanticsLabel: title,
                excludeSemantics: true,
                borderRadius: BorderRadius.circular(SaldovoRadii.field),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SaldovoSpacing.xxs,
                    vertical: SaldovoSpacing.xxs,
                  ),
                  child: titleWidget,
                ),
              ),
        actions: actions,
      ),
      body: SafeArea(top: false, child: child),
    );
  }
}
