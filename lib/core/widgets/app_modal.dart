import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_focus_title.dart';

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

Future<T?> _withRestoredFocus<T>(
  Future<T?> Function() show, {
  FocusNode? returnFocusTo,
}) async {
  final FocusNode? previousFocus = returnFocusTo ?? _captureFocus();
  try {
    return await show();
  } finally {
    _restoreFocus(previousFocus);
  }
}

/// Shows a focus-managed dialog. Focus moves to the title when opened and
/// returns to the trigger when closed.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required String title,
  required Widget content,
  required List<Widget> actions,
  bool barrierDismissible = true,
  FocusNode? returnFocusTo,
}) {
  final bool reduced = AppMotion.reduced(context);
  final Color scrim = Theme.of(context).colorScheme.scrim;
  return _withRestoredFocus<T>(
    returnFocusTo: returnFocusTo,
    () => showGeneralDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: scrim.withValues(alpha: 0.54),
      transitionDuration: reduced ? Duration.zero : AppDurations.short,
      pageBuilder: (BuildContext dialogContext, _, _) {
        return AppDialog(title: title, content: content, actions: actions);
      },
    ),
  );
}

/// Closes the surrounding modal route on Escape.
class _EscapeDismissScope extends StatelessWidget {
  const _EscapeDismissScope({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).maybePop(),
      },
      child: child,
    );
  }
}

/// Dialog body with header focus and a focus traversal group.
class AppDialog extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Dialog(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(SaldovoSpacing.lg),
      child: _EscapeDismissScope(
        child: FocusTraversalGroup(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SaldovoSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppFocusTitle(
                  text: title,
                  style: SaldovoTypography.title.copyWith(color: colors.ink),
                ),
                const SizedBox(height: SaldovoSpacing.sm),
                content,
                if (actions.isNotEmpty) ...<Widget>[
                  const SizedBox(height: SaldovoSpacing.lg),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: SaldovoSpacing.xs,
                    runSpacing: SaldovoSpacing.xs,
                    children: actions,
                  ),
                ],
              ],
            ),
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
  FocusNode? returnFocusTo,
}) {
  final bool reduced = AppMotion.reduced(context);
  return _withRestoredFocus<T>(
    returnFocusTo: returnFocusTo,
    () => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      sheetAnimationStyle: reduced ? AnimationStyle.noAnimation : null,
      builder: (BuildContext sheetContext) {
        return AppSheet(title: title, child: child);
      },
    ),
  );
}

/// Sheet body with header focus and scrollable content.
class AppSheet extends StatelessWidget {
  const AppSheet({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final MediaQueryData mediaQuery = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: mediaQuery.size.height * 0.9),
        child: _EscapeDismissScope(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SaldovoSpacing.xl),
            child: FocusTraversalGroup(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppFocusTitle(
                    text: title,
                    style: SaldovoTypography.title.copyWith(color: colors.ink),
                  ),
                  const SizedBox(height: SaldovoSpacing.sm),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
