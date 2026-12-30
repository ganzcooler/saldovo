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
    this.onBack,
    this.actions,
    this.shellTab,
    this.titleKey,
    this.onTitleTap,
    this.titleFocusNode,
    this.titleSemanticsLabel,
  });

  final String title;
  final Widget child;
  final bool showBackButton;
  final String? backLabel;
  final IconData backIcon;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final ShellTab? shellTab;

  /// Optional key and tap action for an interactive screen title (e.g. the
  /// monthly report's month picker).
  final Key? titleKey;
  final VoidCallback? onTitleTap;
  final FocusNode? titleFocusNode;
  final String? titleSemanticsLabel;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final TextStyle titleStyle = Theme.of(context).appBarTheme.titleTextStyle!
        .copyWith(color: colors.ink);
    final Widget titleWidget = onTitleTap == null
        ? AppFocusTitle(
            key: titleKey,
            text: title,
            style: titleStyle,
            shellTab: shellTab,
          )
        : AppTappable(
            key: titleKey,
            onTap: onTitleTap,
            focusNode: titleFocusNode,
            autofocus: true,
            header: true,
            semanticsLabel: titleSemanticsLabel ?? title,
            excludeSemantics: true,
            borderRadius: BorderRadius.circular(SaldovoRadii.field),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SaldovoSpacing.xxs,
                vertical: SaldovoSpacing.xxs,
              ),
              child: Text(title, style: titleStyle),
            ),
          );
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: showBackButton
            ? AppIconAction(
                icon: backIcon,
                label: backLabel ?? context.l10n.actionBack,
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              )
            : null,
        title: titleWidget,
        actions: actions,
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SaldovoSizes.screenMaxWidth,
            ),
            child: SizedBox(
              width: double.infinity,
              height: double.infinity,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
