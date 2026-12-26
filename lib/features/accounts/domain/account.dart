import 'package:freezed_annotation/freezed_annotation.dart';

part 'account.freezed.dart';

enum AccountType { asset, liability }

enum AccountIcon {
  bank,
  savings,
  cash,
  card,
  loan,
  wallet,
  piggy,
  safe,
  home,
  other,
}

@freezed
abstract class Account with _$Account {
  const factory Account({
    required String id,
    required String name,
    required AccountType type,
    required AccountIcon icon,
    required int sortOrder,
    String? iban,
    DateTime? archivedAt,
  }) = _Account;
}
