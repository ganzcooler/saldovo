import 'package:material_ui/material_ui.dart';

import '../router/shell_tab.dart';

/// Screen/dialog/sheet title that takes initial focus and exposes header
/// semantics.
class AppFocusTitle extends StatefulWidget {
  const AppFocusTitle({
    super.key,
    required this.text,
    required this.style,
    this.shellTab,
  });

  final String text;
  final TextStyle style;

  /// When set, the title takes focus whenever this tab becomes active.
  final ShellTab? shellTab;

  @override
  State<AppFocusTitle> createState() => _AppFocusTitleState();
}

class _AppFocusTitleState extends State<AppFocusTitle> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'screenTitle');
  ShellTab? _lastActiveTab;

  @override
  void initState() {
    super.initState();
    _requestFocus();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ShellTab? activeTab = ShellActiveTabScope.maybeOf(context);
    if (widget.shellTab != null &&
        activeTab == widget.shellTab &&
        _lastActiveTab != activeTab) {
      _requestFocus();
    }
    _lastActiveTab = activeTab;
  }

  void _requestFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      child: Semantics(
        header: true,
        child: Text(widget.text, style: widget.style),
      ),
    );
  }
}
