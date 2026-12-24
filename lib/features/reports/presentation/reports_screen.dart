import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/shell_tab.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/empty_state.dart';

/// Reports tab placeholder. Monthly report and forecast arrive with Ticket 11.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppScreenScaffold(
      title: l10n.tabReports,
      shellTab: ShellTab.reports,
      child: EmptyState.full(
        icon: Icons.bar_chart_outlined,
        title: l10n.reportsEmptyTitle,
        description: l10n.reportsEmptyDescription,
      ),
    );
  }
}
