import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show QueryRow;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/ids/uuid_v7.dart';
import 'package:saldovo/features/backup/data/drift_backup_restore_store.dart';
import 'package:saldovo/features/backup/data/drift_backup_snapshot_reader.dart';
import 'package:saldovo/features/backup/data/restore_file_system.dart';
import 'package:saldovo/features/backup/domain/backup_crypto.dart';
import 'package:saldovo/features/backup/domain/backup_format.dart';
import 'package:saldovo/features/backup/domain/backup_payload_validation.dart';
import 'package:saldovo/features/backup/domain/backup_restore_models.dart';
import 'package:saldovo/features/backup/domain/backup_snapshot.dart';
import 'package:saldovo/features/import/data/drift_import_repository.dart';
import 'package:saldovo/features/import/domain/csv_import_engine.dart';
import 'package:saldovo/features/import/domain/csv_models.dart';
import 'package:saldovo/features/import/domain/csv_validation.dart';
import 'package:saldovo/features/import/domain/import_models.dart';
import 'package:saldovo/features/reports/domain/monthly_report.dart';
import 'package:saldovo/features/reports/presentation/monthly_report_provider.dart';
import 'package:saldovo/features/start/domain/start_overview.dart';
import 'package:saldovo/features/start/presentation/start_overview_provider.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';
import 'package:saldovo/features/transactions/presentation/ledger_refresh.dart';

import '../helpers/backup_fakes.dart' show sampleBackupMetadata;
import '../helpers/benchmark_metrics.dart';
import '../helpers/database_fixture.dart';
import '../helpers/performance_seed.dart';
import '../helpers/recording_executor.dart';
import '../helpers/restore_fakes.dart' show sampleHeaderPreview;

