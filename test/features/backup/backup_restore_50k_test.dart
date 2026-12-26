import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/backup/data/drift_backup_restore_store.dart';
import 'package:saldovo/features/backup/data/drift_backup_snapshot_reader.dart';
import 'package:saldovo/features/backup/data/restore_file_system.dart';
import 'package:saldovo/features/backup/domain/backup_crypto.dart';
import 'package:saldovo/features/backup/domain/backup_format.dart';
import 'package:saldovo/features/backup/domain/backup_payload_validation.dart';
import 'package:saldovo/features/backup/domain/backup_restore_models.dart';
import 'package:saldovo/features/backup/domain/backup_snapshot.dart';
import 'package:saldovo/features/import/domain/import_models.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/domain/user_preferences.dart';

import '../../helpers/backup_fakes.dart';
import '../../helpers/database_fixture.dart';

const String _passphrase = 'correct horse battery staple';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    '50k restore round-trip keeps soft-deletes, archives, budgets, transfers, '
    'rules, imports and preferences and rebuilds FTS',
    () async {
      final AppDatabase source = AppDatabase(NativeDatabase.memory());
      addTearDown(source.close);
      final DbFixture fx = DbFixture(source);
      const String account1 = '01900000-0000-7000-8000-000000000001';
      const String account2 = '01900000-0000-7000-8000-000000000002';
      const String category = '01900000-0000-7000-8000-000000000003';
      const String ruleId = '01900000-0000-7000-8000-000000000004';
      const String batchId = '01900000-0000-7000-8000-000000000005';
      await fx.addAccount(
        id: account1,
        name: 'Archivkonto',
        archivedAt: DateTime.utc(2026, 11, 1),
      );
      await fx.addAccount(id: account2, name: 'Sparkonto', sortOrder: 1);
      await fx.addCategory(
        id: category,
        name: 'Altkategorie',
        archivedAt: DateTime.utc(2026, 10, 1),
      );
      await fx.addBudget(
        id: '01900000-0000-7000-8000-000000000006',
        categoryId: category,
        effectiveMonth: '2026-01',
      );
      await fx.addBudget(
        id: '01900000-0000-7000-8000-000000000007',
        categoryId: category,
        effectiveMonth: '2026-06',
        deletedAt: DateTime.utc(2026, 6, 1),
      );
      await fx.addRecurringRule(
        id: ruleId,
        accountId: account1,
        categoryId: category,
        paused: true,
        startDate: '2026-01-01',
        nextDueDate: '2026-01-01',
      );
      await fx.addRecurringRule(
        id: '01900000-0000-7000-8000-000000000008',
        accountId: account1,
        categoryId: category,
        deletedAt: DateTime.utc(2026, 5, 1),
        startDate: '2026-01-01',
        nextDueDate: '2026-01-01',
      );
      await fx.addImportBatch(
        id: batchId,
        accountId: account1,
        status: ImportBatchStatus.undone,
        undoneAt: DateTime.utc(2026, 12, 2),
      );
      await rawInsert(
        source,
        'INSERT INTO import_problems '
        '(id, import_batch_id, row_number, severity, code, message, raw_excerpt) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        <Object?>[
          '01900000-0000-7000-8000-000000000009',
          batchId,
          3,
          'warning',
          'DATE_FALLBACK',
          'Datum unklar',
          '03.12.2026;Markt',
        ],
      );
      await rawInsert(
        source,
        'INSERT INTO import_mapping_templates '
        '(id, header_signature, mapping_snapshot, fallback_category_id) '
        'VALUES (?, ?, ?, ?)',
        <Object?>[
          '01900000-0000-7000-8000-000000000010',
          'date|amount|title',
          '{"formatVersion":1}',
          category,
        ],
      );
      await DriftUserPreferencesRepository(source)
          .setThemeMode(AppThemeMode.dark);
      await DriftUserPreferencesRepository(source).setTextScale(largeTextScale);
      await DriftUserPreferencesRepository(source).setOnboardingCompleted(true);

      const int count = 50000;
      await source.batch((Batch batch) {
        for (int i = 0; i < count; i++) {
          final bool transfer = i % 13 == 0 && i != 0;
          final bool income = !transfer && i % 7 == 0;
          final int year = 2017 + (i ~/ 5000);
          final String month = ((i % 12) + 1).toString().padLeft(2, '0');
          final String day = ((i % 28) + 1).toString().padLeft(2, '0');
          final String title = transfer ? 'Umbuchung $i' : 'Buchung $i';
          batch.insert(
            source.transactions,
            TransactionsCompanion.insert(
              id:
                  '01900000-0000-7000-8000-'
                  '${(100000 + i).toString().padLeft(12, '0')}',
              type: transfer
                  ? 'transfer'
                  : income
                  ? 'income'
                  : 'expense',
              amountCents: 100 + i % 5000,
              occurredAt: '$year-$month-${day}T10:00',
              accountId: account1,
              targetAccountId: Value(transfer ? account2 : null),
              categoryId: Value(transfer ? null : category),
              title: title,
              deletedAt: Value(
                i % 1000 == 0 ? '2026-01-01T00:00:00.000Z' : null,
              ),
              recurringRuleId: Value(i == 0 ? ruleId : null),
              occurrenceDate: Value(i == 0 ? '2026-01-01' : null),
            ),
          );
        }
      });

      final BackupSnapshot snapshot = await DriftBackupSnapshotReader(source)
          .readSnapshot();
      expect(snapshot.counts['transactions'], count);
      final EncryptedBackup encrypted = await encryptBackupFile(
        snapshot: snapshot,
        metadata: sampleBackupMetadata(
          at: DateTime.utc(2026, 12, 25, 10, 15),
          schemaVersion: AppDatabase.currentSchemaVersion,
        ),
        passphrase: _passphrase,
        profile: BackupKdfProfile.minimum,
      );
      expect(
        encrypted.bytes.length,
        lessThanOrEqualTo(BackupFormat.maxBackupFileBytes),
      );
      final DecodedBackupFile decoded = await decryptBackupFile(
        bytes: encrypted.bytes,
        passphrase: _passphrase,
      );
      final ValidatedBackupPayload validated = validateBackupPayload(
        decoded.payload,
      );
      final RestorePlan plan = RestorePlan(
        preview: BackupHeaderPreview.fromHeader(decoded.header),
        tables: validated.tables,
        counts: validated.counts,
        sourceBytes: encrypted.bytes.length,
      );

      final Directory temp = await Directory.systemTemp.createTemp(
        'saldovo-restore-50k-',
      );
      AppDatabase? activeDb;
      addTearDown(() async {
        try {
          await activeDb?.close();
        } on Object {
          // Already closed/replaced.
        }
        if (await temp.exists()) {
          await temp.delete(recursive: true);
        }
      });
      final File liveFile = File(p.join(temp.path, 'saldovo.sqlite'));
      final AppDatabase live = AppDatabase.open(liveFile);
      activeDb = live;
      await DbFixture(live)
          .addAccount(id: '01900000-0000-7000-8000-999999999999', name: 'Alt');
      final RestoreFileSystem fs = RestoreFileSystem(
        supportDirectory: () async => temp,
      );
      final DriftBackupRestoreStore store = DriftBackupRestoreStore(
        fileSystem: fs,
        readLiveDatabase: () async => activeDb!,
        onDatabaseReplaced: (AppDatabase db) async {
          activeDb = db;
        },
      );
      final RestoreExecutionOutcome outcome = await store.restore(
        plan,
        cancelToken: BackupRestoreCancelToken(),
        onPhase: (RestorePhase phase) {},
      );
      expect(outcome.counts['transactions'], count);
      final AppDatabase restored = activeDb!;
      expect(await restored.select(restored.accounts).get(), hasLength(2));
      expect(await restored.select(restored.categories).get(), hasLength(1));
      expect(
        (await restored
                .customSelect('SELECT COUNT(*) AS c FROM transactions')
                .getSingle())
            .read<int>('c'),
        count,
      );
      expect(await restored.select(restored.budgets).get(), hasLength(2));
      expect(
        await restored.select(restored.recurringRules).get(),
        hasLength(2),
      );
      expect(await restored.select(restored.importBatches).get(), hasLength(1));
      expect(
        await restored.select(restored.importProblems).get(),
        hasLength(1),
      );
      expect(
        await restored.select(restored.importMappingTemplates).get(),
        hasLength(1),
      );
      final UserPreferencesRow prefs = await restored
          .select(restored.userPreferencesTable)
          .getSingle();
      expect(prefs.themeMode, 'dark');
      expect(prefs.textScale, largeTextScale);
      final List<QueryRow> deleted = await restored
          .customSelect(
            'SELECT COUNT(*) AS c FROM transactions WHERE deleted_at IS NOT NULL',
          )
          .get();
      expect(deleted.single.read<int>('c'), count ~/ 1000);
      final List<QueryRow> transfers = await restored
          .customSelect(
            "SELECT COUNT(*) AS c FROM transactions WHERE type = 'transfer'",
          )
          .get();
      expect(transfers.single.read<int>('c'), greaterThan(0));
      final List<QueryRow> fts = await restored
          .customSelect(
            "SELECT rowid FROM transactions_fts "
            "WHERE transactions_fts MATCH 'Buchung 49999'",
          )
          .get();
      expect(fts, isNotEmpty);
      final RestorePaths paths = await fs.paths();
      expect(File(paths.journal).existsSync(), isFalse);
      expect(File(paths.staged).existsSync(), isFalse);
      expect(File(paths.backup).existsSync(), isFalse);
    },
    timeout: const Timeout(Duration(minutes: 4)),
    tags: 'benchmark',
  );
}
