import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

FocusNode? _captureFocus() => FocusManager.instance.primaryFocus;

void _restoreFocus(FocusNode? node) {
  if (node == null) {
    return;
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (node.context != null) {
      node.requestFocus();
    }
  });
}

/// Shows a focus-managed dialog. Focus moves to the title when opened and
/// returns to the trigger when closed.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required String title,
  required Widget content,
  required List<Widget> actions,
  bool barrierDismissible = true,
}) async {
  final FocusNode? previousFocus = _captureFocus();
  final bool reduced = AppMotion.reduced(context);
  final T? result = await showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: reduced ? Duration.zero : AppDurations.short,
    pageBuilder: (BuildContext dialogContext, _, _) {
      return AppDialog(title: title, content: content, actions: actions);
    },
  );
  _restoreFocus(previousFocus);
  return result;
}

/// Dialog body with header focus and a focus traversal group.
class AppDialog extends StatefulWidget {
  const AppDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
  });

  final String title;
  final Widget content;
  final List<Widget> actions;

  @override
  State<AppDialog> createState() => _AppDialogState();
}

class _AppDialogState extends State<AppDialog> {
  final FocusNode _titleFocus = FocusNode(debugLabel: 'dialogTitle');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _titleFocus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _titleFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Dialog(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(SaldovoSpacing.lg),
      child: FocusTraversalGroup(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SaldovoSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Focus(
                focusNode: _titleFocus,
                child: Semantics(
                  header: true,
                  child: Text(
                    widget.title,
                    style: SaldovoTypography.title.copyWith(color: colors.ink),
                  ),
                ),
              ),
              const SizedBox(height: SaldovoSpacing.sm),
              widget.content,
              if (widget.actions.isNotEmpty) ...<Widget>[
                const SizedBox(height: SaldovoSpacing.lg),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: SaldovoSpacing.xs,
                  runSpacing: SaldovoSpacing.xs,
                  children: widget.actions,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows a focus-managed bottom sheet. Focus moves to the title when opened
/// and returns to the trigger when closed.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required String title,
  required Widget child,
}) async {
  final FocusNode? previousFocus = _captureFocus();
  final bool reduced = AppMotion.reduced(context);
  final T? result = await showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: reduced ? AnimationStyle.noAnimation : null,
    builder: (BuildContext sheetContext) {
      return AppSheet(title: title, child: child);
    },
  );
  _restoreFocus(previousFocus);
  return result;
}

/// Sheet body with header focus and scrollable content.
class AppSheet extends StatefulWidget {
  const AppSheet({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  State<AppSheet> createState() => _AppSheetState();
}

class _AppSheetState extends State<AppSheet> {
  final FocusNode _titleFocus = FocusNode(debugLabel: 'sheetTitle');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _titleFocus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _titleFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final MediaQueryData mediaQuery = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: mediaQuery.size.height * 0.9),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SaldovoSpacing.xl),
          child: FocusTraversalGroup(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Focus(
                  focusNode: _titleFocus,
                  child: Semantics(
                    header: true,
                    child: Text(
                      widget.title,
                      style: SaldovoTypography.title.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: SaldovoSpacing.sm),
                widget.child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