Future<Directory> _tempDir(String prefix) async {
  final Directory dir = await Directory.systemTemp.createTemp(prefix);
  addTearDown(() async {
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  });
  return dir;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Schema v1 is the only released schema, so there is no upgrade/migration
  // step to benchmark yet. These two host measurements cover the two real
  // cold-start paths: fresh v1 schema creation and reopening an existing 50k
  // v1 database followed by the real Home overview query.
  test(
    'cold start host budget: fresh v1 schema creation under 2 seconds',
    () async {
      final Directory dir = await _tempDir('saldovo-bench-cold-fresh-');
      final File file = File(p.join(dir.path, 'saldovo.sqlite'));
      final Stopwatch watch = Stopwatch()..start();
      final AppDatabase db = AppDatabase.open(file);
      await db.ensureReady();
      watch.stop();
      final double ms = watch.elapsedMicroseconds / 1000;
      recordMetric('cold_start_fresh_schema_ms', ms);
      final QueryRow version = await db
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(version.data.values.first, AppDatabase.currentSchemaVersion);
      expect(ms, lessThan(2000));
      await db.close();
    },
    timeout: const Timeout(Duration(minutes: 3)),
    tags: 'benchmark',
  );

  test(
    'cold start host budget: reopen existing 50k v1 database + first Home '
    'overview query under 2 seconds (no upgrade exists in v1)',
    () async {
      final Directory dir = await _tempDir('saldovo-bench-cold-reopen-');
      final File file = File(p.join(dir.path, 'saldovo.sqlite'));
      final AppDatabase seedDb = AppDatabase.open(file);
      await seedDb.ensureReady();
      await seedPerformanceDatabase(seedDb);
      await seedDb.close();

      final Stopwatch watch = Stopwatch()..start();
      final AppDatabase db = AppDatabase.open(file);
      await db.ensureReady();
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
      );
      final ProviderSubscription<AsyncValue<StartOverview>> homeSub = container
          .listen(startOverviewProvider('2026-12-25'), (_, _) {});
      final StartOverview firstHome = await container.read(
        startOverviewProvider('2026-12-25').future,
      );
      watch.stop();
      final double ms = watch.elapsedMicroseconds / 1000;
      recordMetric('cold_start_reopen_50k_first_home_ms', ms);
      expect(firstHome.monthTransactionCount, greaterThan(0));
      expect(ms, lessThan(2000));
      homeSub.close();
      container.dispose();
      await db.close();
    },
    timeout: const Timeout(Duration(minutes: 3)),
    tags: 'benchmark',
  );

  test(
    'deep keyset pagination and filter switching stay responsive with 50k',
    () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ensureReady();
      final PerformanceSeed seed = await seedPerformanceDatabase(db);
      final DriftTransactionRepository repository = DriftTransactionRepository(
        db,
      );
      final List<num> deepPageTimes = <num>[];
      TransactionCursor? cursor;
      int pages = 0;
      for (; pages < 100; pages++) {
        final Stopwatch watch = Stopwatch()..start();
        final TransactionPage page = await repository.listPage(
          cursor: cursor,
          limit: 50,
        );
        watch.stop();
        if (pages >= 90) {
          deepPageTimes.add(watch.elapsedMicroseconds / 1000);
        }
        cursor = page.nextCursor;
        if (!page.hasMore) {
          break;
        }
      }
      expect(pages, greaterThanOrEqualTo(90));
      recordMetric('list_deep_keyset_page95_ms', percentile(deepPageTimes, 95));
      recordMetric('list_deep_keyset_max_ms', deepPageTimes.reduce(_max));

      final List<TransactionListFilter> filters = <TransactionListFilter>[
        TransactionListFilter(accountId: seed.accountIds.first),
        TransactionListFilter(accountId: seed.accountIds.last),
        TransactionListFilter(categoryId: seed.categoryIds[2]),
        const TransactionListFilter(type: TransactionType.expense),
        TransactionListFilter(
          period: TransactionPeriod.custom(
            from: DateTime(2026, 1, 1),
            to: DateTime(2026, 12, 25),
          ),
        ),
      ];
      final List<num> filterTimes = <num>[];
      for (final TransactionListFilter filter in filters) {
        for (int i = 0; i < 5; i++) {
          final Stopwatch watch = Stopwatch()..start();
          final TransactionPage page = await repository.listPage(
            filter: filter,
            limit: 50,
          );
          watch.stop();
          filterTimes.add(watch.elapsedMicroseconds / 1000);
          expect(page.items, isNotEmpty);
        }
      }
      recordMetric('list_filter_switch_median_ms', median(filterTimes));
      recordMetric('list_filter_switch_p95_ms', percentile(filterTimes, 95));
      expect(percentile(deepPageTimes, 95), lessThan(100));
      expect(percentile(filterTimes, 95), lessThan(200));
    },
    timeout: const Timeout(Duration(minutes: 3)),
    tags: 'benchmark',
  );

  test(
    'save p95 stays under 100 ms with FTS triggers, indexes, FULL sync, '
    'production invalidation and active Home overview recomputation',
    () async {
      final Directory dir = await _tempDir('saldovo-bench-save-');
      final File file = File(p.join(dir.path, 'saldovo.sqlite'));
      final AppDatabase db = AppDatabase.open(file);
      addTearDown(db.close);
      await db.ensureReady();
      final PerformanceSeed seed = await seedPerformanceDatabase(db);
      final DriftTransactionRepository repository = DriftTransactionRepository(
        db,
      );
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
      const String date = '2026-12-25';
      final ProviderSubscription<AsyncValue<StartOverview>> homeSub = container
          .listen(startOverviewProvider(date), (_, _) {});
      addTearDown(homeSub.close);
      final StartOverview before = await container.read(
        startOverviewProvider(date).future,
      );

      final List<num> saveTimes = <num>[];
      final DateTime now = DateTime(2026, 12, 25, 12);
      for (int i = 0; i < 100; i++) {
        final int minute = i % 60;
        final int hour = 8 + (i ~/ 60);
        final Transaction transaction = Transaction(
          id: generateUuidV7(),
          type: TransactionType.expense,
          amountCents: 100 + i,
          occurredAt:
              '2026-12-20T${hour.toString().padLeft(2, '0')}:'
              '${minute.toString().padLeft(2, '0')}',
          accountId: seed.accountIds.first,
          categoryId: seed.categoryIds.first,
          title: 'Benchmark $i',
        );
        final Stopwatch watch = Stopwatch()..start();
        await repository.insert(transaction, now: now);
        refreshLedgerAfterMutation(container);
        await container.read(startOverviewProvider(date).future);
        watch.stop();
        saveTimes.add(watch.elapsedMicroseconds / 1000);
      }
      final StartOverview after = await container.read(
        startOverviewProvider(date).future,
      );
      recordMetric('save_p95_ms', percentile(saveTimes, 95));
      recordMetric('save_median_ms', median(saveTimes));
      expect(percentile(saveTimes, 95), lessThan(100));
      expect(after.monthTransactionCount, before.monthTransactionCount + 100);
      final QueryRow countRow = await db
          .customSelect(
            "SELECT COUNT(*) AS c FROM transactions WHERE title LIKE 'Benchmark %'",
          )
          .getSingle();
      expect(countRow.read<int>('c'), 100);
      await db.checkFtsIntegrity();
    },
    timeout: const Timeout(Duration(minutes: 2)),
    tags: 'benchmark',
  );

  test(
    'FTS5 worst-case searches stay bounded without a full table scan fallback',
    () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ensureReady();
      await seedPerformanceDatabase(db);
      final DriftTransactionRepository repository = DriftTransactionRepository(
        db,
      );
      final Map<String, List<num>> timings = <String, List<num>>{
        'frequent': <num>[],
        'no_hit': <num>[],
        'umlaut': <num>[],
        'prefix': <num>[],
        'special': <num>[],
      };
      final Stopwatch warmup = Stopwatch()..start();
      await repository.listPage(search: 'Buchung', limit: 50);
      warmup.stop();
      for (int i = 0; i < 10; i++) {
        Future<void> measure(String key, String query) async {
          final Stopwatch watch = Stopwatch()..start();
          final TransactionPage page = await repository.listPage(
            search: query,
            limit: 50,
          );
          watch.stop();
          timings[key]!.add(watch.elapsedMicroseconds / 1000);
          if (key == 'no_hit') {
            expect(page.items, isEmpty);
          } else {
            expect(page.items, isNotEmpty);
          }
        }

        await measure('frequent', 'Buchung');
        await measure('no_hit', 'xyznotfound');
        await measure('umlaut', 'Müller');
        await measure('prefix', 'Buch');
        await measure('special', 'AND OR NOT " * :');
      }
      for (final MapEntry<String, List<num>> entry in timings.entries) {
        final num value = median(entry.value);
        recordMetric('fts_${entry.key}_median_ms', value);
        expect(value, lessThan(250), reason: entry.key);
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
    tags: 'benchmark',
  );

  test(
    'running balances for a 50-row page use a fixed number of queries (no '
    'N+1) with 50k rows',
    () async {
      final RecordingQueryExecutor recording = RecordingQueryExecutor(
        NativeDatabase.memory(),
      );
      final AppDatabase db = AppDatabase(recording);
      addTearDown(db.close);
      await db.ensureReady();
      await seedPerformanceDatabase(db);
      final DriftTransactionRepository repository = DriftTransactionRepository(
        db,
      );
      final TransactionPage page = await repository.listPage(limit: 50);
      expect(page.items, hasLength(50));
      recording.selectCount = 0;
      final Stopwatch watch = Stopwatch()..start();
      final List<RunningBalance> balances = await repository
          .runningBalancesForPage(
            page.items.map((Transaction t) => t.id).toList(growable: false),
          );
      watch.stop();
      final double ms = watch.elapsedMicroseconds / 1000;
      recordMetric('running_balances_page_ms', ms);
      recordMetric('running_balances_select_count', recording.selectCount);
      expect(balances, isNotEmpty);
      expect(recording.selectCount, 2);
      expect(ms, lessThan(500));
      await db.checkFtsIntegrity();
    },
    timeout: const Timeout(Duration(minutes: 3)),
    tags: 'benchmark',
  );

  test(
    'CSV 50k validation runs in the isolate with progress and can be '
    'cancelled before commit',
    () async {
      final StringBuffer buffer = StringBuffer('Datum;Betrag;Bezeichnung\n');
      for (int i = 1; i <= 50000; i++) {
        final String day = ((i % 28) + 1).toString().padLeft(2, '0');
        buffer.writeln('$day.11.2026;-$i,00;Text $i');
      }
      final Uint8List bytes = Uint8List.fromList(
        utf8.encode(buffer.toString()),
      );
      const IsolateCsvImportEngine engine = IsolateCsvImportEngine(
        forceIsolate: true,
      );
      final Stopwatch parseWatch = Stopwatch()..start();
      final CsvParsedLayout layout = await engine.parseLayout(
        bytes,
        const CsvParseConfig(),
      );
      parseWatch.stop();
      recordMetric(
        'csv_50k_parse_isolate_ms',
        parseWatch.elapsedMicroseconds / 1000,
      );
      expect(layout.columns, hasLength(3));

      final CsvValidationRequest request = CsvValidationRequest(
        columns: layout.columns,
        dataRecords: layout.dataRecords,
        mapping: const CsvImportMapping(
          dateColumn: 0,
          amountColumn: 1,
          title: DirectionalColumnMapping(single: 2),
        ),
        config: const CsvParseConfig(),
        accountId: 'account-0',
        today: '2026-12-25',
        activeCategories: const <CsvCategoryOption>[],
        lastUsedCategoryIdsByKey: const <String, String?>{},
        activeImportSlots: const <String>{},
      );
      final List<int> progress = <int>[];
      final Stopwatch validateWatch = Stopwatch()..start();
      final CsvValidationResult result = await engine.validate(
        request,
        onProgress: (int processed, int total) => progress.add(processed),
      );
      validateWatch.stop();
      recordMetric(
        'csv_50k_validate_isolate_ms',
        validateWatch.elapsedMicroseconds / 1000,
      );
      expect(result.summary.importable, 50000);
      expect(progress.first, 0);
      expect(progress.last, 50000);
      expect(progress.length, greaterThan(2));

      final CsvCancelToken token = CsvCancelToken();
      final Stopwatch cancelWatch = Stopwatch()..start();
      await expectLater(
        engine.validate(
          request,
          cancelToken: token,
          onProgress: (int processed, int total) {
            if (processed >= 1000) {
              token.cancel();
            }
          },
        ),
        throwsA(isA<CsvTaskCancelled>()),
      );
      cancelWatch.stop();
      recordMetric(
        'csv_50k_cancel_isolate_ms',
        cancelWatch.elapsedMicroseconds / 1000,
      );
      expect(cancelWatch.elapsedMilliseconds, lessThan(10000));
    },
    timeout: const Timeout(Duration(minutes: 3)),
    tags: 'benchmark',
  );

  test(
    'active Home and report streams plus list queries stay fresh without '
    'locks during parallel import and backup snapshot',
    () async {
      final Directory dir = await _tempDir('saldovo-bench-parallel-');
      final File file = File(p.join(dir.path, 'saldovo.sqlite'));
      final AppDatabase db = AppDatabase.open(file);
      addTearDown(db.close);
      await db.ensureReady();
      final PerformanceSeed seed = await seedPerformanceDatabase(
        db,
        transactionCount: 5000,
      );
      final DriftTransactionRepository transactions =
          DriftTransactionRepository(db);
      final DriftImportRepository importRepo = DriftImportRepository(
        db,
        transactions,
      );
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
      const String today = '2026-12-25';
      const MonthlyReportQuery reportQuery = (
        month: '2026-11',
        today: today,
        uncategorizedName: 'Ohne Kategorie',
      );
      int? targetStartCount;
      int? targetReportExpense;
      final Completer<StartOverview> freshStart = Completer<StartOverview>();
      final Completer<MonthlyReport> freshReport = Completer<MonthlyReport>();
      final ProviderSubscription<AsyncValue<StartOverview>> startSub = container
          .listen(startOverviewProvider(today), (
            AsyncValue<StartOverview>? previous,
            AsyncValue<StartOverview> next,
          ) {
            if (next.hasError && !freshStart.isCompleted) {
              freshStart.completeError(
                next.error!,
                next.stackTrace ?? StackTrace.current,
              );
              return;
            }
            final StartOverview? value = next.value;
            if (value != null &&
                targetStartCount != null &&
                value.monthTransactionCount == targetStartCount &&
                !freshStart.isCompleted) {
              freshStart.complete(value);
            }
          });
      addTearDown(startSub.close);
      final ProviderSubscription<AsyncValue<MonthlyReport>> reportSub =
          container.listen(monthlyReportProvider(reportQuery), (
            AsyncValue<MonthlyReport>? previous,
            AsyncValue<MonthlyReport> next,
          ) {
            if (next.hasError && !freshReport.isCompleted) {
              freshReport.completeError(
                next.error!,
                next.stackTrace ?? StackTrace.current,
              );
              return;
            }
            final MonthlyReport? value = next.value;
            if (value != null &&
                targetReportExpense != null &&
                value.expenseCents == targetReportExpense &&
                !freshReport.isCompleted) {
              freshReport.complete(value);
            }
          });
      addTearDown(reportSub.close);
      final StartOverview before = await container.read(
        startOverviewProvider(today).future,
      );
      final MonthlyReport beforeReport = await container.read(
        monthlyReportProvider(reportQuery).future,
      );

      final List<Transaction> imported = <Transaction>[];
      int decSum = 0;
      int novSum = 0;
      for (int i = 0; i < 500; i++) {
        final bool december = i < 250;
        final int amount = 100 + (i % 50);
        if (december) {
          decSum += amount;
        } else {
          novSum += amount;
        }
        imported.add(
          Transaction(
            id: 'parallel-${i.toString().padLeft(4, '0')}',
            type: TransactionType.expense,
            amountCents: amount,
            occurredAt: december ? '2026-12-15T10:00' : '2026-11-15T10:00',
            accountId: seed.accountIds.first,
            categoryId: seed.categoryIds.first,
            title: 'Parallel $i',
            importBatchId: 'parallel-batch',
            importHash: i.toRadixString(16).padLeft(64, '0'),
            importOccurrence: i,
          ),
        );
      }
      final ImportBatch batch = ImportBatch(
        id: 'parallel-batch',
        accountId: seed.accountIds.first,
        fileName: 'parallel.csv',
        fileSha256: 'f' * 64,
        fileSize: 1024,
        importedAt: DateTime.utc(2026, 12, 25, 12),
        status: ImportBatchStatus.committed,
        mappingSnapshot: '{"formatVersion":1}',
        rowsTotal: imported.length,
        rowsImported: imported.length,
        rowsDuplicate: 0,
        rowsSkipped: 0,
        rowsWarning: 0,
        rowsError: 0,
        sumExpenseCents: decSum + novSum,
        sumIncomeCents: 0,
      );

      final Future<void> listFuture = transactions
          .listPage(limit: 50)
          .then((_) {});
      final Future<void> snapshotFuture = DriftBackupSnapshotReader(db)
          .readSnapshot()
          .then((_) {});
      final Future<void> commitFuture = importRepo.commitBatch(
        batch: batch,
        problems: const <ImportProblem>[],
        transactions: imported,
        now: DateTime(2026, 12, 25, 12),
      );
      await Future.wait<void>(<Future<void>>[
        listFuture,
        snapshotFuture,
        commitFuture,
      ]);

      targetStartCount = before.monthTransactionCount + 250;
      targetReportExpense = beforeReport.expenseCents + novSum;
      // Use the same production invalidation path as the import result screen;
      // active listeners must receive fresh Home and report data without a raw
      // provider bump or lock error.
      refreshLedgerAfterMutation(container);
      final StartOverview after = await freshStart.future.timeout(
        const Duration(seconds: 30),
      );
      final MonthlyReport afterReport = await freshReport.future.timeout(
        const Duration(seconds: 30),
      );
      expect(after.monthTransactionCount, before.monthTransactionCount + 250);
      expect(after.expenseCents, before.expenseCents + decSum);
      expect(afterReport.expenseCents, beforeReport.expenseCents + novSum);
      final TransactionPage listAfter = await transactions.listPage(
        search: 'Parallel 499',
        limit: 50,
      );
      expect(
        listAfter.items.map((Transaction t) => t.title),
        contains('Parallel 499'),
      );
      final QueryRow integrity = await db
          .customSelect('PRAGMA integrity_check')
          .getSingle();
      expect(integrity.data.values.first, 'ok');
      await db.checkFtsIntegrity();
    },
    timeout: const Timeout(Duration(minutes: 3)),
    tags: 'benchmark',
  );

  test(
    'PRAGMA optimize runs after fresh schema open, import commit and '
    'restore verification (no upgrade exists in v1)',
    () async {
      final RecordingAppDatabase db = RecordingAppDatabase(
        NativeDatabase.memory(),
      );
      await db.ensureReady();
      expect(db.optimizeCount, greaterThanOrEqualTo(1));

      final DbFixture fx = DbFixture(db);
      final account = await fx.addAccount(id: 'acc', name: 'Girokonto');
      final DriftTransactionRepository transactions =
          DriftTransactionRepository(db);
      final DriftImportRepository imports = DriftImportRepository(
        db,
        transactions,
      );
      final int beforeImport = db.optimizeCount;
      await imports.commitBatch(
        batch: ImportBatch(
          id: 'opt-batch',
          accountId: account.id,
          fileName: 'leer.csv',
          fileSha256: 'a' * 64,
          fileSize: 10,
          importedAt: DateTime.utc(2026, 12, 25, 12),
          status: ImportBatchStatus.committed,
          mappingSnapshot: '{"formatVersion":1}',
          rowsTotal: 0,
          rowsImported: 0,
          rowsDuplicate: 0,
          rowsSkipped: 0,
          rowsWarning: 0,
          rowsError: 0,
          sumExpenseCents: 0,
          sumIncomeCents: 0,
        ),
        problems: const <ImportProblem>[],
        transactions: const <Transaction>[],
        now: DateTime(2026, 12, 25, 12),
      );
      expect(db.optimizeCount, greaterThan(beforeImport));
      await db.close();

      // Restore staging and live verification both call PRAGMA optimize.
      final Directory dir = await _tempDir('saldovo-bench-optimize-');
      final File liveFile = File(p.join(dir.path, 'saldovo.sqlite'));
      AppDatabase live = AppDatabase(NativeDatabase(liveFile));
      await live.ensureReady();
      await DbFixture(live)
          .addAccount(id: '01900000-0000-7000-8000-000000000901', name: 'Alt');
      final BackupSnapshot snapshot = await DriftBackupSnapshotReader(live)
          .readSnapshot();
      final RestorePlan plan = RestorePlan(
        preview: sampleHeaderPreview(),
        tables: snapshot.tables,
        counts: snapshot.counts,
        sourceBytes: 128,
      );
      final List<RecordingAppDatabase> restoreDatabases =
          <RecordingAppDatabase>[];
      AppDatabase openWrapped(File file, {required bool staging}) {
        final RecordingAppDatabase database = RecordingAppDatabase(
          NativeDatabase(file),
          createSearchSchema: !staging,
        );
        restoreDatabases.add(database);
        return database;
      }

      final DriftBackupRestoreStore store = DriftBackupRestoreStore(
        fileSystem: RestoreFileSystem(supportDirectory: () async => dir),
        readLiveDatabase: () async => live,
        onDatabaseReplaced: (AppDatabase database) async {
          live = database;
        },
        openStagingDatabase: (File file) async =>
            openWrapped(file, staging: true),
        openDatabase: (File file) async => openWrapped(file, staging: false),
      );
      await store.restore(
        plan,
        cancelToken: BackupRestoreCancelToken(),
        onPhase: (RestorePhase phase) {},
      );
      addTearDown(() async {
        try {
          await live.close();
        } on Object {
          // Already closed/replaced.
        }
      });
      expect(restoreDatabases, hasLength(greaterThanOrEqualTo(2)));
      for (final RecordingAppDatabase database in restoreDatabases) {
        expect(database.optimizeCount, greaterThanOrEqualTo(1));
      }
      final QueryRow? fk = await live
          .customSelect('PRAGMA foreign_key_check')
          .getSingleOrNull();
      expect(fk, isNull);
    },
    timeout: const Timeout(Duration(minutes: 3)),
    tags: 'benchmark',
  );

  test(
    'Argon2id default profile and documented fallback profiles derive keys '
    '(host timing recorded; device corridor pending)',
    () async {
      final Uint8List salt = Uint8List.fromList(
        List<int>.generate(16, (int i) => i + 1),
      );
      for (final BackupKdfProfile profile
          in BackupKdfProfile.supportedProfiles) {
        final Stopwatch watch = Stopwatch()..start();
        final Uint8List key = await deriveBackupKeyBytes(
          passphrase: 'correct horse battery staple',
          salt: salt,
          parameters: profile.parameters(salt: salt),
        );
        watch.stop();
        final double ms = watch.elapsedMicroseconds / 1000;
        recordMetric('argon2_${profile.label}_ms', ms);
        expect(key, hasLength(32));
        expect(ms, lessThan(15000));
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
    tags: 'benchmark',
  );

  test(
    'backup payload stays within file and decompressed payload limits in the '
    '50k round-trip',
    () async {
      // Existing 50k round-trip tests cover the full round-trip; this asserts
      // the size caps against the shared seed fixture with the minimum profile.
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ensureReady();
      await seedPerformanceDatabase(db);
      final BackupSnapshot snapshot = await DriftBackupSnapshotReader(db)
          .readSnapshot();
      expect(snapshot.counts['transactions'], 50000);
      final Stopwatch watch = Stopwatch()..start();
      final EncryptedBackup encrypted = await encryptBackupFile(
        snapshot: snapshot,
        metadata: sampleBackupMetadata(
          at: DateTime.utc(2026, 12, 25, 10, 15),
          schemaVersion: AppDatabase.currentSchemaVersion,
        ),
        passphrase: 'correct horse battery staple',
        profile: BackupKdfProfile.minimum,
      );
      watch.stop();
      recordMetric(
        'backup_50k_encrypt_minimum_ms',
        watch.elapsedMicroseconds / 1000,
      );
      recordMetric('backup_50k_file_bytes', encrypted.bytes.length);
      expect(
        encrypted.bytes.length,
        lessThanOrEqualTo(BackupFormat.maxBackupFileBytes),
      );
      final DecodedBackupFile decoded = await decryptBackupFile(
        bytes: encrypted.bytes,
        passphrase: 'correct horse battery staple',
      );
      recordMetric('backup_50k_payload_bytes', decoded.payloadBytes);
      expect(
        decoded.payloadBytes,
        lessThanOrEqualTo(BackupFormat.maxPayloadBytes),
      );
      final ValidatedBackupPayload validated = validateBackupPayload(
        decoded.payload,
      );
      expect(validated.counts['transactions'], 50000);
    },
    timeout: const Timeout(Duration(minutes: 3)),
    tags: 'benchmark',
  );
}

num _max(num a, num b) => a > b ? a : b;
