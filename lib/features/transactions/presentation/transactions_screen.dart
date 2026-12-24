import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/shell_tab.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/empty_state.dart';

/// Transactions tab placeholder. The transaction list arrives with Ticket 07.
class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppScreenScaffold(
      title: l10n.tabTransactions,
      shellTab: ShellTab.transactions,
      child: EmptyState.full(
        icon: Icons.receipt_long_outlined,
        title: l10n.transactionsEmptyTitle,
        description: l10n.transactionsEmptyDescription,
      ),
    );
  }
}
