import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/backup/data/drift_backup_restore_store.dart';
import 'package:saldovo/features/backup/data/drift_backup_snapshot_reader.dart';
import 'package:saldovo/features/backup/data/drift_restore_journal_recovery.dart';
import 'package:saldovo/features/backup/data/restore_file_system.dart';
import 'package:saldovo/features/backup/domain/backup_crypto.dart';
import 'package:saldovo/features/backup/domain/backup_format.dart';
import 'package:saldovo/features/backup/domain/backup_payload_validation.dart';
import 'package:saldovo/features/backup/domain/backup_restore_models.dart';
import 'package:saldovo/features/backup/domain/backup_snapshot.dart';
import 'package:saldovo/features/backup/domain/restore_journal.dart';
import 'package:saldovo/features/import/domain/import_models.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saldovo/features/settings/domain/user_preferences.dart';

import '../../helpers/backup_fakes.dart';
import '../../helpers/database_fixture.dart';
import '../../helpers/restore_fakes.dart';

const String _passphrase = 'correct horse battery staple';

Future<RestorePlan> _planFromDatabase(AppDatabase db, {DateTime? at}) async {
  final BackupSnapshot snapshot = await DriftBackupSnapshotReader(db)
      .readSnapshot();
  final DateTime now = at ?? DateTime.utc(2026, 12, 25, 10, 15);
  final EncryptedBackup encrypted = await encryptBackupFile(
    snapshot: snapshot,
    metadata: sampleBackupMetadata(at: now),
    passphrase: _passphrase,
    profile: BackupKdfProfile.minimum,
  );
  final DecodedBackupFile decoded = await decryptBackupFile(
    bytes: encrypted.bytes,
    passphrase: _passphrase,
  );
  final ValidatedBackupPayload validated = validateBackupPayload(
    decoded.payload,
  );
  return RestorePlan(
    preview: BackupHeaderPreview.fromHeader(decoded.header),
    tables: validated.tables,
    counts: validated.counts,
    sourceBytes: encrypted.bytes.length,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temp;
  AppDatabase? activeDb;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('saldovo-restore-store-');
    activeDb = null;
  });

  tearDown(() async {
    try {
      await activeDb?.close();
    } on Object {
      // Already closed/replaced.
    }
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  test('stages, verifies and atomically swaps all logical data including '
      'soft-deletes, archives, budgets, rules, imports and preferences', () async {
    final File sourceFile = File(p.join(temp.path, 'source.sqlite'));
    final AppDatabase source = AppDatabase.open(sourceFile);
    final DbFixture fx = DbFixture(source);
    const String accountId = '01900000-0000-7000-8000-000000000101';
    const String secondAccountId = '01900000-0000-7000-8000-000000000102';
    const String categoryId = '01900000-0000-7000-8000-000000000103';
    final account = await fx.addAccount(
      id: accountId,
      name: 'Girokonto',
      archivedAt: DateTime.utc(2026, 11, 1),
    );
    final second = await fx.addAccount(
      id: secondAccountId,
      name: 'Sparkonto',
      sortOrder: 1,
    );
    final category = await fx.addCategory(
      id: categoryId,
      name: 'Lebensmittel',
      archivedAt: DateTime.utc(2026, 10, 1),
    );
    await fx.addTransaction(
      id: '01900000-0000-7000-8000-000000000104',
      accountId: account.id,
      categoryId: category.id,
      title: 'Gelöschte Buchung',
      amountCents: 999,
      deletedAt: DateTime.utc(2026, 12, 1),
    );
    await fx.addTransaction(
      id: '01900000-0000-7000-8000-000000000105',
      type: TransactionType.transfer,
      accountId: account.id,
      targetAccountId: second.id,
      amountCents: 5000,
      title: 'Umbuchung',
      occurredAt: '2026-12-02T09:30',
    );
    await fx.addTransaction(
      id: '01900000-0000-7000-8000-000000000106',
      type: TransactionType.adjustment,
      accountId: account.id,
      amountCents: 12345,
      title: 'Anfangsbestand',
      occurredAt: '2026-01-01T00:00',
    );
    await fx.addBudget(
      id: '01900000-0000-7000-8000-000000000107',
      categoryId: category.id,
      effectiveMonth: '2026-01',
    );
    await fx.addBudget(
      id: '01900000-0000-7000-8000-000000000108',
      categoryId: category.id,
      effectiveMonth: '2026-06',
      deletedAt: DateTime.utc(2026, 6, 1),
    );
    await fx.addRecurringRule(
      id: '01900000-0000-7000-8000-000000000109',
      accountId: account.id,
      categoryId: category.id,
      paused: true,
      startDate: '2026-01-01',
      nextDueDate: '2026-01-01',
    );
    await fx.addRecurringRule(
      id: '01900000-0000-7000-8000-000000000110',
      accountId: account.id,
      categoryId: category.id,
      deletedAt: DateTime.utc(2026, 5, 1),
      startDate: '2026-01-01',
      nextDueDate: '2026-01-01',
    );
    final batch = await fx.addImportBatch(
      id: '01900000-0000-7000-8000-000000000112',
      accountId: account.id,
      status: ImportBatchStatus.undone,
      undoneAt: DateTime.utc(2026, 12, 2),
    );
    await rawInsert(
      source,
      'INSERT INTO import_problems '
      '(id, import_batch_id, row_number, severity, code, message, raw_excerpt) '
      'VALUES (?, ?, ?, ?, ?, ?, ?)',
      <Object?>[
        '01900000-0000-7000-8000-000000000113',
        batch.id,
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
        '01900000-0000-7000-8000-000000000114',
        'date|amount|title',
        '{"formatVersion":1}',
        category.id,
      ],
    );
    await DriftUserPreferencesRepository(source)
        .setThemeMode(AppThemeMode.dark);
    await DriftUserPreferencesRepository(source).setTextScale(largeTextScale);
    await DriftUserPreferencesRepository(source).setOnboardingCompleted(true);

    final RestorePlan plan = await _planFromDatabase(source);
    await source.close();
    SharedPreferences.setMockInitialValues(<String, Object>{
      'app_lock_enabled': true,
      'app_lock_timeout_seconds': 300,
      'last_backup_at': '2026-12-20T10:00:00.000Z',
      'reset_pending': true,
    });

    final File liveFile = File(p.join(temp.path, AppDatabaseFileNames.live));
    final AppDatabase oldLive = AppDatabase.open(liveFile);
    activeDb = oldLive;
    final oldFx = DbFixture(oldLive);
    await oldFx.addAccount(
      id: '01900000-0000-7000-8000-999999999999',
      name: 'Altes Konto',
    );

    final RestoreFileSystem fs = RestoreFileSystem(
      supportDirectory: () async => temp,
    );
    final DriftBackupRestoreStore store = DriftBackupRestoreStore(
      fileSystem: fs,
      readLiveDatabase: () async => activeDb!,
      onDatabaseReplaced: (AppDatabase db) async {
        activeDb = db;
      },
      clock: () => DateTime.utc(2026, 12, 25, 11),
    );
    expect(await store.hasExistingData(), isTrue);

    final RestoreExecutionOutcome outcome = await store.restore(
      plan,
      cancelToken: BackupRestoreCancelToken(),
      onPhase: (RestorePhase phase) {},
    );
    expect(outcome.counts['transactions'], 3);
    expect(activeDb, isNot(same(oldLive)));

    final AppDatabase restored = activeDb!;
    final accounts = await restored.select(restored.accounts).get();
    expect(
      accounts.map((r) => r.name),
      containsAll(<String>['Girokonto', 'Sparkonto']),
    );
    expect(accounts.map((r) => r.name), isNot(contains('Altes Konto')));
    expect(
      accounts.firstWhere((r) => r.name == 'Girokonto').archivedAt,
      '2026-11-01T00:00:00.000Z',
    );
    final transactions = await restored.select(restored.transactions).get();
    expect(transactions, hasLength(3));
    expect(
      transactions.where((t) => t.deletedAt != null).single.title,
      'Gelöschte Buchung',
    );
    expect(
      transactions.where((t) => t.type == 'transfer').single.targetAccountId,
      secondAccountId,
    );
    expect(
      transactions.where((t) => t.type == 'adjustment').single.amountCents,
      12345,
    );
    expect(await restored.select(restored.budgets).get(), hasLength(2));
    expect(await restored.select(restored.recurringRules).get(), hasLength(2));
    expect(await restored.select(restored.importBatches).get(), hasLength(1));
    expect(await restored.select(restored.importProblems).get(), hasLength(1));
    expect(
      await restored.select(restored.importMappingTemplates).get(),
      hasLength(1),
    );
    final prefs = await restored
        .select(restored.userPreferencesTable)
        .getSingle();
    expect(prefs.themeMode, 'dark');
    expect(prefs.textScale, largeTextScale);
    expect(prefs.onboardingCompleted, isTrue);
    final results = await restored
        .customSelect(
          "SELECT rowid FROM transactions_fts WHERE transactions_fts MATCH 'Gelöschte'",
        )
        .get();
    expect(results, isNotEmpty);

    final RestorePaths paths = await fs.paths();
    expect(File(paths.journal).existsSync(), isFalse);
    expect(File(paths.staged).existsSync(), isFalse);
    expect(File(paths.backup).existsSync(), isFalse);

    final SharedPreferences devicePrefs = await SharedPreferences.getInstance();
    expect(devicePrefs.getBool('app_lock_enabled'), isTrue);
    expect(devicePrefs.getInt('app_lock_timeout_seconds'), 300);
    expect(devicePrefs.getString('last_backup_at'), '2026-12-20T10:00:00.000Z');
    expect(devicePrefs.getBool('reset_pending'), isTrue);
  });

  test(
    'constraint failure before swap keeps live data and cleans staging',
    () async {
      final File liveFile = File(p.join(temp.path, AppDatabaseFileNames.live));
      final AppDatabase live = AppDatabase.open(liveFile);
      activeDb = live;
      final DbFixture fx = DbFixture(live);
      const String accountId = '01900000-0000-7000-8000-000000000201';
      await fx.addAccount(id: accountId, name: 'Alt');
      final RestorePlan validPlan = await _planFromDatabase(live);

      // Create a payload with duplicate account names (UNIQUE name_key).
      final Map<String, Object?> payload = buildBackupPayload(
        metadata: sampleBackupMetadata(),
        snapshot: BackupSnapshot(
          tables: <String, List<Map<String, Object?>>>{
            for (final MapEntry<String, List<Map<String, Object?>>> entry
                in validPlan.tables.entries)
              entry.key: <Map<String, Object?>>[
                for (final Map<String, Object?> row in entry.value)
                  Map<String, Object?>.from(row),
              ],
          },
        ),
      );
      final Map<String, Object?> data =
          payload['data']! as Map<String, Object?>;
      final List<Object?> accounts = data['accounts']! as List<Object?>;
      final Map<String, Object?> duplicate = Map<String, Object?>.from(
        accounts.single! as Map<String, Object?>,
      );
      duplicate['id'] = '01900000-0000-7000-8000-000000000202';
      accounts.add(duplicate);
      (payload['counts']! as Map<String, Object?>)['accounts'] = 2;

      final ValidatedBackupPayload bad = validateBackupPayload(payload);
      final RestorePlan badPlan = RestorePlan(
        preview: validPlan.preview,
        tables: bad.tables,
        counts: bad.counts,
        sourceBytes: validPlan.sourceBytes,
      );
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

      await expectLater(
        store.restore(
          badPlan,
          cancelToken: BackupRestoreCancelToken(),
          onPhase: (RestorePhase phase) {},
        ),
        throwsA(
          isA<CryptoFailure>().having(
            (CryptoFailure e) => e.kind,
            'kind',
            CryptoFailureKind.corrupt,
          ),
        ),
      );
      expect(activeDb, same(live));
      final rows = await live.select(live.accounts).get();
      expect(rows.single.name, 'Alt');
      final RestorePaths paths = await fs.paths();
      expect(File(paths.journal).existsSync(), isFalse);
      expect(File(paths.staged).existsSync(), isFalse);
      expect(File(paths.backup).existsSync(), isFalse);
    },
  );

  test(
    'cancel before swap discards staging and leaves live data unchanged',
    () async {
      final File liveFile = File(p.join(temp.path, AppDatabaseFileNames.live));
      final AppDatabase live = AppDatabase.open(liveFile);
      activeDb = live;
      await DbFixture(live)
          .addAccount(id: '01900000-0000-7000-8000-000000000301', name: 'Alt');
      final RestorePlan plan = await _planFromDatabase(live);
      final BackupRestoreCancelToken token = BackupRestoreCancelToken();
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
      await expectLater(
        store.restore(
          plan,
          cancelToken: token,
          onPhase: (RestorePhase phase) {
            if (phase == RestorePhase.staging) {
              token.cancel();
            }
          },
        ),
        throwsA(isA<BackupRestoreCancelled>()),
      );
      expect(activeDb, same(live));
      expect((await live.select(live.accounts).getSingle()).name, 'Alt');
      final RestorePaths paths = await fs.paths();
      expect(File(paths.journal).existsSync(), isFalse);
      expect(File(paths.staged).existsSync(), isFalse);
    },
  );

  test(
    'startup recovery cleans prepared staging and removed journals',
    () async {
      final RestoreFileSystem fs = RestoreFileSystem(
        supportDirectory: () async => temp,
      );
      final RestorePaths paths = await fs.paths();
      File(paths.staged).writeAsStringSync('staging');
      File('${paths.staged}-wal').writeAsStringSync('wal');
      await fs.writeJournal(
        paths.journal,
        RestoreJournal(
          state: RestoreJournalState.prepared,
          livePath: paths.live,
          stagedPath: paths.staged,
          backupPath: paths.backup,
          startedAt: DateTime.utc(2026, 12, 25),
        ),
      );
      final DriftRestoreJournalRecovery recovery = DriftRestoreJournalRecovery(
        fileSystem: fs,
        openDatabase: (File file) async => AppDatabase.open(file),
      );
      await recovery.recoverIfNeeded();
      expect(File(paths.journal).existsSync(), isFalse);
      expect(File(paths.staged).existsSync(), isFalse);
      expect(File('${paths.staged}-wal').existsSync(), isFalse);
    },
  );

  test('swap failure rolls back to the old database and reopens it', () async {
    final File liveFile = File(p.join(temp.path, AppDatabaseFileNames.live));
    final AppDatabase live = AppDatabase.open(liveFile);
    activeDb = live;
    await DbFixture(live)
        .addAccount(id: '01900000-0000-7000-8000-000000000401', name: 'Alt');
    final RestorePlan plan = await _planFromDatabase(live);
    final RestoreFileSystem base = RestoreFileSystem(
      supportDirectory: () async => temp,
    );
    final _FailStagingRenameFileSystem failing = _FailStagingRenameFileSystem(
      supportDirectory: () async => temp,
    );
    final DriftBackupRestoreStore store = DriftBackupRestoreStore(
      fileSystem: failing,
      readLiveDatabase: () async => activeDb!,
      onDatabaseReplaced: (AppDatabase db) async {
        activeDb = db;
      },
    );

    await expectLater(
      store.restore(
        plan,
        cancelToken: BackupRestoreCancelToken(),
        onPhase: (RestorePhase phase) {},
      ),
      throwsA(isA<StorageFailure>()),
    );
    expect(activeDb, isNot(same(live)));
    expect(await _accountNames(activeDb!), <String>['Alt']);
    final RestorePaths paths = await base.paths();
    expect(File(paths.journal).existsSync(), isFalse);
    expect(File(paths.staged).existsSync(), isFalse);
    expect(File(paths.backup).existsSync(), isFalse);
  });

  test('staging database is created with core schema only and gains FTS/view/'
      'triggers through installSearchSchema', () async {
    final File stagingFile = File(
      p.join(temp.path, AppDatabaseFileNames.staging),
    );
    final AppDatabase staging = AppDatabase.openRestoreStaging(stagingFile);
    addTearDown(staging.close);
    await staging.ensureReady();
    final List<String> before =
        (await staging
                .customSelect(
                  "SELECT type, name FROM sqlite_master "
                  "WHERE name NOT LIKE 'sqlite_%'",
                )
                .get())
            .map(
              (row) =>
                  '${row.read<String>('type')}:${row.read<String>('name')}',
            )
            .toList();
    for (final String table in LogicalBackupTables.names) {
      expect(before, contains('table:$table'));
    }
    expect(before, isNot(contains('table:transactions_fts')));
    expect(before, isNot(contains('view:transactions_search_view')));
    expect(
      before.where((String entry) => entry.startsWith('trigger:')),
      isEmpty,
    );
    await staging.installSearchSchema();
    await staging.checkFtsIntegrity();
    final List<String> after =
        (await staging
                .customSelect(
                  "SELECT type, name FROM sqlite_master "
                  "WHERE name NOT LIKE 'sqlite_%'",
                )
                .get())
            .map(
              (row) =>
                  '${row.read<String>('type')}:${row.read<String>('name')}',
            )
            .toList();
    expect(after, contains('table:transactions_fts'));
    expect(after, contains('view:transactions_search_view'));
    expect(after, contains('trigger:transactions_ai'));
  });

  test(
    'empty backup is a valid replace-all and resets live data to zero',
    () async {
      final File liveFile = File(p.join(temp.path, AppDatabaseFileNames.live));
      final AppDatabase live = AppDatabase.open(liveFile);
      activeDb = live;
      await DbFixture(live)
          .addAccount(id: '01900000-0000-7000-8000-000000000501', name: 'Alt');
      final Map<String, List<Map<String, Object?>>> emptyTables =
          <String, List<Map<String, Object?>>>{
            for (final String key in backupPayloadTableKeys)
              key: <Map<String, Object?>>[],
          };
      final RestorePlan emptyPlan = RestorePlan(
        preview: sampleHeaderPreview(),
        tables: emptyTables,
        counts: <String, int>{
          for (final String key in backupPayloadTableKeys) key: 0,
        },
        sourceBytes: 128,
      );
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
        emptyPlan,
        cancelToken: BackupRestoreCancelToken(),
        onPhase: (RestorePhase phase) {},
      );
      expect(outcome.counts.values, everyElement(0));
      expect(activeDb, isNot(same(live)));
      final AppDatabase restored = activeDb!;
      expect(await restored.select(restored.accounts).get(), isEmpty);
      expect(await restored.select(restored.transactions).get(), isEmpty);
      expect(await restored.select(restored.categories).get(), isEmpty);
      final RestorePaths paths = await fs.paths();
      expect(File(paths.journal).existsSync(), isFalse);
      expect(File(paths.staged).existsSync(), isFalse);
    },
  );

  test(
    'failure before live is moved aside reopens unchanged live database',
    () async {
      final File liveFile = File(p.join(temp.path, AppDatabaseFileNames.live));
      final AppDatabase live = AppDatabase.open(liveFile);
      activeDb = live;
      await DbFixture(live)
          .addAccount(id: '01900000-0000-7000-8000-000000000601', name: 'Alt');
      final RestorePlan plan = await _planFromDatabase(live);
      final RestoreFileSystem base = RestoreFileSystem(
        supportDirectory: () async => temp,
      );
      final _FailFirstLiveRenameFileSystem failing =
          _FailFirstLiveRenameFileSystem(supportDirectory: () async => temp);
      final DriftBackupRestoreStore store = DriftBackupRestoreStore(
        fileSystem: failing,
        readLiveDatabase: () async => activeDb!,
        onDatabaseReplaced: (AppDatabase db) async {
          activeDb = db;
        },
      );
      await expectLater(
        store.restore(
          plan,
          cancelToken: BackupRestoreCancelToken(),
          onPhase: (RestorePhase phase) {},
        ),
        throwsA(isA<StorageFailure>()),
      );
      expect(activeDb, isNot(same(live)));
      expect(await _accountNames(activeDb!), <String>['Alt']);
      final RestorePaths paths = await base.paths();
      expect(File(paths.journal).existsSync(), isFalse);
      expect(File(paths.staged).existsSync(), isFalse);
      expect(File(paths.backup).existsSync(), isFalse);
    },
  );
}

abstract final class AppDatabaseFileNames {
  static const String live = 'saldovo.sqlite';
  static const String staging = 'saldovo.restore.sqlite';
}

class _FailFirstLiveRenameFileSystem extends RestoreFileSystem {
  _FailFirstLiveRenameFileSystem({super.supportDirectory});

  @override
  Future<void> rename(String from, String to) async {
    if (from.endsWith('saldovo.sqlite') &&
        to.endsWith('saldovo.pre-restore.sqlite')) {
      throw const FileSystemException('live rename failed');
    }
    return super.rename(from, to);
  }
}

class _FailStagingRenameFileSystem extends RestoreFileSystem {
  _FailStagingRenameFileSystem({super.supportDirectory});

  @override
  Future<void> rename(String from, String to) async {
    if (from.endsWith('saldovo.restore.sqlite') &&
        to.endsWith('saldovo.sqlite')) {
      throw const FileSystemException('swap rename failed');
    }
    return super.rename(from, to);
  }
}

Future<List<String>> _accountNames(AppDatabase db) async {
  return (await db.select(db.accounts).get())
      .map((AccountRow row) => row.name)
      .toList();
}
