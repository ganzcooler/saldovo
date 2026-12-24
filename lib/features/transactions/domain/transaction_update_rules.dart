import '../../../core/errors/app_failure.dart';
import '../../../core/time/wall_clock.dart';
import 'transaction.dart';

/// Validates edits to a normal booking (expense, income or transfer).
///
/// Adjustment edits use [validateAdjustmentUpdate] instead. Archived references
/// are rejected only when newly selected; keeping an existing archived
/// reference stays editable.
void validateNormalTransactionUpdate({
  required Transaction existing,
  required Transaction updated,
  required DateTime now,
  required bool accountArchived,
  required bool targetAccountArchived,
  required bool categoryArchived,
}) {
  if (existing.type == TransactionType.adjustment ||
      updated.type == TransactionType.adjustment) {
    throw const ValidationFailure(field: 'type');
  }
  if (updated.title.trim().isEmpty) {
    throw const ValidationFailure(field: 'title');
  }
  if (updated.amountCents <= 0) {
    throw const ValidationFailure(field: 'amount');
  }
  if (updated.type == TransactionType.transfer) {
    if (updated.targetAccountId == null ||
        updated.targetAccountId == updated.accountId) {
      throw const ValidationFailure(field: 'targetAccount');
    }
    if (updated.categoryId != null || updated.payee != null) {
      throw const ValidationFailure(field: 'transferFields');
    }
  } else if (updated.targetAccountId != null) {
    throw const ValidationFailure(field: 'targetAccount');
  }
  if (!WallClock.isValidMinute(updated.occurredAt) ||
      updated.occurredAt.compareTo(WallClock.formatMinute(now)) > 0) {
    throw const ValidationFailure(field: 'occurredAt');
  }
  if (accountArchived) {
    throw const ValidationFailure(field: 'accountArchived');
  }
  if (targetAccountArchived) {
    throw const ValidationFailure(field: 'targetAccountArchived');
  }
  if (categoryArchived) {
    throw const ValidationFailure(field: 'categoryArchived');
  }
}
