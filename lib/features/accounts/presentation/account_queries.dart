import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/account_repository_provider.dart';
import '../domain/account.dart';

part 'account_queries.g.dart';

/// All accounts, including archived ones, in repository order.
@Riverpod(keepAlive: true)
Future<List<Account>> allAccounts(Ref ref) {
  return ref.watch(accountRepositoryProvider).getAll();
}

/// Active accounts available for pickers and capture.
@Riverpod(keepAlive: true)
Future<List<Account>> activeAccounts(Ref ref) async {
  final List<Account> accounts = await ref.watch(allAccountsProvider.future);
  return accounts
      .where((Account account) => account.archivedAt == null)
      .toList(growable: false);
}

/// Current signed balances for all accounts, computed from the ledger.
@Riverpod(keepAlive: true)
Future<Map<String, int>> accountBalances(Ref ref) {
  return ref.watch(accountRepositoryProvider).currentBalances();
}
