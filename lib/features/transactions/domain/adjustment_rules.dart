/// A [Transaction] that corrects an account balance without counting as
/// income or expense.
///
/// [`Balance Adjustment`]s are editable in amount, date and note, but their
/// title, account and type are fixed and they can never be deleted.
library;

import '../../../core/errors/app_failure.dart';
import '../../../core/time/wall_clock.dart';
import 'transaction.dart';

/// Stored title of the first adjustment of an account.
const String openingBalanceTitle = 'Anfangsbestand';

/// Stored title of a reconciliation adjustment.
const String reconciliationTitle = 'Saldenabgleich';

/// Resolves `occurred_at` while editing an adjustment.
///
/// An opening balance always stays at the start of its chosen day (`00:00`).
/// For other adjustments an unchanged date keeps the existing time; today uses
/// the current local minute and a past date uses the end of that day (`23:59`).
String editedAdjustmentOccurredAt({
  required String existingOccurredAt,
  required String title,
  required String date,
  required DateTime now,
}) {
  if (!WallClock.isValidDateNotFuture(date, now)) {
    throw const ValidationFailure(field: 'occurredAt');
  }
  if (title == openingBalanceTitle) {
    return '${date}T00:00';
  }
  final String existingDate = existingOccurredAt.length >= 10
      ? existingOccurredAt.substring(0, 10)
      : '';
  if (date == existingDate && WallClock.isValidMinute(existingOccurredAt)) {
    return existingOccurredAt;
  }
  final String today = WallClock.formatDate(now);
  if (date == today) {
    return WallClock.formatMinute(now);
  }
  return '${date}T23:59';
}

/// Validates a new adjustment before it is persisted.
void validateAdjustmentInsert({
  required Transaction transaction,
  required bool accountArchived,
  required DateTime now,
}) {
  if (accountArchived) {
    throw const ValidationFailure(field: 'accountArchived');
  }
  if (transaction.type != TransactionType.adjustment) {
    throw const ValidationFailure(field: 'type');
  }
  if (transaction.amountCents == 0) {
    throw const ValidationFailure(field: 'amount');
  }
  if (transaction.title.trim().isEmpty) {
    throw const ValidationFailure(field: 'title');
  }
  if (transaction.targetAccountId != null ||
      transaction.categoryId != null ||
      transaction.payee != null) {
    throw const ValidationFailure(field: 'adjustmentFields');
  }
  if (transaction.deletedAt != null) {
    throw const ValidationFailure(field: 'deletedAt');
  }
  if (!WallClock.isValidMinute(transaction.occurredAt) ||
      transaction.occurredAt.compareTo(WallClock.formatMinute(now)) > 0) {
    throw const ValidationFailure(field: 'occurredAt');
  }
  if (transaction.importBatchId != null ||
      transaction.importHash != null ||
      transaction.importOccurrence != null ||
      transaction.recurringRuleId != null ||
      transaction.occurrenceDate != null) {
    throw const ValidationFailure(field: 'links');
  }
}

/// Validates a restricted adjustment edit.
///
/// Only amount, occurred_at and note may change; title, account and type are
/// fixed and category/payee stay empty. Archived accounts lock adjustments.
void validateAdjustmentUpdate({
  required Transaction existing,
  required Transaction updated,
  required bool accountArchived,
  required DateTime now,
}) {
  if (existing.type != TransactionType.adjustment) {
    throw const ValidationFailure(field: 'type');
  }
  if (accountArchived) {
    throw const ValidationFailure(field: 'accountArchived');
  }
  if (updated.type != TransactionType.adjustment ||
      updated.accountId != existing.accountId ||
      updated.title != existing.title ||
      updated.targetAccountId != existing.targetAccountId) {
    throw const ValidationFailure(field: 'adjustment');
  }
  if (updated.categoryId != null || updated.payee != null) {
    throw const ValidationFailure(field: 'adjustmentFields');
  }
  if (updated.deletedAt != null) {
    throw const ValidationFailure(field: 'deletedAt');
  }
  if (updated.amountCents == 0) {
    throw const ValidationFailure(field: 'amount');
  }
  if (!WallClock.isValidMinute(updated.occurredAt) ||
      updated.occurredAt.compareTo(WallClock.formatMinute(now)) > 0) {
    throw const ValidationFailure(field: 'occurredAt');
  }
  if (updated.importBatchId != null ||
      updated.importHash != null ||
      updated.importOccurrence != null ||
      updated.recurringRuleId != null ||
      updated.occurrenceDate != null) {
    throw const ValidationFailure(field: 'links');
  }
}
