import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/ids/uuid_v7.dart';
import '../../../core/logging/app_logger.dart';
import '../../transactions/data/transaction_mapper.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/recurring_rule.dart';
import '../domain/recurring_repository.dart';
import '../domain/recurring_schedule.dart';
import 'recurring_rule_mapper.dart';

class DriftRecurringRepository implements RecurringRepository {
  DriftRecurringRepository(this._db);

  final AppDatabase _db;
  final AppLogger _logger = AppLogger('recurring');

  @override
  Future<RecurringRule?> getById(String id) async {
    final RecurringRuleRow? row = await (_db.select(
      _db.recurringRules,
    )..where((RecurringRules r) => r.id.equals(id))).getSingleOrNull();
    return row?.toDomain();
  }

  @override
  Future<void> insert(RecurringRule rule) {
    return guardStorage(() async {
      await _db.into(_db.recurringRules).insert(rule.toCompanion());
    });
  }

  @override
  Future<void> update(RecurringRule rule) {
    return guardStorage(() async {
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
                    r.nextDueDate.isSmallerOrEqualValue(today),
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
            final TransactionRow? existing =
                await (_db.select(_db.transactions)..where(
                      (Transactions t) =>
                          t.recurringRuleId.equals(current.id) &
                          t.occurrenceDate.equals(nextDue),
                    ))
                    .getSingleOrNull();
            if (existing == null) {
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
              await _db
                  .into(_db.transactions)
                  .insert(occurrence.toInsertCompanion());
              ruleInserted++;
            }
            lastHandled = nextDue;
            nextDue = nextRecurringDate(
              nextDue,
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
