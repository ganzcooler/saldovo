import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';

import '../../helpers/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DbFixture fx;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
  });

  tearDown(() => db.close());

  Future<void> insertAccount({
    String id = 'account-1',
    String name = 'Girokonto',
    String nameKey = 'girokonto',
    String type = 'asset',
    String icon = 'bank',
    int sortOrder = 0,
    Object? iban,
    Object? archivedAt,
  }) {
    return rawInsert(
      db,
      'INSERT INTO accounts (id, name, name_key, type, icon, sort_order, iban, archived_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      <Object?>[id, name, nameKey, type, icon, sortOrder, iban, archivedAt],
    );
  }

  Future<void> insertCategory({
    String id = 'category-1',
    String name = 'Lebensmittel',
    String nameKey = 'lebensmittel',
    String? color = '#1E5B45',
    Object? archivedAt,
  }) {
    return rawInsert(
      db,
      'INSERT INTO categories (id, name, name_key, icon, color, archived_at) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      <Object?>[id, name, nameKey, 'shopping_cart', color, archivedAt],
    );
  }

  Future<void> insertTransaction({
    String id = 'tx-1',
    String type = 'expense',
    int amountCents = 1000,
    String occurredAt = '2026-12-10T10:00',
    String accountId = 'account-1',
    String? targetAccountId,
    String? categoryId,
    String title = 'Buchung',
    String? payee,
    Object? importBatchId,
    Object? importHash,
    Object? importOccurrence,
    Object? recurringRuleId,
    Object? occurrenceDate,
    Object? deletedAt,
  }) {
    return rawInsert(
      db,
      'INSERT INTO transactions (id, type, amount_cents, occurred_at, account_id, '
      'target_account_id, category_id, title, payee, import_batch_id, import_hash, '
      'import_occurrence, recurring_rule_id, occurrence_date, deleted_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      <Object?>[
        id,
        type,
        amountCents,
        occurredAt,
        accountId,
        targetAccountId,
        categoryId,
        title,
        payee,
        importBatchId,
        importHash,
        importOccurrence,
        recurringRuleId,
        occurrenceDate,
        deletedAt,
      ],
    );
  }

  group('accounts constraints', () {
    test('validates name, key, type, icon, sort_order, iban and archive '
        'timestamp', () async {
      await insertAccount();
      await expectLater(
        insertAccount(id: 'a2', nameKey: 'other', name: '   '),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertAccount(id: 'a2', name: 'Andere', nameKey: 'girokonto'),
        throwsA(isA<SqliteException>()),
      );
      for (final String type in <String>['wallet', 'ASSET', '']) {
        await expectLater(
          insertAccount(id: 'bad-type-$type', nameKey: 'k-$type', type: type),
          throwsA(isA<SqliteException>()),
        );
      }
      await expectLater(
        insertAccount(id: 'bad-icon', nameKey: 'k-icon', icon: 'unknown'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertAccount(id: 'bad-order', nameKey: 'k-order', sortOrder: -1),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertAccount(
          id: 'bad-iban-1',
          nameKey: 'k-i1',
          iban: 'de89370400440532013000',
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertAccount(
          id: 'bad-iban-2',
          nameKey: 'k-i2',
          iban: 'DE89 3704 0044 0532 0130 00',
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertAccount(
          id: 'bad-iban-3',
          nameKey: 'k-i3',
          iban: '1234567890123456',
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertAccount(
          id: 'bad-arch',
          nameKey: 'k-arch',
          archivedAt: '2026-12-10T10:00:00Z',
        ),
        throwsA(isA<SqliteException>()),
      );
      await insertAccount(
        id: 'good-iban',
        nameKey: 'k-good',
        iban: 'DE89370400440532013000',
        archivedAt: '2026-12-10T10:00:00.000Z',
      );
      await expectLater(
        insertAccount(
          id: 'dup-iban',
          nameKey: 'k-dup',
          iban: 'DE89370400440532013000',
        ),
        throwsA(isA<SqliteException>()),
      );
      await insertAccount(id: 'null-iban-1', nameKey: 'k-null1');
      await insertAccount(id: 'null-iban-2', nameKey: 'k-null2');
    });
  });

  group('categories constraints', () {
    test('validates name, key, colour and archive timestamp', () async {
      await insertCategory();
      await expectLater(
        insertCategory(id: 'c2', nameKey: 'other', name: ''),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertCategory(id: 'c2', name: 'Andere', nameKey: 'lebensmittel'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertCategory(id: 'c2', nameKey: 'k2', color: '#GGGGGG'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertCategory(id: 'c2', nameKey: 'k2', color: 'red'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertCategory(
          id: 'c2',
          nameKey: 'k2',
          archivedAt: '2026-12-10T10:00:00.000Z ',
        ),
        throwsA(isA<SqliteException>()),
      );
      await insertCategory(
        id: 'c2',
        name: 'Andere',
        nameKey: 'andere',
        color: null,
        archivedAt: '2026-12-10T10:00:00.000Z',
      );
    });
  });

  group('transactions constraints', () {
    setUp(() async {
      await insertAccount(id: 'account-1');
      await insertAccount(
        id: 'account-2',
        name: 'Sparkonto',
        nameKey: 'sparkonto',
      );
      await insertCategory();
      await fx.addImportBatch(id: 'batch-1', accountId: 'account-1');
      await fx.addRecurringRule(
        id: 'rule-1',
        accountId: 'account-1',
        categoryId: 'category-1',
      );
    });

    test('enforces amounts, timestamps and title', () async {
      await insertTransaction();
      await expectLater(
        insertTransaction(id: 't2', type: 'adjustment', amountCents: 0),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(id: 't2', type: 'expense', amountCents: 0),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(id: 't2', type: 'expense', amountCents: -1),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(id: 't2', type: 'income', amountCents: -1),
        throwsA(isA<SqliteException>()),
      );
      await insertTransaction(
        id: 'adj',
        type: 'adjustment',
        amountCents: -500,
        categoryId: null,
      );
      for (final String occurredAt in <String>[
        '2026-12-10',
        '2026-12-10T10:00:00',
        '2026-12-10T1:00',
        '2026-12-10 10:00',
      ]) {
        await expectLater(
          insertTransaction(id: 'bad-$occurredAt', occurredAt: occurredAt),
          throwsA(isA<SqliteException>()),
        );
      }
      await expectLater(
        insertTransaction(id: 't2', title: '   '),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(id: 'tx-1'),
        throwsA(isA<SqliteException>()),
      );
    });

    test('enforces type-specific account, category, payee and deletion '
        'rules', () async {
      await insertTransaction(
        id: 'exp',
        categoryId: 'category-1',
        payee: 'Shop',
      );
      await expectLater(
        insertTransaction(id: 'tr-no-target', type: 'transfer'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(
          id: 'tr-self',
          type: 'transfer',
          targetAccountId: 'account-1',
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(
          id: 'tr-cat',
          type: 'transfer',
          targetAccountId: 'account-2',
          categoryId: 'category-1',
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(
          id: 'tr-payee',
          type: 'transfer',
          targetAccountId: 'account-2',
          payee: 'Shop',
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(id: 'exp-target', targetAccountId: 'account-2'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(
          id: 'adj-cat',
          type: 'adjustment',
          amountCents: 500,
          categoryId: 'category-1',
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(
          id: 'adj-payee',
          type: 'adjustment',
          amountCents: 500,
          payee: 'Shop',
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(
          id: 'adj-deleted',
          type: 'adjustment',
          amountCents: 500,
          deletedAt: '2026-12-10T10:00:00.000Z',
        ),
        throwsA(isA<SqliteException>()),
      );
      await insertTransaction(
        id: 'tr-ok',
        type: 'transfer',
        targetAccountId: 'account-2',
      );
      await insertTransaction(
        id: 'deleted-ok',
        deletedAt: '2026-12-10T10:00:00.000Z',
      );
      await expectLater(
        insertTransaction(id: 'bad-deleted', deletedAt: '2026-12-10T10:00:00Z'),
        throwsA(isA<SqliteException>()),
      );
    });

    test('enforces import and recurring field combinations', () async {
      const String hash64 =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      await expectLater(
        insertTransaction(id: 'imp-partial', importBatchId: 'batch-1'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(
          id: 'imp-short',
          importBatchId: 'batch-1',
          importHash: 'a' * 63,
          importOccurrence: 0,
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(
          id: 'imp-neg',
          importBatchId: 'batch-1',
          importHash: hash64,
          importOccurrence: -1,
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(
          id: 'imp-transfer',
          type: 'transfer',
          targetAccountId: 'account-2',
          importBatchId: 'batch-1',
          importHash: hash64,
          importOccurrence: 0,
        ),
        throwsA(isA<SqliteException>()),
      );
      await insertTransaction(
        id: 'imp-ok',
        importBatchId: 'batch-1',
        importHash: hash64,
        importOccurrence: 0,
      );
      await expectLater(
        insertTransaction(id: 'rec-partial', recurringRuleId: 'rule-1'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(
          id: 'rec-adj',
          type: 'adjustment',
          amountCents: 500,
          recurringRuleId: 'rule-1',
          occurrenceDate: '2026-12-10',
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(
          id: 'rec-bad-date',
          recurringRuleId: 'rule-1',
          occurrenceDate: '10.12.2026',
        ),
        throwsA(isA<SqliteException>()),
      );
      await insertTransaction(
        id: 'rec-ok',
        recurringRuleId: 'rule-1',
        occurrenceDate: '2026-12-10',
      );
    });

    test('enforces foreign keys with RESTRICT', () async {
      await expectLater(
        insertTransaction(id: 'no-account', accountId: 'missing'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(id: 'no-cat', categoryId: 'missing'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertTransaction(
          id: 'no-target',
          type: 'transfer',
          targetAccountId: 'missing',
        ),
        throwsA(isA<SqliteException>()),
      );
      await insertTransaction();
      await expectLater(
        rawInsert(db, 'DELETE FROM accounts WHERE id = ?', <Object?>[
          'account-1',
        ]),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('recurring rules, budgets, imports and preferences constraints', () {
    setUp(() async {
      await insertAccount();
      await insertAccount(
        id: 'account-2',
        name: 'Kreditkarte',
        nameKey: 'kreditkarte',
      );
      await insertCategory();
    });

    Future<void> insertRule({
      String id = 'rule-1',
      String type = 'expense',
      int amountCents = 2000,
      String accountId = 'account-1',
      String? targetAccountId,
      String? categoryId,
      int intervalMonths = 1,
      String startDate = '2026-01-31',
      int anchorMonth = 1,
      int anchorDay = 31,
      String? endDate,
      String nextDueDate = '2026-01-31',
      String? lastHandledDate,
      Object? paused = 0,
      Object? deletedAt,
    }) {
      return rawInsert(
        db,
        'INSERT INTO recurring_rules (id, type, amount_cents, account_id, '
        'target_account_id, category_id, title, payee, note, interval_months, '
        'start_date, anchor_month, anchor_day, end_date, next_due_date, '
        'last_handled_date, paused, deleted_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        <Object?>[
          id,
          type,
          amountCents,
          accountId,
          targetAccountId,
          categoryId,
          'Regel',
          null,
          null,
          intervalMonths,
          startDate,
          anchorMonth,
          anchorDay,
          endDate,
          nextDueDate,
          lastHandledDate,
          paused,
          deletedAt,
        ],
      );
    }

    test(
      'recurring rules enforce schedule, type and date invariants',
      () async {
        await insertRule();
        await expectLater(
          insertRule(id: 'r2', type: 'adjustment'),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(id: 'r2', amountCents: 0),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(id: 'r2', type: 'transfer'),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(id: 'r2', type: 'transfer', targetAccountId: 'account-1'),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(id: 'r2', type: 'expense', targetAccountId: 'account-2'),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(
            id: 'r2',
            type: 'transfer',
            targetAccountId: 'account-2',
            categoryId: 'category-1',
          ),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(id: 'r2', intervalMonths: 0),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(id: 'r2', intervalMonths: 13),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(id: 'r2', anchorMonth: 13),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(id: 'r2', anchorDay: 32),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(id: 'r2', startDate: '31.01.2026'),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(
            id: 'r2',
            startDate: '2026-02-01',
            nextDueDate: '2026-02-01',
            endDate: '2026-01-31',
          ),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(id: 'r2', nextDueDate: '2026-01-30'),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(
            id: 'r2',
            nextDueDate: '2026-02-28',
            lastHandledDate: '2026-02-28',
          ),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(id: 'r2', paused: 2),
          throwsA(isA<SqliteException>()),
        );
        await expectLater(
          insertRule(id: 'r2', deletedAt: '2026-01-01T00:00:00Z'),
          throwsA(isA<SqliteException>()),
        );
        await insertRule(
          id: 'r-transfer',
          type: 'transfer',
          targetAccountId: 'account-2',
          nextDueDate: '2026-03-01',
          startDate: '2026-01-01',
          endDate: '2026-02-01',
          lastHandledDate: '2026-02-01',
        );
      },
    );

    test('budgets enforce amount, month, unique active version and soft '
        'delete recreation', () async {
      Future<void> insertBudget({
        String id = 'budget-1',
        int amountCents = 50000,
        String effectiveMonth = '2026-12',
        Object? deletedAt,
      }) {
        return rawInsert(
          db,
          'INSERT INTO budgets (id, category_id, amount_cents, effective_month, deleted_at) '
          'VALUES (?, ?, ?, ?, ?)',
          <Object?>[id, 'category-1', amountCents, effectiveMonth, deletedAt],
        );
      }

      await insertBudget();
      await expectLater(
        insertBudget(id: 'b2', amountCents: 0, effectiveMonth: '2027-01'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertBudget(id: 'b2', effectiveMonth: '2026-1'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertBudget(id: 'b2'),
        throwsA(isA<SqliteException>()),
      );
      await insertBudget(id: 'b2', effectiveMonth: '2027-01');
      await rawInsert(
        db,
        'UPDATE budgets SET deleted_at = ? WHERE id = ?',
        <Object?>['2026-12-10T10:00:00.000Z', 'budget-1'],
      );
      await insertBudget(id: 'b3');
      await insertBudget(id: 'b4', deletedAt: '2026-12-10T10:00:00.000Z');
    });

    test('import batches and problems validate metadata and cascade problems', () async {
      Future<void> insertBatch({
        String id = 'batch-1',
        String? fileSha256,
        int fileSize = 1024,
        String importedAt = '2026-12-01T12:00:00.000Z',
        String status = 'committed',
        Object? undoneAt,
        int sumExpenseCents = 0,
      }) {
        return rawInsert(
          db,
          'INSERT INTO import_batches (id, account_id, file_name, file_sha256, '
          'file_size, imported_at, status, mapping_snapshot, rows_total, '
          'rows_imported, rows_duplicate, rows_skipped, rows_warning, rows_error, '
          'sum_expense_cents, sum_income_cents, undone_at) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          <Object?>[
            id,
            'account-1',
            'umsatz.csv',
            fileSha256 ?? 'a' * 64,
            fileSize,
            importedAt,
            status,
            '{}',
            1,
            1,
            0,
            0,
            0,
            0,
            sumExpenseCents,
            0,
            undoneAt,
          ],
        );
      }

      await insertBatch();
      await expectLater(
        insertBatch(id: 'batch-2', fileSha256: 'a' * 63),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertBatch(id: 'batch-2', fileSize: 20971521),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertBatch(id: 'batch-2', importedAt: '2026-12-01T12:00:00Z'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertBatch(id: 'batch-2', status: 'other'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertBatch(id: 'batch-2', sumExpenseCents: -1),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertBatch(id: 'batch-2', status: 'undone'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertBatch(
          id: 'batch-2',
          status: 'committed',
          undoneAt: '2026-12-01T13:00:00.000Z',
        ),
        throwsA(isA<SqliteException>()),
      );
      await insertBatch(
        id: 'batch-undone',
        status: 'undone',
        undoneAt: '2026-12-01T13:00:00.000Z',
      );

      Future<void> insertProblem({
        String id = 'problem-1',
        String batchId = 'batch-1',
        Object? rowNumber = 1,
        String severity = 'warning',
      }) {
        return rawInsert(
          db,
          'INSERT INTO import_problems (id, import_batch_id, row_number, severity, code, message) '
          'VALUES (?, ?, ?, ?, ?, ?)',
          <Object?>[id, batchId, rowNumber, severity, 'code', 'message'],
        );
      }

      await insertProblem();
      await expectLater(
        insertProblem(id: 'p2', rowNumber: 0),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertProblem(id: 'p2', severity: 'fatal'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        insertProblem(id: 'p2', batchId: 'missing'),
        throwsA(isA<SqliteException>()),
      );
      await rawInsert(db, 'DELETE FROM import_batches WHERE id = ?', <Object?>[
        'batch-1',
      ]);
      expect(
        (await db.select(db.importProblems).get()).where(
          (problem) => problem.importBatchId == 'batch-1',
        ),
        isEmpty,
      );
    });

    test('user preferences enforce single row and allowed values', () async {
      await rawInsert(db, 'INSERT INTO user_preferences (id) VALUES (1)');
      final UserPreferencesRow row = await db
          .select(db.userPreferencesTable)
          .getSingle();
      expect(row.themeMode, 'system');
      expect(row.textScale, 1.0);
      expect(row.onboardingCompleted, isFalse);

      await expectLater(
        rawInsert(db, 'INSERT INTO user_preferences (id) VALUES (2)'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        rawInsert(
          db,
          'UPDATE user_preferences SET theme_mode = ? WHERE id = 1',
          <Object?>['sepia'],
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        rawInsert(
          db,
          'UPDATE user_preferences SET text_scale = ? WHERE id = 1',
          <Object?>[1.5],
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        rawInsert(
          db,
          'UPDATE user_preferences SET onboarding_completed = ? WHERE id = 1',
          <Object?>[2],
        ),
        throwsA(isA<SqliteException>()),
      );
    });
  });
}
