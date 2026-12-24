import 'package:unorm_dart/unorm_dart.dart' as unorm;

import '../../../core/domain/amount_input.dart';
import '../../../core/time/wall_clock.dart';
import 'transaction.dart';

/// Fields validated in the capture flow, in focus order.
enum CaptureField { amount, title, account, targetAccount, date }

/// Inline validation errors for capture.
enum CaptureError {
  amountInvalid,
  titleRequired,
  accountRequired,
  targetRequired,
  targetSameAsSource,
  dateFuture,
}

final RegExp _whitespace = RegExp(r'\s+');
final RegExp _combiningMarks = RegExp(r'[\u0300-\u036f]');

/// Normalizes a title for suggestion matching and duplicate detection:
/// trimmed, collapsed whitespace, lowercase and diacritics removed.
String normalizeCaptureMatchText(String input) {
  final String decomposed = unorm.nfd(input.trim());
  return decomposed
      .replaceAll(_whitespace, ' ')
      .toLowerCase()
      .replaceAll(_combiningMarks, '');
}

/// Validates a capture draft and returns ordered field errors.
Map<CaptureField, CaptureError> validateCaptureDraft({
  required String amountText,
  required String title,
  required TransactionType type,
  required String? accountId,
  required String? targetAccountId,
  required String date,
  required DateTime now,
}) {
  final Map<CaptureField, CaptureError> errors = <CaptureField, CaptureError>{};
  final int? cents = parseAmountToCents(amountText);
  if (cents == null || cents <= 0) {
    errors[CaptureField.amount] = CaptureError.amountInvalid;
  }
  if (title.trim().isEmpty) {
    errors[CaptureField.title] = CaptureError.titleRequired;
  }
  if (accountId == null || accountId.isEmpty) {
    errors[CaptureField.account] = CaptureError.accountRequired;
  }
  if (type == TransactionType.transfer) {
    if (targetAccountId == null || targetAccountId.isEmpty) {
      errors[CaptureField.targetAccount] = CaptureError.targetRequired;
    } else if (targetAccountId == accountId) {
      errors[CaptureField.targetAccount] = CaptureError.targetSameAsSource;
    }
  }
  if (!WallClock.isValidDateNotFuture(date, now)) {
    errors[CaptureField.date] = CaptureError.dateFuture;
  }
  return errors;
}

/// Computes local `occurred_at` for a capture date.
///
/// New bookings on today use the current local minute; past days use `T00:00`.
/// Editing keeps the existing time while the date is unchanged and applies the
/// same date mapping when the date changes.
String captureOccurredAt({
  required String date,
  required DateTime now,
  String? existingOccurredAt,
}) {
  final String today = WallClock.formatDate(now);
  if (existingOccurredAt != null &&
      WallClock.isValidMinute(existingOccurredAt) &&
      existingOccurredAt.substring(0, 10) == date) {
    return existingOccurredAt;
  }
  if (date == today) {
    return WallClock.formatMinute(now);
  }
  return '${date}T00:00';
}

/// Automatic transfer title: `Umbuchung {Quelle} → {Ziel}`.
String captureTransferTitle({String? sourceName, String? targetName}) {
  final String source = sourceName != null && sourceName.trim().isNotEmpty
      ? sourceName.trim()
      : 'Konto';
  final String target = targetName != null && targetName.trim().isNotEmpty
      ? targetName.trim()
      : 'Zielkonto';
  return 'Umbuchung $source → $target';
}

/// Whether [existing] contains an active booking matching the duplicate
/// heuristic: same type, same normalized title, same amount and same day.
/// Account and target account are intentionally ignored.
bool isPotentialDuplicate({
  required Transaction candidate,
  required Iterable<Transaction> existing,
}) {
  final String title = normalizeCaptureMatchText(candidate.title);
  final String date = candidate.occurredAt.substring(0, 10);
  for (final Transaction other in existing) {
    if (other.deletedAt != null || other.id == candidate.id) {
      continue;
    }
    if (other.type != candidate.type ||
        other.amountCents != candidate.amountCents) {
      continue;
    }
    if (other.occurredAt.length < 10 ||
        other.occurredAt.substring(0, 10) != date) {
      continue;
    }
    if (normalizeCaptureMatchText(other.title) == title) {
      return true;
    }
  }
  return false;
}
