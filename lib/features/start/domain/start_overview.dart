import 'package:freezed_annotation/freezed_annotation.dart';

import '../../accounts/domain/account.dart';

part 'start_overview.freezed.dart';

@freezed
abstract class AccountBalance with _$AccountBalance {
  const factory AccountBalance({
    required Account account,
    required int balanceCents,
  }) = _AccountBalance;
}

/// Data shown by the start page skeleton for ticket 03.
@freezed
abstract class StartOverview with _$StartOverview {
  const factory StartOverview({
    required List<AccountBalance> activeAccounts,
    required int netWorthCents,
    required bool hasAccounts,
  }) = _StartOverview;
}

/// Pure aggregation of account rows and ledger balances for the start page.
///
/// Active accounts keep repository order; archived accounts are excluded from
/// the grid but included in net worth.
StartOverview buildStartOverview({
  required List<Account> accounts,
  required Map<String, int> balances,
}) {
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
