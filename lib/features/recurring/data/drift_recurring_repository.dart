import 'dart:async';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/ids/uuid_v7.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/time/wall_clock.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../domain/recurring_rule.dart';
import '../domain/recurring_repository.dart';
import '../domain/recurring_rule_validation.dart';
import '../domain/recurring_schedule.dart';
import '../domain/recurring_status.dart';
import 'mappers/recurring_rule_mapper.dart';

/// Per-database serialization queue for catch-up runs. Parallel triggers
/// (bootstrap, resume, rule save, retry) run one after another and see each
/// other's committed pointers.
final Expando<Future<void>> _catchUpTails = Expando<Future<void>>(
  'recurringCatchUpTail',
);

DateTime _endOfLocalDay(String date) => DateTime.parse('${date}T23:59');

class DriftRecurringRepository
    implements RecurringRepository, RecurringCatchUpReporter {
  DriftRecurringRepository(this._db, this._transactions);

  final AppDatabase _db;
  final TransactionRepository _transactions;
  final AppLogger _logger = AppLogger('recurring');

  Future<T> _serializeCatchUp<T>(Future<T> Function() action) {
    final Future<void> previous = _catchUpTails[_db] ?? Future<void>.value();
    final Completer<void> gate = Completer<void>();
    _catchUpTails[_db] = gate.future;
    return () async {
      await previous;
      try {
        return await action();
      } finally {
        gate.complete();
      }
    }();
  }

  @override
  Future<List<RecurringRule>> getAll() {
    return guardStorage(() async {
      final List<RecurringRuleRow> rows =
          await (_db.select(_db.recurringRules)
                ..where((RecurringRules r) => r.deletedAt.isNull())
                ..orderBy(<OrderClauseGenerator<$RecurringRulesTable>>[
                  (RecurringRules r) => OrderingTerm.asc(r.nextDueDate),
                  (RecurringRules r) => OrderingTerm.asc(r.id),
                ]))
              .get();
      return rows.map((RecurringRuleRow row) => row.toDomain()).toList();
    });
  }

  @override
  Future<RecurringRule?> getById(String id) {
    return guardStorage(() async {
      final RecurringRuleRow? row = await (_db.select(
        _db.recurringRules,
      )..where((RecurringRules r) => r.id.equals(id))).getSingleOrNull();
      return row?.toDomain();
    });
  }

  Future<RecurringRuleRow?> _rowById(String id) {
    return (_db.select(
      _db.recurringRules,
    )..where((RecurringRules r) => r.id.equals(id))).getSingleOrNull();
  }

  Future<({bool exists, bool archived})> _accountInfo(String id) async {
    final AccountRow? row = await (_db.select(
      _db.accounts,
    )..where((Accounts tbl) => tbl.id.equals(id))).getSingleOrNull();
    return (exists: row != null, archived: row?.archivedAt != null);
  }

  Future<({bool exists, bool archived})> _categoryInfo(String id) async {
    final CategoryRow? row = await (_db.select(
      _db.categories,
    )..where((Categories tbl) => tbl.id.equals(id))).getSingleOrNull();
    return (exists: row != null, archived: row?.archivedAt != null);
  }

  Future<void> _validateRule(
    RecurringRule rule, {
    required DateTime now,
    required bool creating,
  }) async {
    final ({bool exists, bool archived}) account = await _accountInfo(
      rule.accountId,
    );
    final String? targetId = rule.targetAccountId;
    final ({bool exists, bool archived}) target = targetId == null
        ? (exists: true, archived: false)
        : await _accountInfo(targetId);
    final String? categoryId = rule.categoryId;
    final ({bool exists, bool archived}) category = categoryId == null
        ? (exists: true, archived: false)
        : await _categoryInfo(categoryId);
    final Map<RecurringField, RecurringError> errors = validateRecurringRule(
      rule: rule,
      now: now,
      creating: creating,
      accountExists: account.exists,
      targetAccountExists: target.exists,
      categoryExists: category.exists,
      accountArchived: account.archived,
      targetAccountArchived: target.archived,
      categoryArchived: category.archived,
    );
    if (errors.isNotEmpty) {
      final MapEntry<RecurringField, RecurringError> first =
          errors.entries.first;
      throw ValidationFailure(
        field: recurringFailureField(first.key, first.value),
      );
    }
  }

  String? _trimmedOrNull(String? value) {
    if (value == null) {
      return null;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  RecurringRule _normalizeText(RecurringRule rule) {
    return rule.copyWith(
      title: rule.title.trim(),
      payee: _trimmedOrNull(rule.payee),
      note: _trimmedOrNull(rule.note),
    );
  }

  @override
  Future<void> insert(RecurringRule rule, {DateTime? now}) {
    return guardStorage(() async {
      final DateTime timestamp = now ?? DateTime.now();
      await _db.transaction(() async {
        await _validateRule(rule, now: timestamp, creating: true);
        final RecurringRule normalized = _normalizeText(rule).copyWith(
          nextDueDate: firstRecurringDateOnOrAfter(
            rule.startDate,
            startDate: rule.startDate,
            anchorMonth: rule.anchorMonth,
            anchorDay: rule.anchorDay,
            intervalMonths: rule.intervalMonths,
          ),
          lastHandledDate: null,
          paused: false,
          deletedAt: null,
        );
        await _db.into(_db.recurringRules).insert(normalized.toCompanion());
      });
    });
  }

  @override
  Future<void> update(RecurringRule rule, {DateTime? now}) {
    return guardStorage(() async {
      final DateTime timestamp = now ?? DateTime.now();
      await _db.transaction(() async {
        final RecurringRuleRow? existingRow = await _rowById(rule.id);
        if (existingRow == null) {
          throw const NotFoundFailure(resource: 'recurringRule');
        }
        if (existingRow.deletedAt != null) {
          throw const ValidationFailure(field: 'deletedAt');
        }
        final RecurringRule existing = existingRow.toDomain();
        if (rule.startDate != existing.startDate) {
          throw const ValidationFailure(field: 'startDate');
        }
        await _validateRule(rule, now: timestamp, creating: false);
        final RecurringRule applied = applyRecurringRuleEdit(
          existing: existing,
          edited: rule,
          now: timestamp,
        );
        final RecurringRule normalized = _normalizeText(applied);
        await (_db.update(_db.recurringRules)
              ..where((RecurringRules r) => r.id.equals(rule.id)))
            .write(normalized.toCompanion());
      });
    });
  }

  @override
  Future<void> pause({required String id}) {
    return guardStorage(() async {
      await _db.transaction(() async {
        final RecurringRuleRow? row = await _rowById(id);
        if (row == null) {
          throw const NotFoundFailure(resource: 'recurringRule');
        }
        final RecurringRule rule = row.toDomain();
        if (rule.deletedAt != null) {
          throw const NotFoundFailure(resource: 'recurringRule');
        }
        if (rule.paused) {
          return;
        }
        if (recurringRuleStatus(rule) == RecurringRuleStatus.ended) {
          throw const ValidationFailure(field: 'state');
        }
        await (_db.update(_db.recurringRules)
              ..where((RecurringRules r) => r.id.equals(id)))
            .write(const RecurringRulesCompanion(paused: Value(true)));
      });
    });
  }

  @override
  Future<void> resume({required String id, required DateTime now}) {
    return guardStorage(() async {
      await _db.transaction(() async {
        final RecurringRuleRow? row = await _rowById(id);
        if (row == null) {
          throw const NotFoundFailure(resource: 'recurringRule');
        }
        final RecurringRule rule = row.toDomain();
        if (rule.deletedAt != null) {
          throw const NotFoundFailure(resource: 'recurringRule');
        }
        if (!rule.paused) {
          return;
        }
        if (recurringRuleStatus(rule) == RecurringRuleStatus.ended) {
          throw const ValidationFailure(field: 'state');
        }
        await _validateRule(rule, now: now, creating: false);
        final String nextDue = nextDueDateAfterPlanChange(
          today: WallClock.formatDate(now),
          startDate: rule.startDate,
          anchorMonth: rule.anchorMonth,
          anchorDay: rule.anchorDay,
          intervalMonths: rule.intervalMonths,
          lastHandledDate: rule.lastHandledDate,
        );
        await (_db.update(
          _db.recurringRules,
        )..where((RecurringRules r) => r.id.equals(id))).write(
          RecurringRulesCompanion(
            paused: const Value(false),
            nextDueDate: Value(nextDue),
          ),
        );
      });
    });
  }

  @override
  Future<void> skipNextOccurrence({required String id}) {
    return guardStorage(() async {
      await _db.transaction(() async {
        final RecurringRuleRow? row = await _rowById(id);
        if (row == null) {
          throw const NotFoundFailure(resource: 'recurringRule');
        }
        final RecurringRule rule = row.toDomain();
        if (rule.deletedAt != null) {
          throw const NotFoundFailure(resource: 'recurringRule');
        }
        if (recurringRuleStatus(rule) != RecurringRuleStatus.active) {
          throw const ValidationFailure(field: 'state');
        }
        final String skipped = rule.nextDueDate;
        final String nextDue = nextRecurringDate(
          skipped,
          startDate: rule.startDate,
          anchorMonth: rule.anchorMonth,
          anchorDay: rule.anchorDay,
          intervalMonths: rule.intervalMonths,
        );
        await (_db.update(
          _db.recurringRules,
        )..where((RecurringRules r) => r.id.equals(id))).write(
          RecurringRulesCompanion(
            lastHandledDate: Value(skipped),
            nextDueDate: Value(nextDue),
          ),
        );
      });
    });
  }

  @override
  Future<void> softDelete({required String id, required DateTime deletedAt}) {
    return guardStorage(() async {
      await _db.transaction(() async {
        final RecurringRuleRow? row = await _rowById(id);
        if (row == null) {
          throw const NotFoundFailure(resource: 'recurringRule');
        }
        if (row.deletedAt != null) {
          return;
        }
        await (_db.update(
          _db.recurringRules,
        )..where((RecurringRules r) => r.id.equals(id))).write(
          RecurringRulesCompanion(
            deletedAt: Value(WallClock.formatUtc(deletedAt)),
          ),
        );
      });
    });
  }

  @override
  Future<int> catchUpDue({required String today}) async {
    final RecurringCatchUpOutcome outcome = await catchUpDueWithOutcome(
      today: today,
    );
    return outcome.createdCount;
  }

  @override
  Future<RecurringCatchUpOutcome> catchUpDueWithOutcome({
    required String today,
  }) {
    return _serializeCatchUp(
      () => guardStorage(() async {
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

        final DateTime insertNow = _endOfLocalDay(today);
        int totalInserted = 0;
        int failedRules = 0;
        for (final RecurringRuleRow dueRow in dueRows) {
          try {
            final int inserted = await _db.transaction(() async {
              final RecurringRule? current = await getById(dueRow.id);
              if (current == null ||
                  current.deletedAt != null ||
                  current.paused) {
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
                  await _transactions.insert(occurrence, now: insertNow);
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
          } on Exception catch (error, stackTrace) {
            failedRules++;
            _logger.error(
              'recurring.catchup_rule_failed',
              error: error,
              stackTrace: stackTrace,
            );
          }
        }
        return RecurringCatchUpOutcome(
          createdCount: totalInserted,
          failedRuleCount: failedRules,
        );
      }),
    );
  }
}
