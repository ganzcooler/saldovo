import 'account.dart';

/// Input for creating a new account, optionally with its opening balance.
///
/// [openingBalanceCents] is signed; null or 0 means no opening balance booking
/// is created. [openingBalanceDate] is a local `YYYY-MM-DD` date and is only
/// required when the opening balance is non-zero.
class AccountOpening {
  const AccountOpening({
    required this.name,
    required this.type,
    required this.icon,
    this.iban,
    this.openingBalanceCents,
    this.openingBalanceDate,
  });

  final String name;
  final AccountType type;
  final AccountIcon icon;
  final String? iban;
  final int? openingBalanceCents;
  final String? openingBalanceDate;
}
