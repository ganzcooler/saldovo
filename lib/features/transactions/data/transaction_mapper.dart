import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/time/wall_clock.dart';
import '../domain/transaction.dart';

extension TransactionRowMapper on TransactionRow {
  Transaction toDomain() {
    return Transaction(
      id: id,
      type: switch (type) {
        'expense' => TransactionType.expense,
        'income' => TransactionType.income,
        'transfer' => TransactionType.transfer,
        'adjustment' => TransactionType.adjustment,
        _ => throw const StorageFailure(kind: StorageFailureKind.corrupt),
      },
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
