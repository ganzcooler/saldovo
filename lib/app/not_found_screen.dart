import 'package:material_ui/material_ui.dart';

import '../core/l10n/l10n.dart';
import '../core/widgets/app_screen_scaffold.dart';
import '../core/widgets/empty_state.dart';
import 'router.dart';

/// Friendly state for unknown routes or removed entities.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppScreenScaffold(
      title: l10n.notFoundTitle,
      showBackButton: false,
      child: EmptyState.full(
        icon: Icons.search_off_outlined,
        title: l10n.notFoundTitle,
        description: l10n.notFoundDescription,
        primaryActionLabel: l10n.actionToHome,
        onPrimaryAction: () => const StartRoute().go(context),
      ),
    );
  }
}
