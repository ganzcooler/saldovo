import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/time/wall_clock.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import 'fts_query.dart';
import 'transaction_mapper.dart';

String _placeholders(int count) => List<String>.filled(count, '?').join(', ');

Transaction _readTransaction(QueryRow row) {
  final String? deletedAtRaw = row.readNullable<String>('deleted_at');
  return Transaction(
    id: row.read<String>('id'),
    type: switch (row.read<String>('type')) {
      'expense' => TransactionType.expense,
      'income' => TransactionType.income,
      'transfer' => TransactionType.transfer,
      'adjustment' => TransactionType.adjustment,
      _ => throw const StorageFailure(kind: StorageFailureKind.corrupt),
    },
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

class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this._db);

  final AppDatabase _db;

  @override
  Future<Transaction?> getById(String id) async {
    final QueryRow? row = await _db
        .customSelect(
          'SELECT t.* FROM transactions t WHERE t.id = ? AND t.deleted_at IS NULL',
          variables: <Variable<Object>>[Variable<String>(id)],
        )
        .getSingleOrNull();
    return row == null ? null : _readTransaction(row);
  }

  @override
  Future<void> insert(Transaction transaction) {
    return guardStorage(() async {
      await _db.into(_db.transactions).insert(transaction.toInsertCompanion());
    });
  }

  @override
  Future<void> update(Transaction transaction) {
    return guardStorage(() async {
      await (_db.update(_db.transactions)
            ..where((Transactions t) => t.id.equals(transaction.id)))
          .write(transaction.toUpdateCompanion());
    });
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
    await guardStorage(() async {
      await (_db.update(
        _db.transactions,
      )..where((Transactions t) => t.id.equals(id))).write(
        TransactionsCompanion(deletedAt: Value(WallClock.formatUtc(deletedAt))),
      );
    });
  }

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) async {
    if (limit <= 0) {
      throw const ValidationFailure();
    }
    final String? match = search == null ? null : buildFtsMatchQuery(search);
    final List<String> baseConditions = <String>['t.deleted_at IS NULL'];
    final List<Variable<Object>> baseVariables = <Variable<Object>>[];
    final String ftsJoin = match == null
        ? ''
        : ' JOIN transactions_fts ON transactions_fts.rowid = t.row_id';

    if (match != null) {
      baseConditions.add('transactions_fts MATCH ?');
      baseVariables.add(Variable<String>(match));
    }
    if (filter?.uncategorized ?? false) {
      baseConditions.add(
        "t.type IN ('expense','income') AND t.category_id IS NULL",
      );
    } else if (filter?.categoryId case final String categoryId) {
      baseConditions.add('t.category_id = ?');
      baseVariables.add(Variable<String>(categoryId));
    }
    if (filter?.type case final TransactionType type) {
      baseConditions.add('t.type = ?');
      baseVariables.add(Variable<String>(type.name));
    }

    String? accountId;
    if (filter?.accountId case final String value) {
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
        .map(_readTransaction)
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
  }

  @override
  Future<List<RunningBalance>> runningBalancesForPage(
    List<String> transactionIds, {
    String? accountFilter,
  }) async {
    if (transactionIds.isEmpty) {
      return const <RunningBalance>[];
    }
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
         CASE WHEN t.type IN ('expense','transfer') THEN -t.amount_cents
              ELSE t.amount_cents END AS delta_cents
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
  }
}
