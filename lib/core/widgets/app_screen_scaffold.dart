import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import 'app_icon_action.dart';

/// Standard page scaffold with a screen title that takes initial focus.
class AppScreenScaffold extends StatefulWidget {
  const AppScreenScaffold({
    super.key,
    required this.title,
    required this.child,
    this.showBackButton = false,
    this.backLabel,
    this.backIcon = Icons.arrow_back,
    this.autofocusTitle = true,
    this.actions,
    this.bottomNavigationBar,
  });

  final String title;
  final Widget child;
  final bool showBackButton;
  final String? backLabel;
  final IconData backIcon;
  final bool autofocusTitle;
  final List<Widget>? actions;
  final Widget? bottomNavigationBar;

  @override
  State<AppScreenScaffold> createState() => _AppScreenScaffoldState();
}

class _AppScreenScaffoldState extends State<AppScreenScaffold> {
  final FocusNode _titleFocus = FocusNode(debugLabel: 'screenTitle');

  @override
  void initState() {
    super.initState();
    if (widget.autofocusTitle) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _titleFocus.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    _titleFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: widget.showBackButton
            ? AppIconAction(
                icon: widget.backIcon,
                label: widget.backLabel ?? context.l10n.actionBack,
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        title: Focus(
          focusNode: _titleFocus,
          child: Semantics(
            header: true,
            child: Text(
              widget.title,
              style: Theme.of(context).appBarTheme.titleTextStyle
                  ?.copyWith(color: colors.ink),
            ),
          ),
        ),
        actions: widget.actions,
      ),
      body: SafeArea(top: false, child: widget.child),
      bottomNavigationBar: widget.bottomNavigationBar,
    );
  }
}
