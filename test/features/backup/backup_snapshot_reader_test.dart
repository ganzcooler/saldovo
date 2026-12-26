import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/backup/data/drift_backup_snapshot_reader.dart';
import 'package:saldovo/features/backup/domain/backup_snapshot.dart';
import 'package:saldovo/features/import/domain/import_models.dart';

import '../../helpers/database_fixture.dart';

void main() {
  test('empty database exports all logical tables with zero counts', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final BackupSnapshot snapshot = await DriftBackupSnapshotReader(db)
        .readSnapshot();
    expect(snapshot.tables.keys, backupPayloadTableKeys);
    expect(snapshot.counts.values, everyElement(0));
    expect(
      await DriftBackupSnapshotReader(db).estimatedDatabaseBytes(),
      greaterThan(0),
    );
  });

  test('snapshot includes soft deletes, archives, budget versions, snapshots '
      'and stays free of row_id/FTS data', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final DbFixture fx = DbFixture(db);
    final archivedAccount = await fx.addAccount(
      name: 'Altes Konto',
      archivedAt: DateTime.utc(2026, 11, 1, 8, 30),
    );
    final category = await fx.addCategory(
      name: 'Lebensmittel',
      archivedAt: DateTime.utc(2026, 10, 1),
    );
    final transaction = await fx.addTransaction(
      accountId: archivedAccount.id,
      categoryId: category.id,
      title: 'Gelöschte Buchung',
      amountCents: 999,
      deletedAt: DateTime.utc(2026, 12, 1),
    );
    await fx.addBudget(
      categoryId: category.id,
      amountCents: 50000,
      effectiveMonth: '2026-01',
    );
    final deletedBudget = await fx.addBudget(
      categoryId: category.id,
      amountCents: 60000,
      effectiveMonth: '2026-06',
      deletedAt: DateTime.utc(2026, 6, 1),
    );
    final pausedRule = await fx.addRecurringRule(
      accountId: archivedAccount.id,
      categoryId: category.id,
      paused: true,
      startDate: '2026-01-01',
      anchorMonth: 1,
      anchorDay: 1,
      nextDueDate: '2026-01-01',
    );
    final deletedRule = await fx.addRecurringRule(
      accountId: archivedAccount.id,
      categoryId: category.id,
      deletedAt: DateTime.utc(2026, 5, 1),
      startDate: '2026-01-01',
      anchorMonth: 1,
      anchorDay: 1,
      nextDueDate: '2026-01-01',
    );
    final batch = await fx.addImportBatch(
      accountId: archivedAccount.id,
      status: ImportBatchStatus.undone,
      undoneAt: DateTime.utc(2026, 12, 2),
    );
    await rawInsert(
      db,
      'INSERT INTO import_problems '
      '(id, import_batch_id, row_number, severity, code, message, raw_excerpt) '
      'VALUES (?, ?, ?, ?, ?, ?, ?)',
      <Object?>[
        '01900000-0000-7000-8000-000000000010',
        batch.id,
        3,
        'warning',
        'DATE_FALLBACK',
        'Datum unklar',
        '03.12.2026;Markt',
      ],
    );
    await rawInsert(
      db,
      'INSERT INTO import_mapping_templates '
      '(id, header_signature, mapping_snapshot, fallback_category_id) '
      'VALUES (?, ?, ?, ?)',
      <Object?>[
        '01900000-0000-7000-8000-000000000011',
        'date|amount|title',
        '{"formatVersion":1,"raw":"snapshot"}',
        category.id,
      ],
    );
    await rawInsert(
      db,
      'INSERT INTO user_preferences '
      '(id, theme_mode, text_scale, onboarding_completed) '
      'VALUES (1, ?, ?, 1)',
      <Object?>['dark', 1.24],
    );

    final BackupSnapshot snapshot = await DriftBackupSnapshotReader(db)
        .readSnapshot();
    expect(snapshot.counts, <String, int>{
      'accounts': 1,
      'categories': 1,
      'transactions': 1,
      'budgets': 2,
      'recurringRules': 2,
      'importBatches': 1,
      'importProblems': 1,
      'importMappingTemplates': 1,
      'userPreferences': 1,
    });

    final Map<String, Object?> account = snapshot.tables['accounts']!.single;
    expect(account['archived_at'], '2026-11-01T08:30:00.000Z');
    final Map<String, Object?> tx = snapshot.tables['transactions']!.single;
    expect(tx.keys, isNot(contains('row_id')));
    expect(tx['id'], transaction.id);
    expect(tx['deleted_at'], '2026-12-01T00:00:00.000Z');
    expect(tx['title'], 'Gelöschte Buchung');

    expect(
      snapshot.tables['budgets']!.map((Map<String, Object?> r) => r['id']),
      containsAll(<String>[deletedBudget.id]),
    );
    expect(
      snapshot.tables['budgets']!.last['deleted_at'],
      '2026-06-01T00:00:00.000Z',
    );
    final Map<String, Object?> paused = snapshot.tables['recurringRules']!
        .firstWhere((Map<String, Object?> r) => r['id'] == pausedRule.id);
    expect(paused['paused'], isTrue);
    final Map<String, Object?> deleted = snapshot.tables['recurringRules']!
        .firstWhere((Map<String, Object?> r) => r['id'] == deletedRule.id);
    expect(deleted['deleted_at'], '2026-05-01T00:00:00.000Z');

    final Map<String, Object?> batchRow =
        snapshot.tables['importBatches']!.single;
    expect(batchRow['mapping_snapshot'], '{"formatVersion":1}');
    expect(batchRow['status'], 'undone');
    expect(batchRow['undone_at'], '2026-12-02T00:00:00.000Z');
    expect(
      snapshot.tables['importProblems']!.single['raw_excerpt'],
      '03.12.2026;Markt',
    );
    expect(
      snapshot.tables['importMappingTemplates']!.single['mapping_snapshot'],
      '{"formatVersion":1,"raw":"snapshot"}',
    );
    final Map<String, Object?> prefs =
        snapshot.tables['userPreferences']!.single;
    expect(prefs['theme_mode'], 'dark');
    expect(prefs['text_scale'], 1.24);
    expect(prefs['onboarding_completed'], isTrue);
    expect(snapshot.tables.keys, isNot(contains('transactions_fts')));
  });
}
