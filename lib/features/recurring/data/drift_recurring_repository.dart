import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/ids/uuid_v7.dart';
import '../../../core/logging/app_logger.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../domain/recurring_rule.dart';
import '../domain/recurring_repository.dart';
import '../domain/recurring_schedule.dart';
import 'mappers/recurring_rule_mapper.dart';

class DriftRecurringRepository implements RecurringRepository {
  DriftRecurringRepository(this._db, this._transactions);

  final AppDatabase _db;
  final TransactionRepository _transactions;
  final AppLogger _logger = AppLogger('recurring');

  @override
  Future<RecurringRule?> getById(String id) {
    return guardStorage(() async {
      final RecurringRuleRow? row = await (_db.select(
        _db.recurringRules,
      )..where((RecurringRules r) => r.id.equals(id))).getSingleOrNull();
      return row?.toDomain();
    });
  }

  @override
  Future<void> insert(RecurringRule rule) {
    return guardStorage(() async {
      await _requireActiveAccount(rule.accountId, field: 'accountArchived');
      if (rule.targetAccountId case final String targetId) {
        await _requireActiveAccount(targetId, field: 'targetAccountArchived');
      }
      await _db.into(_db.recurringRules).insert(rule.toCompanion());
    });
  }

  Future<void> _requireActiveAccount(
    String accountId, {
    required String field,
  }) async {
    final AccountRow? account = await (_db.select(
      _db.accounts,
    )..where((Accounts tbl) => tbl.id.equals(accountId))).getSingleOrNull();
    if (account == null) {
      throw const NotFoundFailure(resource: 'account');
    }
    if (account.archivedAt != null) {
      throw ValidationFailure(field: field);
    }
  }

  @override
  Future<void> update(RecurringRule rule) {
    return guardStorage(() async {
      await _requireActiveAccount(rule.accountId, field: 'accountArchived');
      if (rule.targetAccountId case final String targetId) {
        await _requireActiveAccount(targetId, field: 'targetAccountArchived');
      }
      await (_db.update(_db.recurringRules)
            ..where((RecurringRules r) => r.id.equals(rule.id)))
          .write(rule.toCompanion());
    });
  }

  @override
  Future<int> catchUpDue({required String today}) async {
    final List<RecurringRuleRow> dueRows =
        await (_db.select(_db.recurringRules)
              ..where(
                (RecurringRules r) =>
                    r.deletedAt.isNull() &
                    r.paused.equals(false) &
                    r.nextDueDate.isSmallerOrEqualValue(today) &
                    (r.endDate.isNull() |
                        const CustomExpression<bool>(
                          'next_due_date <= end_date',
                        )),
              )
              ..orderBy(<OrderClauseGenerator<$RecurringRulesTable>>[
                (RecurringRules r) => OrderingTerm.asc(r.nextDueDate),
                (RecurringRules r) => OrderingTerm.asc(r.id),
              ]))
            .get();

    int totalInserted = 0;
    for (final RecurringRuleRow dueRow in dueRows) {
      try {
        final int inserted = await _db.transaction(() async {
          final RecurringRule? current = await getById(dueRow.id);
          if (current == null || current.deletedAt != null || current.paused) {
            return 0;
          }
          String nextDue = current.nextDueDate;
          String? lastHandled = current.lastHandledDate;
          int ruleInserted = 0;
          while (nextDue.compareTo(today) <= 0 &&
              (current.endDate == null ||
                  nextDue.compareTo(current.endDate!) <= 0)) {
            final bool exists = await _transactions.hasRecurringOccurrence(
              recurringRuleId: current.id,
              occurrenceDate: nextDue,
            );
            if (!exists) {
              final Transaction occurrence = Transaction(
                id: generateUuidV7(),
                type: current.type,
                amountCents: current.amountCents,
                occurredAt: '${nextDue}T00:00',
                accountId: current.accountId,
                targetAccountId: current.targetAccountId,
                categoryId: current.categoryId,
                title: current.title,
                payee: current.payee,
                note: current.note,
                recurringRuleId: current.id,
                occurrenceDate: nextDue,
              );
              await _transactions.insert(occurrence);
              ruleInserted++;
            }
            lastHandled = nextDue;
            nextDue = nextRecurringDate(
              nextDue,
              startDate: current.startDate,
              anchorMonth: current.anchorMonth,
              anchorDay: current.anchorDay,
              intervalMonths: current.intervalMonths,
            );
          }
          if (nextDue != current.nextDueDate ||
              lastHandled != current.lastHandledDate) {
            await (_db.update(
              _db.recurringRules,
            )..where((RecurringRules r) => r.id.equals(current.id))).write(
              RecurringRulesCompanion(
                nextDueDate: Value(nextDue),
                lastHandledDate: Value(lastHandled),
              ),
            );
          }
          return ruleInserted;
        });
        totalInserted += inserted;
      } on Object catch (error, stackTrace) {
        _logger.error(
          'recurring.catchup_rule_failed',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    return totalInserted;
  }
}
