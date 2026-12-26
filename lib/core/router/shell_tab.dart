import 'package:material_ui/material_ui.dart';

/// Top-level shell branches in StatefulShellRoute order.
enum ShellTab {
  start,
  transactions,
  reports;

  int get branchIndex => index;
}

/// Exposes the active shell tab so kept-alive branch screens can move focus to
/// their title when they become the visible tab.
class ShellActiveTabScope extends InheritedWidget {
  const ShellActiveTabScope({
    super.key,
    required this.tab,
    required super.child,
  });

  final ShellTab tab;

  static ShellTab? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ShellActiveTabScope>()
        ?.tab;
  }

  @override
  bool updateShouldNotify(ShellActiveTabScope oldWidget) =>
      oldWidget.tab != tab;
}
