import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/time/wall_clock.dart';
import '../../domain/transaction.dart';

TransactionType _transactionType(String value) {
  return TransactionType.values.asNameMap()[value] ??
      (throw const StorageFailure(kind: StorageFailureKind.corrupt));
}

extension TransactionRowMapper on TransactionRow {
  Transaction toDomain() {
    return Transaction(
      id: id,
      type: _transactionType(type),
      amountCents: amountCents,
      occurredAt: occurredAt,
      accountId: accountId,
      targetAccountId: targetAccountId,
      categoryId: categoryId,
      title: title,
      payee: payee,
      note: note,
      importBatchId: importBatchId,
      importHash: importHash,
      importOccurrence: importOccurrence,
      recurringRuleId: recurringRuleId,
      occurrenceDate: occurrenceDate,
      deletedAt: deletedAt == null ? null : WallClock.parseUtc(deletedAt!),
    );
  }
}

/// Maps a raw `SELECT t.*` row into the domain entity.
Transaction transactionFromQueryRow(QueryRow row) {
  final String? deletedAtRaw = row.readNullable<String>('deleted_at');
  return Transaction(
    id: row.read<String>('id'),
    type: _transactionType(row.read<String>('type')),
    amountCents: row.read<int>('amount_cents'),
    occurredAt: row.read<String>('occurred_at'),
    accountId: row.read<String>('account_id'),
    targetAccountId: row.readNullable<String>('target_account_id'),
    categoryId: row.readNullable<String>('category_id'),
    title: row.read<String>('title'),
    payee: row.readNullable<String>('payee'),
    note: row.readNullable<String>('note'),
    importBatchId: row.readNullable<String>('import_batch_id'),
    importHash: row.readNullable<String>('import_hash'),
    importOccurrence: row.readNullable<int>('import_occurrence'),
    recurringRuleId: row.readNullable<String>('recurring_rule_id'),
    occurrenceDate: row.readNullable<String>('occurrence_date'),
    deletedAt: deletedAtRaw == null ? null : WallClock.parseUtc(deletedAtRaw),
  );
}

extension TransactionDomainMapper on Transaction {
  TransactionsCompanion toInsertCompanion() {
    return TransactionsCompanion.insert(
      id: id,
      type: type.name,
      amountCents: amountCents,
      occurredAt: occurredAt,
      accountId: accountId,
      targetAccountId: Value(targetAccountId),
      categoryId: Value(categoryId),
      title: title,
      payee: Value(payee),
      note: Value(note),
      importBatchId: Value(importBatchId),
      importHash: Value(importHash),
      importOccurrence: Value(importOccurrence),
      recurringRuleId: Value(recurringRuleId),
      occurrenceDate: Value(occurrenceDate),
      deletedAt: Value(
        deletedAt == null ? null : WallClock.formatUtc(deletedAt!),
      ),
    );
  }

  TransactionsCompanion toUpdateCompanion() {
    return TransactionsCompanion(
      type: Value(type.name),
      amountCents: Value(amountCents),
      occurredAt: Value(occurredAt),
      accountId: Value(accountId),
      targetAccountId: Value(targetAccountId),
      categoryId: Value(categoryId),
      title: Value(title),
      payee: Value(payee),
      note: Value(note),
      importBatchId: Value(importBatchId),
      importHash: Value(importHash),
      importOccurrence: Value(importOccurrence),
      recurringRuleId: Value(recurringRuleId),
      occurrenceDate: Value(occurrenceDate),
      deletedAt: Value(
        deletedAt == null ? null : WallClock.formatUtc(deletedAt!),
      ),
    );
  }
}
