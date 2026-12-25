import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
  });

  tearDown(() => db.close());

  Future<List<String>> plan(
    String sql, [
    List<Variable<Object>> variables = const <Variable<Object>>[],
  ]) async {
    final List<QueryRow> rows = await db
        .customSelect('EXPLAIN QUERY PLAN $sql', variables: variables)
        .get();
    return rows.map((QueryRow row) => row.read<String>('detail')).toList();
  }

  test('keyset list uses idx_tx_occurred', () async {
    final List<String> lines = await plan(
      'SELECT t.* FROM transactions t WHERE t.deleted_at IS NULL '
      'ORDER BY t.occurred_at DESC, t.id DESC LIMIT 51',
    );
    expect(lines.join('\n'), contains('idx_tx_occurred'));
    expect(
      lines.any((String line) => line.startsWith('SCAN transactions')),
      isFalse,
    );
  });

  test('keyset cursor uses idx_tx_occurred without scanning', () async {
    final List<String> lines = await plan(
      'SELECT t.* FROM transactions t WHERE t.deleted_at IS NULL '
      'AND (t.occurred_at, t.id) < (?, ?) '
      'ORDER BY t.occurred_at DESC, t.id DESC LIMIT 51',
      <Variable<Object>>[
        const Variable<String>('2026-12-01T00:00'),
        const Variable<String>('id'),
      ],
    );
    expect(lines.join('\n'), contains('idx_tx_occurred'));
    expect(
      lines.any((String line) => line.startsWith('SCAN transactions')),
      isFalse,
    );
  });

  test('account filter and keyset use account and target running indexes', () async {
    final List<String> simple = await plan(
      'SELECT * FROM transactions WHERE deleted_at IS NULL AND account_id = ? '
      'ORDER BY occurred_at DESC, id DESC LIMIT 51',
      <Variable<Object>>[const Variable<String>('account')],
    );
    expect(simple.join('\n'), contains('idx_tx_account_running'));

    final List<String> union = await plan(
      'SELECT t.* FROM transactions t WHERE t.deleted_at IS NULL '
      'AND t.account_id = ? AND (t.occurred_at, t.id) < (?, ?) '
      'UNION ALL '
      'SELECT t.* FROM transactions t WHERE t.deleted_at IS NULL '
      'AND t.target_account_id = ? AND (t.occurred_at, t.id) < (?, ?) '
      'ORDER BY occurred_at DESC, id DESC LIMIT ?',
      <Variable<Object>>[
        const Variable<String>('account'),
        const Variable<String>('2026-12-01T00:00'),
        const Variable<String>('id'),
        const Variable<String>('account'),
        const Variable<String>('2026-12-01T00:00'),
        const Variable<String>('id'),
        const Variable<int>(51),
      ],
    );
    final String joined = union.join('\n');
    expect(joined, contains('idx_tx_account_running'));
    expect(joined, contains('idx_tx_target_running'));
    expect(joined, isNot(contains('SCAN transactions')));
  });

  test(
    'running balances use both covering indexes and integer page key join',
    () async {
      final List<String> lines = await plan(
        '''
WITH deltas AS (
  SELECT t.row_id, t.account_id AS account_id, t.occurred_at, t.id,
         CASE WHEN t.type IN ('expense','transfer') THEN -t.amount_cents
              ELSE t.amount_cents END AS delta_cents
  FROM transactions t INDEXED BY idx_tx_account_running
  WHERE t.deleted_at IS NULL AND t.account_id IN (?, ?)
  UNION ALL
  SELECT t.row_id, t.target_account_id, t.occurred_at, t.id, t.amount_cents
  FROM transactions t INDEXED BY idx_tx_target_running
  WHERE t.deleted_at IS NULL AND t.type = 'transfer'
    AND t.target_account_id IN (?, ?)
),
running AS (
  SELECT row_id, account_id,
         SUM(delta_cents) OVER (
           PARTITION BY account_id ORDER BY occurred_at, id
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
         ) AS balance_cents
  FROM deltas
)
SELECT r.row_id, t.id, r.account_id, r.balance_cents
FROM running r JOIN transactions t ON t.row_id = r.row_id
WHERE r.row_id IN (?, ?)
''',
        <Variable<Object>>[
          for (int i = 0; i < 4; i++) const Variable<String>('account'),
          for (int i = 0; i < 2; i++) Variable<int>(i + 1),
        ],
      );
      final String joined = lines.join('\n');
      expect(joined, contains('COVERING INDEX idx_tx_account_running'));
      expect(joined, contains('COVERING INDEX idx_tx_target_running'));
      expect(joined, contains('INTEGER PRIMARY KEY'));
      expect(joined, isNot(contains('SCAN transactions')));
    },
  );

  test('budget resolution uses the unique version index', () async {
    final List<String> lines = await plan(
      'SELECT * FROM budgets WHERE category_id = ? AND deleted_at IS NULL '
      'AND effective_month <= ? ORDER BY effective_month DESC LIMIT 1',
      <Variable<Object>>[
        const Variable<String>('category'),
        const Variable<String>('2026-12'),
      ],
    );
    expect(lines.join('\n'), contains('idx_budget_category_month'));
  });

  test('budget month list queries use version and category indexes', () async {
    final List<String> versions = await plan(
      'SELECT * FROM budgets WHERE deleted_at IS NULL '
      'AND effective_month <= ? ORDER BY category_id ASC, effective_month DESC',
      <Variable<Object>>[const Variable<String>('2026-12')],
    );
    expect(versions.join('\n'), contains('idx_budget_category_month'));

    final List<String> consumption = await plan(
      "SELECT COALESCE(SUM(CASE WHEN type = 'expense' THEN amount_cents "
      "ELSE -amount_cents END), 0) AS consumption_cents FROM transactions "
      'WHERE deleted_at IS NULL AND category_id = ? '
      "AND type IN ('expense','income') "
      'AND occurred_at >= ? AND occurred_at < ?',
      <Variable<Object>>[
        const Variable<String>('category'),
        const Variable<String>('2026-12-01T00:00'),
        const Variable<String>('2027-01-01T00:00'),
      ],
    );
    final String consumptionPlan = consumption.join('\n');
    expect(consumptionPlan, contains('idx_tx_category_occurred'));
    expect(consumptionPlan, isNot(contains('SCAN transactions')));

    final List<String> grouped = await plan(
      "SELECT category_id, SUM(CASE WHEN type = 'expense' "
      'THEN amount_cents ELSE -amount_cents END) AS consumption_cents '
      'FROM transactions WHERE deleted_at IS NULL '
      'AND category_id IN (?, ?) '
      "AND type IN ('expense','income') "
      'AND occurred_at >= ? AND occurred_at < ? GROUP BY category_id',
      <Variable<Object>>[
        const Variable<String>('category-1'),
        const Variable<String>('category-2'),
        const Variable<String>('2026-12-01T00:00'),
        const Variable<String>('2027-01-01T00:00'),
      ],
    );
    final String groupedPlan = grouped.join('\n');
    expect(groupedPlan, contains('idx_tx_category_occurred'));
    expect(groupedPlan, isNot(contains('SCAN transactions')));
  });

  test('recurring due rules use idx_recurring_due', () async {
    final List<String> lines = await plan(
      'SELECT * FROM recurring_rules WHERE deleted_at IS NULL AND paused = 0 '
      'AND next_due_date <= ? AND (end_date IS NULL OR next_due_date <= end_date) '
      'ORDER BY next_due_date, id',
      <Variable<Object>>[const Variable<String>('2026-12-31')],
    );
    expect(lines.join('\n'), contains('idx_recurring_due'));
    expect(
      lines.any((String line) => line.startsWith('SCAN recurring_rules')),
      isFalse,
    );
  });

  test('partial indexes use deleted_at IS NULL for active ledgers', () async {
    final List<QueryRow> rows = await db
        .customSelect(
          "SELECT name, sql FROM sqlite_master WHERE type = 'index' "
          "AND name IN ('idx_tx_occurred', 'idx_tx_account_running', "
          "'idx_tx_target_running', 'idx_tx_category_occurred', "
          "'idx_tx_type_occurred', 'idx_tx_import_dedupe', "
          "'idx_tx_import_batch', 'idx_budget_category_month')",
        )
        .get();
    expect(rows, hasLength(8));
    for (final QueryRow row in rows) {
      expect(
        row.read<String>('sql'),
        contains('WHERE deleted_at IS NULL'),
        reason: row.read<String>('name'),
      );
    }
  });

  test(
    'category and type filtered lists use their partial covering indexes',
    () async {
      final List<String> category = await plan(
        'SELECT t.* FROM transactions t WHERE t.deleted_at IS NULL '
        'AND t.category_id = ? '
        'ORDER BY t.occurred_at DESC, t.id DESC LIMIT 51',
        <Variable<Object>>[const Variable<String>('category')],
      );
      final String categoryPlan = category.join('\n');
      expect(categoryPlan, contains('idx_tx_category_occurred'));
      expect(categoryPlan, isNot(contains('SCAN transactions')));

      final List<String> type = await plan(
        "SELECT t.* FROM transactions t WHERE t.deleted_at IS NULL "
        "AND t.type = 'expense' "
        'ORDER BY t.occurred_at DESC, t.id DESC LIMIT 51',
      );
      final String typePlan = type.join('\n');
      expect(typePlan, contains('idx_tx_type_occurred'));
      expect(typePlan, isNot(contains('SCAN transactions')));
    },
  );

  test('FTS join uses the FTS virtual table and integer primary key', () async {
    final List<String> lines = await plan(
      'SELECT t.* FROM transactions t JOIN transactions_fts '
      'ON transactions_fts.rowid = t.row_id '
      'WHERE t.deleted_at IS NULL AND transactions_fts MATCH ? '
      'ORDER BY t.occurred_at DESC, t.id DESC LIMIT 51',
      <Variable<Object>>[const Variable<String>('foo*')],
    );
    final String joined = lines.join('\n');
    expect(joined, contains('transactions_fts VIRTUAL TABLE INDEX'));
    expect(joined, contains('INTEGER PRIMARY KEY'));
    expect(
      lines.any(
        (String line) =>
            line.startsWith('SCAN transactions') &&
            !line.contains('transactions_fts'),
      ),
      isFalse,
    );
  });

  test(
    'import dedupe, batch undo and recurring idempotency use indexes',
    () async {
      final List<String> dedupe = await plan(
        'SELECT * FROM transactions WHERE deleted_at IS NULL '
        'AND account_id = ? AND import_hash = ? AND import_occurrence = ? LIMIT 1',
        <Variable<Object>>[
          const Variable<String>('account'),
          const Variable<String>('hash'),
          const Variable<int>(0),
        ],
      );
      expect(dedupe.join('\n'), contains('idx_tx_import_dedupe'));

      final List<String> batch = await plan(
        'SELECT * FROM transactions WHERE deleted_at IS NULL '
        'AND import_batch_id = ?',
        <Variable<Object>>[const Variable<String>('batch')],
      );
      expect(batch.join('\n'), contains('idx_tx_import_batch'));

      final List<String> occurrence = await plan(
        'SELECT * FROM transactions WHERE recurring_rule_id = ? '
        'AND occurrence_date = ? LIMIT 1',
        <Variable<Object>>[
          const Variable<String>('rule'),
          const Variable<String>('2026-12-01'),
        ],
      );
      expect(occurrence.join('\n'), contains('idx_tx_recurring_occurrence'));
    },
  );
}
