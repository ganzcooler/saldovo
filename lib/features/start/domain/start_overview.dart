import '../../accounts/domain/account.dart';

class AccountBalance {
  const AccountBalance({required this.account, required this.balanceCents});

  final Account account;
  final int balanceCents;
}

/// Data shown by the start page skeleton for ticket 03.
class StartOverview {
  const StartOverview({
    required this.activeAccounts,
    required this.netWorthCents,
    required this.hasAccounts,
  });

  final List<AccountBalance> activeAccounts;

  /// Sum of all account balances including archived accounts.
  final int netWorthCents;

  final bool hasAccounts;
}
