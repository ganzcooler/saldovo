import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/shell_tab.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/empty_state.dart';

/// Start tab placeholder. The real month overview arrives with Ticket 10.
class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppScreenScaffold(
      title: l10n.tabStart,
      shellTab: ShellTab.start,
      child: EmptyState.full(
        icon: Icons.home_outlined,
        title: l10n.startEmptyTitle,
        description: l10n.startEmptyDescription,
      ),
    );
  }
}
