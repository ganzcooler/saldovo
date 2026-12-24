import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_queries.dart';
import '../domain/start_overview.dart';

part 'start_overview_provider.g.dart';

@Riverpod(keepAlive: true)
Future<StartOverview> startOverview(Ref ref) async {
  final List<Account> accounts = await ref.watch(allAccountsProvider.future);
  final Map<String, int> balances = await ref.watch(
    accountBalancesProvider.future,
  );
  final List<AccountBalance> active = <AccountBalance>[];
  int netWorthCents = 0;
  for (final Account account in accounts) {
    final int balance = balances[account.id] ?? 0;
    netWorthCents += balance;
    if (account.archivedAt == null) {
      active.add(AccountBalance(account: account, balanceCents: balance));
    }
  }
  return StartOverview(
    activeAccounts: active,
    netWorthCents: netWorthCents,
    hasAccounts: accounts.isNotEmpty,
  );
}
