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
  return buildStartOverview(accounts: accounts, balances: balances);
}
