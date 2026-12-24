import '../../../core/errors/app_failure.dart';
import '../../../core/time/wall_clock.dart';
import 'account.dart';

final RegExp _ibanPattern = RegExp(r'^[A-Z]{2}[0-9]{2}[A-Z0-9]{11,30}$');
final RegExp _whitespace = RegExp(r'\s+');

/// Removes whitespace and upper-cases an IBAN; null/blank becomes null.
String? normalizeIban(String? input) {
  if (input == null) {
    return null;
  }
  final String cleaned = input.replaceAll(_whitespace, '').toUpperCase();
  return cleaned.isEmpty ? null : cleaned;
}

/// Whether [date] is a real local `YYYY-MM-DD` date not after [now].
bool isValidOpeningBalanceDate(String date, DateTime now) {
  if (!WallClock.isValidDate(date)) {
    return false;
  }
  final DateTime? parsed = DateTime.tryParse(date);
  if (parsed == null || WallClock.formatDate(parsed) != date) {
    return false;
  }
  final DateTime localNow = now.isUtc ? now.toLocal() : now;
  return date.compareTo(WallClock.formatDate(localNow)) <= 0;
}

/// Validates IBAN shape and the ISO 13616 mod-97 checksum.
bool isValidIban(String iban) {
  if (!_ibanPattern.hasMatch(iban)) {
    return false;
  }
  final String rearranged = '${iban.substring(4)}${iban.substring(0, 4)}';
  int remainder = 0;
  for (final int code in rearranged.codeUnits) {
    final int value = code >= 48 && code <= 57 ? code - 48 : code - 55;
    if (value >= 10) {
      remainder = (remainder * 100 + value) % 97;
    } else {
      remainder = (remainder * 10 + value) % 97;
    }
  }
  return remainder == 1;
}

/// Normalizes repository-owned fields and enforces account domain rules.
Account normalizeAndValidateAccount(Account account) {
  if (account.name.trim().isEmpty) {
    throw const ValidationFailure(field: 'name');
  }
  if (account.sortOrder < 0) {
    throw const ValidationFailure(field: 'sortOrder');
  }
  final String? iban = normalizeIban(account.iban);
  if (iban != null && !isValidIban(iban)) {
    throw const ValidationFailure(field: 'iban');
  }
  return account.copyWith(iban: iban);
}
