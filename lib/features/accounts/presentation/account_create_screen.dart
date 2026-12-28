import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../transactions/presentation/ledger_refresh.dart';
import '../data/account_repository_provider.dart';
import '../domain/account.dart';
import '../domain/account_opening.dart';
import 'account_form_screen.dart';
import 'account_queries.dart';

/// Route wrapper for creating a regular account after onboarding.
class AccountCreateScreen extends ConsumerWidget {
  const AccountCreateScreen({super.key, this.initialIban});

  final String? initialIban;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AccountFormScreen(
      initialIban: initialIban,
      onSubmit: (AccountOpening opening) async {
        final ProviderContainer container = ProviderScope.containerOf(
          context,
          listen: false,
        );
        final Account created = await ref
            .read(accountRepositoryProvider)
            .createWithOpeningBalance(opening);
        ref.invalidate(allAccountsProvider);
        refreshLedgerAfterMutation(container);
        if (!context.mounted) {
          return;
        }
        context.pop(created);
      },
    );
  }
}
