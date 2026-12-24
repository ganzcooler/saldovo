import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/time/wall_clock.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/recurring_rule.dart';

extension RecurringRuleRowMapper on RecurringRuleRow {
  RecurringRule toDomain() {
    return RecurringRule(
      id: id,
      type: switch (type) {
        'expense' => TransactionType.expense,
        'income' => TransactionType.income,
        'transfer' => TransactionType.transfer,
        _ => throw const StorageFailure(kind: StorageFailureKind.corrupt),
      },
      amountCents: amountCents,
      accountId: accountId,
      targetAccountId: targetAccountId,
      categoryId: categoryId,
      title: title,
      payee: payee,
      note: note,
      intervalMonths: intervalMonths,
      startDate: startDate,
      anchorMonth: anchorMonth,
      anchorDay: anchorDay,
      endDate: endDate,
      nextDueDate: nextDueDate,
      lastHandledDate: lastHandledDate,
      paused: paused,
      deletedAt: deletedAt == null ? null : WallClock.parseUtc(deletedAt!),
    );
  }
}

extension RecurringRuleDomainMapper on RecurringRule {
  RecurringRulesCompanion toCompanion() {
    return RecurringRulesCompanion(
      id: Value(id),
      type: Value(type.name),
      amountCents: Value(amountCents),
      accountId: Value(accountId),
      targetAccountId: Value(targetAccountId),
      categoryId: Value(categoryId),
      title: Value(title),
      payee: Value(payee),
      note: Value(note),
      intervalMonths: Value(intervalMonths),
      startDate: Value(startDate),
      anchorMonth: Value(anchorMonth),
      anchorDay: Value(anchorDay),
      endDate: Value(endDate),
      nextDueDate: Value(nextDueDate),
      lastHandledDate: Value(lastHandledDate),
      paused: Value(paused),
      deletedAt: Value(
        deletedAt == null ? null : WallClock.formatUtc(deletedAt!),
      ),
    );
  }
}
