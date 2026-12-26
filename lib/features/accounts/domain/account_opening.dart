import 'package:freezed_annotation/freezed_annotation.dart';

import 'account.dart';

part 'account_opening.freezed.dart';

/// Input for creating a new account, optionally with its opening balance.
///
/// [openingBalanceCents] is signed; null or 0 means no opening balance booking
/// is created. [openingBalanceDate] is a local `YYYY-MM-DD` date and is only
/// required when the opening balance is non-zero.
@freezed
abstract class AccountOpening with _$AccountOpening {
  const factory AccountOpening({
    required String name,
    required AccountType type,
    required AccountIcon icon,
    String? iban,
    int? openingBalanceCents,
    String? openingBalanceDate,
  }) = _AccountOpening;

  const AccountOpening._();

  bool get hasOpeningBalance =>
      openingBalanceCents != null && openingBalanceCents != 0;
}
