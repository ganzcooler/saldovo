import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/ledger_sql.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/time/wall_clock.dart';
import '../domain/adjustment_rules.dart';
import '../domain/capture_rules.dart';
import '../domain/capture_suggestions.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import '../domain/transaction_update_rules.dart';
import '../domain/fts_query.dart';
import 'mappers/transaction_mapper.dart';

String _placeholders(int count) => List<String>.filled(count, '?').join(', ');

class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  @override
  Future<Transaction?> getById(String id) {
    return guardStorage(() async {
      final QueryRow? row = await _db
          .customSelect(
            'SELECT t.* FROM transactions t WHERE t.id = ? AND t.deleted_at IS NULL',
            variables: <Variable<Object>>[Variable<String>(id)],
          )
          .getSingleOrNull();
      return row == null ? null : transactionFromQueryRow(row);
    });
  }

  @override
  Future<void> insert(Transaction transaction, {DateTime? now}) {
    return guardStorage(() async {
      await _validateInsert(transaction, now ?? DateTime.now());
      await _db.into(_db.transactions).insert(transaction.toInsertCompanion());
    });
  }

  @override
  Future<void> insertAll(Iterable<Transaction> transactions, {DateTime? now}) {
    return guardStorage(() async {
      final DateTime effectiveNow = now ?? DateTime.now();
      for (final Transaction transaction in transactions) {
        await _validateInsert(transaction, effectiveNow);
        await _db
            .into(_db.transactions)
            .insert(transaction.toInsertCompanion());
      }
    });
  }

  @override
  Future<void> update(Transaction transaction, {DateTime? now}) {
    return guardStorage(() async {
      final DateTime effectiveNow = now ?? DateTime.now();
      final TransactionRow? existing =
          await (_db.select(_db.transactions)
                ..where((Transactions t) => t.id.equals(transaction.id)))
              .getSingleOrNull();
      if (existing == null || existing.deletedAt != null) {
        throw const NotFoundFailure(resource: 'transaction');
      }
      if (existing.type == TransactionType.adjustment.name) {
        final AccountRow account = await _accountById(existing.accountId);
        validateAdjustmentUpdate(
          existing: existing.toDomain(),
          updated: transaction,
          accountArchived: account.archivedAt != null,
          now: effectiveNow,
        );
      } else {
        final bool accountChanged = transaction.accountId != existing.accountId;
        final bool accountArchived =
            accountChanged &&
            (await _accountById(transaction.accountId)).archivedAt != null;
        final bool targetChanged =
            transaction.targetAccountId != existing.targetAccountId;
        final String? targetId = transaction.targetAccountId;
        final bool targetAccountArchived =
            targetChanged &&
            targetId != null &&
            (await _accountById(targetId)).archivedAt != null;
        final bool categoryChanged =
            transaction.categoryId != existing.categoryId;
        final String? categoryId = transaction.categoryId;
        final bool categoryArchived =
            categoryChanged &&
            categoryId != null &&
            (await _categoryById(categoryId)).archivedAt != null;
        validateNormalTransactionUpdate(
          existing: existing.toDomain(),
          updated: transaction,
          now: effectiveNow,
          accountArchived: accountArchived,
          targetAccountArchived: targetAccountArchived,
          categoryArchived: categoryArchived,
        );
      }
      await (_db.update(_db.transactions)
            ..where((Transactions t) => t.id.equals(transaction.id)))
          .write(transaction.toUpdateCompanion());
    });
  }

  Future<AccountRow> _accountById(String id) async {
    final AccountRow? account = await (_db.select(
      _db.accounts,
    )..where((Accounts t) => t.id.equals(id))).getSingleOrNull();
    if (account == null) {
      throw const NotFoundFailure(resource: 'account');
    }
    return account;
  }

  Future<void> _requireActiveAccount(
    String id, {
    required String archivedField,
  }) async {
    final AccountRow account = await _accountById(id);
    if (account.archivedAt != null) {
      throw ValidationFailure(field: archivedField);
    }
  }

  Future<CategoryRow> _categoryById(String id) async {
    final CategoryRow? category = await (_db.select(
      _db.categories,
    )..where((Categories t) => t.id.equals(id))).getSingleOrNull();
    if (category == null) {
      throw const NotFoundFailure(resource: 'category');
    }
    return category;
  }

  Future<void> _validateInsert(Transaction transaction, DateTime now) async {
    await _requireActiveAccount(
      transaction.accountId,
      archivedField: 'accountArchived',
    );
    if (transaction.targetAccountId case final String targetId) {
      await _requireActiveAccount(
        targetId,
        archivedField: 'targetAccountArchived',
      );
    }
    if (transaction.type == TransactionType.adjustment) {
      validateAdjustmentInsert(
        transaction: transaction,
        accountArchived: false,
        now: now,
      );
      return;
    }
    if (!WallClock.isValidMinute(transaction.occurredAt) ||
        transaction.occurredAt.compareTo(WallClock.formatMinute(now)) > 0) {
      throw const ValidationFailure(field: 'occurredAt');
    }
  }

  @override
  Future<void> softDelete(String id, DateTime deletedAt) async {
    final Transaction? existing = await getById(id);
    if (existing == null) {
      throw const NotFoundFailure(resource: 'transaction');
    }
    if (existing.type == TransactionType.adjustment) {
      throw const ValidationFailure(field: 'type');
    }
    await _writeDeletedAt((Transactions t) => t.id.equals(id), deletedAt);
  }

  @override
  Future<void> restore(String id) {
    return guardStorage(() async {
      final TransactionRow? existing = await (_db.select(
        _db.transactions,
      )..where((Transactions t) => t.id.equals(id))).getSingleOrNull();
      if (existing == null) {
        throw const NotFoundFailure(resource: 'transaction');
      }
      if (existing.type == TransactionType.adjustment.name) {
        throw const ValidationFailure(field: 'type');
      }
      if (existing.deletedAt == null) {
        return;
      }
      await (_db.update(_db.transactions)
            ..where((Transactions t) => t.id.equals(id)))
          .write(const TransactionsCompanion(deletedAt: Value<String?>(null)));
    });
  }

  @override
  Future<void> softDeleteImportBatch(String importBatchId, DateTime deletedAt) {
    return _writeDeletedAt(
      (Transactions t) =>
          t.importBatchId.equals(importBatchId) & t.deletedAt.isNull(),
      deletedAt,
    );
  }

  Future<void> _writeDeletedAt(
    Expression<bool> Function(Transactions table) filter,
    DateTime deletedAt,
  ) {
    return guardStorage(() async {
      await (_db.update(_db.transactions)..where(filter)).write(
        TransactionsCompanion(deletedAt: Value(WallClock.formatUtc(deletedAt))),
      );
    });
  }

  @override
  Future<bool> hasActiveImportDuplicate({
    required String accountId,
    required String importHash,
    required int occurrence,
  }) {
    return guardStorage(() async {
      final TransactionRow? row =
          await (_db.select(_db.transactions)
                ..where(
                  (Transactions t) =>
                      t.accountId.equals(accountId) &
                      t.importHash.equals(importHash) &
                      t.importOccurrence.equals(occurrence) &
                      t.deletedAt.isNull(),
                )
                ..limit(1))
              .getSingleOrNull();
      return row != null;
    });
  }

  @override
  Future<bool> hasRecurringOccurrence({
    required String recurringRuleId,
    required String occurrenceDate,
  }) {
    return guardStorage(() async {
      final TransactionRow? row =
          await (_db.select(_db.transactions)
                ..where(
                  (Transactions t) =>
                      t.recurringRuleId.equals(recurringRuleId) &
                      t.occurrenceDate.equals(occurrenceDate),
                )
                ..limit(1))
              .getSingleOrNull();
      return row != null;
    });
  }

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) {
    if (limit <= 0) {
      return Future<TransactionPage>.error(const ValidationFailure());
    }
    return guardStorage(() async {
      final String? match = search == null ? null : buildFtsMatchQuery(search);
      final TransactionListFilter effectiveFilter =
          (filter ?? const TransactionListFilter()).resolvedForQuery(_clock());
      final List<String> baseConditions = <String>['t.deleted_at IS NULL'];
      final List<Variable<Object>> baseVariables = <Variable<Object>>[];
      final String ftsJoin = match == null
          ? ''
          : ' JOIN transactions_fts ON transactions_fts.rowid = t.row_id';

      if (match != null) {
        baseConditions.add('transactions_fts MATCH ?');
        baseVariables.add(Variable<String>(match));
      }
      if (effectiveFilter.resolvedBounds
          case final TransactionDateBounds bounds) {
        baseConditions.add('t.occurred_at >= ?');
        baseVariables.add(Variable<String>('${bounds.fromDate}T00:00'));
        baseConditions.add('t.occurred_at <= ?');
        baseVariables.add(Variable<String>('${bounds.toDate}T23:59'));
      }
      if (effectiveFilter.uncategorized) {
        baseConditions.add(
          "t.type IN ('expense','income') AND t.category_id IS NULL",
        );
      } else if (effectiveFilter.categoryId case final String categoryId) {
        baseConditions.add('t.category_id = ?');
        baseVariables.add(Variable<String>(categoryId));
      }
      if (effectiveFilter.type case final TransactionType type) {
        baseConditions.add('t.type = ?');
        baseVariables.add(Variable<String>(type.name));
      }

      String? accountId;
      if (effectiveFilter.accountId case final String value) {
        accountId = value;
      }

      String sql;
      List<Variable<Object>> variables;
      if (accountId == null) {
        final List<String> conditions = List<String>.of(baseConditions);
        final List<Variable<Object>> vars = List<Variable<Object>>.of(
          baseVariables,
        );
        if (cursor != null) {
          conditions.add('(t.occurred_at, t.id) < (?, ?)');
          vars
            ..add(Variable<String>(cursor.occurredAt))
            ..add(Variable<String>(cursor.id));
        }
        vars.add(Variable<int>(limit + 1));
        sql =
            'SELECT t.* FROM transactions t$ftsJoin '
            'WHERE ${conditions.join(' AND ')} '
            'ORDER BY t.occurred_at DESC, t.id DESC '
            'LIMIT ?';
        variables = vars;
      } else {
        ({String where, List<Variable<Object>> vars}) branch(String column) {
          final List<String> conditions = <String>[
            ...baseConditions,
            '$column = ?',
          ];
          final List<Variable<Object>> vars = <Variable<Object>>[
            ...baseVariables,
            Variable<String>(accountId!),
          ];
          if (cursor != null) {
            conditions.add('(t.occurred_at, t.id) < (?, ?)');
            vars
              ..add(Variable<String>(cursor.occurredAt))
              ..add(Variable<String>(cursor.id));
          }
          return (where: conditions.join(' AND '), vars: vars);
        }

        final ({String where, List<Variable<Object>> vars}) source = branch(
          't.account_id',
        );
        final ({String where, List<Variable<Object>> vars}) target = branch(
          't.target_account_id',
        );
        sql =
            'SELECT t.* FROM transactions t$ftsJoin '
            'WHERE ${source.where} '
            'UNION ALL '
            'SELECT t.* FROM transactions t$ftsJoin '
            'WHERE ${target.where} '
            'ORDER BY occurred_at DESC, id DESC LIMIT ?';
        variables = <Variable<Object>>[
          ...source.vars,
          ...target.vars,
          Variable<int>(limit + 1),
        ];
      }
      final List<QueryRow> rows = await _db
          .customSelect(sql, variables: variables)
          .get();
      final bool hasMore = rows.length > limit;
      final List<QueryRow> pageRows = hasMore ? rows.sublist(0, limit) : rows;
      final List<Transaction> items = pageRows
          .map(transactionFromQueryRow)
          .toList(growable: false);
      return TransactionPage(
        items: items,
        hasMore: hasMore,
        nextCursor: hasMore && items.isNotEmpty
            ? TransactionCursor(
                occurredAt: items.last.occurredAt,
                id: items.last.id,
              )
            : null,
      );
    });
  }

  @override
  Future<List<RunningBalance>> runningBalancesForPage(
    List<String> transactionIds, {
    String? accountFilter,
  }) {
    if (transactionIds.isEmpty) {
      return Future<List<RunningBalance>>.value(const <RunningBalance>[]);
    }
    return guardStorage(() async {
      final List<Variable<Object>> idVariables = transactionIds
          .map<Variable<Object>>((String id) => Variable<String>(id))
          .toList();
      final List<QueryRow> pageRows = await _db
          .customSelect(
            'SELECT row_id, account_id, target_account_id FROM transactions '
            'WHERE deleted_at IS NULL AND id IN (${_placeholders(transactionIds.length)})',
            variables: idVariables,
          )
          .get();
      if (pageRows.isEmpty) {
        return const <RunningBalance>[];
      }

      final List<int> rowIds = <int>[];
      final Set<String> accounts = <String>{};
      for (final QueryRow row in pageRows) {
        rowIds.add(row.read<int>('row_id'));
        accounts.add(row.read<String>('account_id'));
        final String? target = row.readNullable<String>('target_account_id');
        if (target != null) {
          accounts.add(target);
        }
      }
      if (accountFilter != null) {
        accounts.add(accountFilter);
      }
      final List<String> accountIds = accounts.toList(growable: false);

      final List<Variable<Object>> variables = <Variable<Object>>[
        ...accountIds.map<Variable<Object>>(
          (String accountId) => Variable<String>(accountId),
        ),
        ...accountIds.map<Variable<Object>>(
          (String accountId) => Variable<String>(accountId),
        ),
        ...rowIds.map<Variable<Object>>((int rowId) => Variable<int>(rowId)),
        if (accountFilter != null) Variable<String>(accountFilter),
      ];

      final String sql =
          '''
WITH deltas AS (
  SELECT t.row_id, t.account_id AS account_id, t.occurred_at, t.id,
         ${sourceAccountDeltaExpression('t')} AS delta_cents
  FROM transactions t INDEXED BY idx_tx_account_running
  WHERE t.deleted_at IS NULL AND t.account_id IN (${_placeholders(accountIds.length)})
  UNION ALL
  SELECT t.row_id, t.target_account_id, t.occurred_at, t.id, t.amount_cents
  FROM transactions t INDEXED BY idx_tx_target_running
  WHERE t.deleted_at IS NULL AND t.type = 'transfer'
    AND t.target_account_id IN (${_placeholders(accountIds.length)})
),
running AS (
  SELECT row_id, account_id,
         SUM(delta_cents) OVER (
           PARTITION BY account_id ORDER BY occurred_at, id
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
         ) AS balance_cents
  FROM deltas
)
SELECT t.id AS transaction_id, r.account_id, r.balance_cents
FROM running r
JOIN transactions t ON t.row_id = r.row_id
WHERE r.row_id IN (${_placeholders(rowIds.length)})
${accountFilter != null ? 'AND r.account_id = ?' : ''}
ORDER BY t.occurred_at, t.id, r.account_id''';
      final List<QueryRow> rows = await _db
          .customSelect(sql, variables: variables)
          .get();
      return rows
          .map(
            (QueryRow row) => RunningBalance(
              transactionId: row.read<String>('transaction_id'),
              accountId: row.read<String>('account_id'),
              balanceCents: row.read<int>('balance_cents'),
            ),
          )
          .toList(growable: false);
    });
  }

  ({String start, String end})? _inclusiveMinuteRange(
    String fromDate,
    String toDate,
  ) {
    if (!WallClock.isValidDate(fromDate) || !WallClock.isValidDate(toDate)) {
      return null;
    }
    return (start: '${fromDate}T00:00', end: '${toDate}T23:59');
  }

  @override
  Future<TransactionPeriodTotals> periodTotals({
    required String fromDate,
    required String toDate,
  }) {
    final ({String start, String end})? range = _inclusiveMinuteRange(
      fromDate,
      toDate,
    );
    if (range == null) {
      return Future<TransactionPeriodTotals>.error(const ValidationFailure());
    }
    return guardStorage(() async {
      final QueryRow row = await _db
          .customSelect(
            'SELECT '
            "  COALESCE(SUM(CASE WHEN type = 'income' "
            '    THEN amount_cents ELSE 0 END), 0) AS income_cents, '
            "  COALESCE(SUM(CASE WHEN type = 'expense' "
            '    THEN amount_cents ELSE 0 END), 0) AS expense_cents, '
            "  COALESCE(SUM(CASE WHEN type = 'adjustment' "
            '    THEN amount_cents ELSE 0 END), 0) AS adjustment_cents, '
            '  COUNT(*) AS transaction_count '
            'FROM transactions INDEXED BY idx_tx_occurred '
            'WHERE deleted_at IS NULL '
            'AND occurred_at >= ? AND occurred_at <= ?',
            variables: <Variable<Object>>[
              Variable<String>(range.start),
              Variable<String>(range.end),
            ],
          )
          .getSingle();
      return TransactionPeriodTotals(
        incomeCents: row.read<int>('income_cents'),
        expenseCents: row.read<int>('expense_cents'),
        adjustmentCents: row.read<int>('adjustment_cents'),
        count: row.read<int>('transaction_count'),
      );
    });
  }

  @override
  Future<Map<String, int>> categoryNetExpenses({
    required String fromDate,
    required String toDate,
  }) {
    final ({String start, String end})? range = _inclusiveMinuteRange(
      fromDate,
      toDate,
    );
    if (range == null) {
      return Future<Map<String, int>>.error(const ValidationFailure());
    }
    return guardStorage(() async {
      final List<QueryRow> rows = await _db
          .customSelect(
            'SELECT category_id, '
            "  SUM(CASE WHEN type = 'expense' "
            '    THEN amount_cents ELSE -amount_cents END) AS net_cents '
            'FROM transactions INDEXED BY idx_tx_occurred '
            'WHERE deleted_at IS NULL '
            "AND type IN ('expense', 'income') "
            'AND category_id IS NOT NULL '
            'AND occurred_at >= ? AND occurred_at <= ? '
            'GROUP BY category_id',
            variables: <Variable<Object>>[
              Variable<String>(range.start),
              Variable<String>(range.end),
            ],
          )
          .get();
      return <String, int>{
        for (final QueryRow row in rows)
          row.read<String>('category_id'): row.read<int>('net_cents'),
      };
    });
  }

  @override
  Future<List<CaptureHistoryEntry>> captureHistory() {
    return guardStorage(() async {
      final List<QueryRow> rows = await _db.customSelect('''
WITH ranked AS (
  SELECT
    id, type, title, category_id, account_id, target_account_id, occurred_at,
    COUNT(*) OVER (PARTITION BY type, title) AS entry_count,
    ROW_NUMBER() OVER (
      PARTITION BY type, title ORDER BY occurred_at DESC, id DESC
    ) AS position
  FROM transactions
  WHERE deleted_at IS NULL AND type IN ('expense', 'income', 'transfer')
)
SELECT
  id, type, title, category_id, account_id, target_account_id, occurred_at,
  entry_count
FROM ranked
WHERE position = 1
''').get();
      return rows
          .map((QueryRow row) {
            final String typeName = row.read<String>('type');
            final TransactionType? type = TransactionType.values
                .asNameMap()[typeName];
            if (type == null || type == TransactionType.adjustment) {
              throw const StorageFailure(kind: StorageFailureKind.corrupt);
            }
            return CaptureHistoryEntry(
              transactionId: row.read<String>('id'),
              type: type,
              title: row.read<String>('title'),
              occurredAt: row.read<String>('occurred_at'),
              accountId: row.read<String>('account_id'),
              categoryId: row.readNullable<String>('category_id'),
              targetAccountId: row.readNullable<String>('target_account_id'),
              count: row.read<int>('entry_count'),
            );
          })
          .toList(growable: false);
    });
  }

  @override
  Future<bool> hasPotentialDuplicate({
    required TransactionType type,
    required String title,
    required int amountCents,
    required String occurredAt,
    String? excludeId,
  }) {
    if (occurredAt.length < 10) {
      return Future<bool>.value(false);
    }
    final String date = occurredAt.substring(0, 10);
    return guardStorage(() async {
      final List<QueryRow> rows = await _db
          .customSelect(
            'SELECT * FROM transactions '
            'WHERE deleted_at IS NULL AND type = ? AND amount_cents = ? '
            'AND occurred_at >= ? AND occurred_at <= ? '
            '${excludeId != null ? 'AND id <> ?' : ''}',
            variables: <Variable<Object>>[
              Variable<String>(type.name),
              Variable<int>(amountCents),
              Variable<String>('${date}T00:00'),
              Variable<String>('${date}T23:59'),
              if (excludeId != null) Variable<String>(excludeId),
            ],
          )
          .get();
      final Transaction candidate = Transaction(
        id: excludeId ?? '',
        type: type,
        amountCents: amountCents,
        occurredAt: occurredAt,
        accountId: '',
        title: title,
      );
      return isPotentialDuplicate(
        candidate: candidate,
        existing: rows.map(transactionFromQueryRow),
      );
    });
  }
}
