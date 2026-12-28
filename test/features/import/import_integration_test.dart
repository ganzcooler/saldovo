import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/import/data/drift_import_repository.dart';
import 'package:saldovo/features/import/domain/csv_header_matcher.dart';
import 'package:saldovo/features/import/domain/csv_import_engine.dart';
import 'package:saldovo/features/import/domain/csv_layout.dart';
import 'package:saldovo/features/import/domain/csv_models.dart';
import 'package:saldovo/features/import/domain/csv_validation.dart';
import 'package:saldovo/features/import/domain/import_hash.dart';
import 'package:saldovo/features/import/domain/import_models.dart';
import 'package:saldovo/features/import/domain/import_snapshot.dart';
import 'package:saldovo/features/import/domain/import_templates.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';

import '../../helpers/database_fixture.dart';

class _Outcome {
  _Outcome({
    required this.batch,
    required this.validation,
    required this.layout,
    required this.mapping,
  });

  final ImportBatch batch;
  final CsvValidationResult validation;
  final CsvParsedLayout layout;
  final CsvImportMapping mapping;
}

Future<_Outcome> _importCsv({
  required AppDatabase db,
  required DriftImportRepository repo,
  required String accountId,
  required String csv,
  CsvParseConfig config = const CsvParseConfig(),
  CsvImportMapping? mapping,
  bool commit = true,
  String fileName = 'umsatz.csv',
}) async {
  final Uint8List bytes = Uint8List.fromList(utf8.encode(csv));
  final CsvParsedLayout layout = buildCsvParsedLayout(bytes, config);
  final CsvImportMapping effective =
      mapping ?? autoMapCsvColumns(layout.columns);
  final List<CsvCategoryOption> categories =
      (await db.select(db.categories).get())
          .where((CategoryRow c) => c.archivedAt == null)
          .map((CategoryRow c) => CsvCategoryOption(id: c.id, name: c.name))
          .toList(growable: false);
  final Set<String> slots = await repo.activeImportSlots(accountId);
  final Map<String, String?> lastUsed = await repo.lastUsedCategoryIdsByKey();
  final CsvValidationResult validation = validateCsvRows(
    CsvValidationRequest(
      columns: layout.columns,
      dataRecords: layout.dataRecords,
      mapping: effective,
      config: config,
      accountId: accountId,
      today: '2026-12-25',
      activeCategories: categories,
      lastUsedCategoryIdsByKey: lastUsed,
      activeImportSlots: slots,
    ),
  );
  final int seq = DateTime.now().microsecondsSinceEpoch;
  final DateTime importedAt = DateTime.utc(2026, 12, 25, 12);
  final String batchId = 'batch-$seq';
  final CsvValidationSummary summary = validation.summary;
  final ImportBatch batch = ImportBatch(
    id: batchId,
    accountId: accountId,
    fileName: fileName,
    fileSha256: importFileSha256(bytes),
    fileSize: bytes.length,
    importedAt: importedAt,
    status: ImportBatchStatus.committed,
    mappingSnapshot: encodeImportSnapshot(
      mapping: effective,
      config: config,
      encoding: layout.encoding,
      delimiter: layout.delimiter,
      headerless: !layout.hasHeader,
      headerLineNumber: layout.hasHeader ? layout.headerLineNumber : null,
      columns: layout.columns,
      resolvedDateFormat: validation.dateFormat,
      resolvedNumberFormat: validation.numberFormat,
    ),
    rowsTotal: summary.rowsTotal,
    rowsImported: summary.importable,
    rowsDuplicate: summary.duplicate,
    rowsSkipped: summary.skipped,
    rowsWarning: summary.warning,
    rowsError: summary.error,
    dateMin: summary.dateMin,
    dateMax: summary.dateMax,
    sumExpenseCents: summary.sumExpenseCents,
    sumIncomeCents: summary.sumIncomeCents,
  );
  if (commit) {
    int counter = 0;
    await repo.commitBatch(
      batch: batch,
      problems: buildImportProblems(
        result: validation,
        batchId: batchId,
        idGenerator: () => 'problem-$seq-${counter++}',
      ),
      transactions: buildImportedTransactions(
        result: validation,
        batchId: batchId,
        accountId: accountId,
        idGenerator: () => 'tx-$seq-${counter++}',
      ),
      now: DateTime(2026, 12, 25, 12),
    );
  }
  return _Outcome(
    batch: batch,
    validation: validation,
    layout: layout,
    mapping: effective,
  );
}

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late DriftTransactionRepository transactionRepo;
  late DriftImportRepository importRepo;
  late String accountId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    transactionRepo = DriftTransactionRepository(db);
    importRepo = DriftImportRepository(db, transactionRepo);
    accountId = (await fx.addAccount(id: 'acc', name: 'Girokonto')).id;
  });

  tearDown(() => db.close());

  test('T21 same file twice: second run marks every row duplicate', () async {
    const String csv =
        'Datum;Betrag;Bezeichnung\n'
        '01.12.2026;-4,50;Kaffee\n'
        '02.12.2026;10,00;Gehalt\n';
    final _Outcome first = await _importCsv(
      db: db,
      repo: importRepo,
      accountId: accountId,
      csv: csv,
    );
    expect(first.validation.summary.importable, 2);
    final ImportSnapshotView snapshot = ImportSnapshotView.parse(
      first.batch.mappingSnapshot,
    );
    expect(snapshot.dateFormat, 'ddMMyyyy');
    expect(snapshot.numberFormat, 'decimalComma');
    expect((await transactionRepo.listPage()).items, hasLength(2));

    final _Outcome second = await _importCsv(
      db: db,
      repo: importRepo,
      accountId: accountId,
      csv: csv,
      commit: false,
    );
    expect(second.validation.summary.duplicate, 2);
    expect(second.validation.summary.importable, 0);
    expect(second.validation.canImport, isFalse);
    expect((await transactionRepo.listPage()).items, hasLength(2));
    // Same file as committed batch is found for the non-blocking hint.
    expect(
      await importRepo.findCommittedBatchByFileHash(first.batch.fileSha256),
      isNotNull,
    );
  });

  test('T22 overlapping exports import only new rows', () async {
    const String csvA =
        'Datum;Betrag;Bezeichnung\n'
        '05.01.2026;-1,00;Jan\n'
        '05.02.2026;-2,00;Feb\n'
        '05.03.2026;-3,00;Mär\n';
    const String csvB =
        'Datum;Betrag;Bezeichnung\n'
        '05.03.2026;-3,00;Mär\n'
        '05.04.2026;-4,00;Apr\n'
        '05.05.2026;-5,00;Mai\n';
    final _Outcome first = await _importCsv(
      db: db,
      repo: importRepo,
      accountId: accountId,
      csv: csvA,
    );
    expect(first.validation.summary.importable, 3);
    final _Outcome second = await _importCsv(
      db: db,
      repo: importRepo,
      accountId: accountId,
      csv: csvB,
    );
    expect(second.validation.summary.duplicate, 1);
    expect(second.validation.summary.importable, 2);
    final List<Transaction> active = (await transactionRepo.listPage()).items;
    expect(active, hasLength(5));
    expect(
      active
          .where((Transaction t) => t.importBatchId == second.batch.id)
          .map((Transaction t) => t.title),
      containsAll(<String>['Apr', 'Mai']),
    );
  });

  test(
    'T23 identical bookings use occurrence slots 0 and 1; re-import skips both',
    () async {
      const String csv =
          'Datum;Betrag;Bezeichnung;Empfänger;Notiz\n'
          '01.12.2026;-4,50;Kaffee;REWE;Kaffee\n'
          '01.12.2026;-4,50;Kaffee;REWE;Kaffee\n';
      final _Outcome first = await _importCsv(
        db: db,
        repo: importRepo,
        accountId: accountId,
        csv: csv,
      );
      expect(first.validation.summary.importable, 2);
      expect(
        first.validation.rows.map((CsvValidatedRow r) => r.importOccurrence),
        <int>[0, 1],
      );
      final List<Transaction> active = (await transactionRepo.listPage()).items;
      expect(active.map((Transaction t) => t.importOccurrence).toSet(), <int>{
        0,
        1,
      });
      final _Outcome second = await _importCsv(
        db: db,
        repo: importRepo,
        accountId: accountId,
        csv: csv,
        commit: false,
      );
      expect(second.validation.summary.duplicate, 2);
      expect(second.validation.summary.importable, 0);
    },
  );

  test(
    'T24 undo soft-deletes batch rows; re-import creates a new batch',
    () async {
      const String csv =
          'Datum;Betrag;Bezeichnung\n'
          '01.12.2026;-4,50;Kaffee\n'
          '02.12.2026;10,00;Gehalt\n';
      final _Outcome first = await _importCsv(
        db: db,
        repo: importRepo,
        accountId: accountId,
        csv: csv,
      );
      expect((await transactionRepo.listPage()).items, hasLength(2));
      await importRepo.undoBatch(first.batch.id, DateTime.utc(2026, 12, 26));
      expect((await transactionRepo.listPage()).items, isEmpty);
      expect(
        (await importRepo.getBatch(first.batch.id))?.status,
        ImportBatchStatus.undone,
      );
      expect(first.batch.mappingSnapshot, isNotEmpty);
      final _Outcome reimport = await _importCsv(
        db: db,
        repo: importRepo,
        accountId: accountId,
        csv: csv,
      );
      expect(reimport.batch.id, isNot(first.batch.id));
      expect(reimport.validation.summary.duplicate, 0);
      expect(reimport.validation.summary.importable, 2);
      final List<Transaction> active = (await transactionRepo.listPage()).items;
      expect(active, hasLength(2));
      for (final Transaction transaction in active) {
        expect(transaction.importBatchId, reimport.batch.id);
      }
      // Soft-deleted old batch does not block re-import slots.
      expect(await importRepo.activeImportSlots(accountId), hasLength(2));
    },
  );

  test(
    'manually soft-deleted import row frees its slot and re-imports',
    () async {
      const String csv =
          'Datum;Betrag;Bezeichnung\n'
          '01.12.2026;-4,50;Kaffee\n';
      final _Outcome first = await _importCsv(
        db: db,
        repo: importRepo,
        accountId: accountId,
        csv: csv,
      );
      final Transaction imported =
          (await transactionRepo.listPage()).items.single;
      await transactionRepo.softDelete(imported.id, DateTime.utc(2026, 12, 26));
      expect((await transactionRepo.listPage()).items, isEmpty);
      final _Outcome second = await _importCsv(
        db: db,
        repo: importRepo,
        accountId: accountId,
        csv: csv,
      );
      expect(second.validation.summary.duplicate, 0);
      expect(second.validation.summary.importable, 1);
      expect(second.batch.id, isNot(first.batch.id));
      final List<Transaction> active = (await transactionRepo.listPage()).items;
      expect(active, hasLength(1));
      expect(active.single.importBatchId, second.batch.id);
    },
  );

  test('T26 non-EUR rows are skipped and reported, EUR rows import', () async {
    const String csv =
        'Datum;Betrag;Währung;Bezeichnung\n'
        '01.12.2026;-4,50;EUR;Kaffee\n'
        '02.12.2026;-5,00;USD;Dollar\n';
    final _Outcome outcome = await _importCsv(
      db: db,
      repo: importRepo,
      accountId: accountId,
      csv: csv,
    );
    expect(outcome.validation.summary.importable, 1);
    expect(outcome.validation.summary.skipped, 1);
    expect(outcome.validation.rows[1].problems.single.code, 'currencyNotEur');
    final List<Transaction> active = (await transactionRepo.listPage()).items;
    expect(active, hasLength(1));
    expect(active.single.title, 'Kaffee');
    final List<ImportProblem> problems = await importRepo.getProblems(
      outcome.batch.id,
    );
    expect(
      problems.where(
        (ImportProblem p) => p.severity == ImportProblemSeverity.skipped,
      ),
      hasLength(1),
    );
  });

  test(
    'T28 Commerzbank 8 vs 11 columns map and hash the same logical row',
    () async {
      const String oldCsv =
          'Buchungstag;Wertstellung;Umsatzart;Buchungstext;Betrag;Währung;IBAN Kontoinhaber;Kategorie\n'
          '01.12.2026;02.12.2026;Lastschrift;REWE;-4,50;EUR;DE1;\n';
      const String newCsv =
          'Buchungstag;Wertstellung;Umsatzart;Buchungstext;Betrag;Währung;IBAN Kontoinhaber;Kategorie;Sender;Empfänger;Verwendungszweck\n'
          '01.12.2026;02.12.2026;Lastschrift;REWE;-4,50;EUR;DE1;;Max;REWE;\n';
      final _Outcome oldRun = await _importCsv(
        db: db,
        repo: importRepo,
        accountId: accountId,
        csv: oldCsv,
        commit: false,
      );
      final _Outcome newRun = await _importCsv(
        db: db,
        repo: importRepo,
        accountId: accountId,
        csv: newCsv,
        commit: false,
        mapping:
            autoMapCsvColumns(
              buildCsvParsedLayout(
                Uint8List.fromList(utf8.encode(newCsv)),
                const CsvParseConfig(),
              ).columns,
            ).copyWith(
              title: const DirectionalColumnMapping(single: 3),
              payee: const DirectionalColumnMapping(),
            ),
      );
      expect(
        oldRun.layout.columns.map((CsvColumn c) => c.label).take(8),
        newRun.layout.columns.map((CsvColumn c) => c.label).take(8),
      );
      expect(
        oldRun.validation.rows.single.importHash,
        newRun.validation.rows.single.importHash,
      );
      expect(oldRun.validation.rows.single.importOccurrence, 0);
      expect(newRun.validation.rows.single.importOccurrence, 0);
    },
  );

  test('FTS, reports, running balances and budgets stay consistent after import and undo', () async {
    final String food = (await fx.addCategory(
      id: 'food',
      name: 'Lebensmittel',
    )).id;
    await fx.addBudget(
      id: 'budget-food',
      categoryId: food,
      amountCents: 5000,
      effectiveMonth: '2026-12',
    );
    const String csv =
        'Datum;Betrag;Bezeichnung;Empfänger;Notiz;Kategorie\n'
        '01.12.2026;-10,00;Kaffee;REWE;Sonntagskaffee;Lebensmittel\n'
        '02.12.2026;100,00;Gehalt;Arbeitgeber;Dezember;Nicht vorhanden\n';
    final _Outcome outcome = await _importCsv(
      db: db,
      repo: importRepo,
      accountId: accountId,
      csv: csv,
    );
    expect(outcome.validation.summary.importable, 2);
    // Imported bookings are normal bookings linked to the batch.
    final Transaction coffee = (await transactionRepo.listPage(
      search: 'Sonntagskaffee',
    )).items.single;
    expect(coffee.categoryId, food);
    expect(coffee.importBatchId, outcome.batch.id);
    expect(coffee.importHash, hasLength(64));
    expect(coffee.importOccurrence, 0);
    expect(coffee.occurredAt, '2026-12-01T00:00');

    final TransactionPeriodTotals totals = await transactionRepo.periodTotals(
      fromDate: '2026-12-01',
      toDate: '2026-12-31',
    );
    expect(totals.expenseCents, 1000);
    expect(totals.incomeCents, 10000);
    expect(
      await transactionRepo.categoryNetExpenses(
        fromDate: '2026-12-01',
        toDate: '2026-12-31',
      ),
      <String, int>{food: 1000},
    );
    final Map<String, int> balances = await DriftAccountRepository(
      db,
      transactions: transactionRepo,
    ).currentBalances();
    expect(balances[accountId], 9000);
    final List<RunningBalance> running = await transactionRepo
        .runningBalancesForPage(
          (await transactionRepo.listPage()).items
              .map((Transaction t) => t.id)
              .toList(),
        );
    expect(running.map((RunningBalance b) => b.balanceCents).toSet(), <int>{
      -1000,
      9000,
    });
    await db.checkFtsIntegrity();

    // Edit one imported booking; batch affiliation remains.
    final Transaction edited = coffee.copyWith(title: 'Kaffee geändert');
    await transactionRepo.update(edited, now: DateTime(2026, 12, 25, 12));
    final Transaction? reloaded = await transactionRepo.getById(coffee.id);
    expect(reloaded?.title, 'Kaffee geändert');
    expect(reloaded?.importBatchId, outcome.batch.id);
    expect(
      (await transactionRepo.listPage(search: 'geändert')).items,
      hasLength(1),
    );

    await importRepo.undoBatch(outcome.batch.id, DateTime.utc(2026, 12, 26));
    expect((await transactionRepo.listPage()).items, isEmpty);
    expect(
      (await transactionRepo.periodTotals(
        fromDate: '2026-12-01',
        toDate: '2026-12-31',
      )).count,
      0,
    );
    expect(
      await transactionRepo.categoryNetExpenses(
        fromDate: '2026-12-01',
        toDate: '2026-12-31',
      ),
      isEmpty,
    );
    expect(
      (await DriftAccountRepository(
        db,
        transactions: transactionRepo,
      ).currentBalances())[accountId],
      anyOf(isNull, 0),
    );
    expect(
      (await transactionRepo.listPage(search: 'Sonntagskaffee')).items,
      isEmpty,
    );
    await db.checkFtsIntegrity();
  });

  test(
    'unexpected multi-chunk commit failure rolls back and records failed batch',
    () async {
      final DateTime now = DateTime(2026, 12, 25, 12);
      final List<Transaction> transactions = <Transaction>[
        for (int i = 0; i < 600; i++)
          Transaction(
            id: 'tx-$i',
            type: TransactionType.expense,
            amountCents: 100 + i,
            occurredAt: '2026-12-01T00:00',
            accountId: accountId,
            title: 'Row $i',
            importBatchId: 'batch-fail-chunk',
            importHash: 'a' * 64,
            importOccurrence: i,
          ),
        // Second chunk violates the active import dedupe unique index.
        Transaction(
          id: 'tx-duplicate',
          type: TransactionType.expense,
          amountCents: 100,
          occurredAt: '2026-12-01T00:00',
          accountId: accountId,
          title: 'Duplicate',
          importBatchId: 'batch-fail-chunk',
          importHash: 'a' * 64,
          importOccurrence: 0,
        ),
      ];
      final ImportBatch batch = ImportBatch(
        id: 'batch-fail-chunk',
        accountId: accountId,
        fileName: 'large.csv',
        fileSha256: 'b' * 64,
        fileSize: 1024,
        importedAt: now.toUtc(),
        status: ImportBatchStatus.committed,
        mappingSnapshot: '{"formatVersion":1}',
        rowsTotal: transactions.length,
        rowsImported: transactions.length,
        rowsDuplicate: 0,
        rowsSkipped: 0,
        rowsWarning: 0,
        rowsError: 0,
        sumExpenseCents: transactions.fold<int>(
          0,
          (int sum, Transaction t) => sum + t.amountCents,
        ),
        sumIncomeCents: 0,
      );
      await expectLater(
        importRepo.commitBatch(
          batch: batch,
          problems: const <ImportProblem>[],
          transactions: transactions,
          now: now,
        ),
        throwsA(isA<StorageFailure>()),
      );
      expect(await db.select(db.transactions).get(), isEmpty);
      final ImportBatch? failed = await importRepo.getBatch('batch-fail-chunk');
      expect(failed?.status, ImportBatchStatus.failed);
      expect(failed?.rowsImported, 0);
      expect(failed?.sumExpenseCents, 0);
    },
  );

  test(
    'storage full rolls back completely and maps to StorageFailure.full',
    () async {
      final pageCountRow = await db
          .customSelect('PRAGMA page_count')
          .getSingle();
      final int pages = pageCountRow.read<int>('page_count');
      await db.customStatement('PRAGMA max_page_count = $pages');
      final DateTime now = DateTime(2026, 12, 25, 12);
      final List<Transaction> rows = <Transaction>[
        for (int i = 0; i < 1000; i++)
          Transaction(
            id: 'full-$i',
            type: TransactionType.expense,
            amountCents: 100,
            occurredAt: '2026-12-01T00:00',
            accountId: accountId,
            title: 'Row $i',
            importBatchId: 'batch-full',
            importHash: 'e' * 64,
            importOccurrence: i,
          ),
      ];
      final ImportBatch batch = ImportBatch(
        id: 'batch-full',
        accountId: accountId,
        fileName: 'full.csv',
        fileSha256: 'f' * 64,
        fileSize: 1024,
        importedAt: now.toUtc(),
        status: ImportBatchStatus.committed,
        mappingSnapshot: '{"formatVersion":1}',
        rowsTotal: rows.length,
        rowsImported: rows.length,
        rowsDuplicate: 0,
        rowsSkipped: 0,
        rowsWarning: 0,
        rowsError: 0,
        sumExpenseCents: rows.length * 100,
        sumIncomeCents: 0,
      );
      await expectLater(
        importRepo.commitBatch(
          batch: batch,
          problems: const <ImportProblem>[],
          transactions: rows,
          now: now,
        ),
        throwsA(
          isA<StorageFailure>().having(
            (StorageFailure failure) => failure.kind,
            'kind',
            StorageFailureKind.full,
          ),
        ),
      );
      expect(await db.select(db.transactions).get(), isEmpty);
      expect(
        (await importRepo.getBatch('batch-full'))?.status,
        ImportBatchStatus.failed,
      );
      await db.customStatement('PRAGMA max_page_count = 100000');
    },
  );

  test('more than 50,000 data rows is blocked without truncation', () {
    final StringBuffer buffer = StringBuffer('Datum;Betrag;Bezeichnung\n');
    for (int i = 0; i < 50001; i++) {
      buffer.writeln('01.12.2026;-1,00;Row $i');
    }
    final CsvParsedLayout layout = buildCsvParsedLayout(
      Uint8List.fromList(utf8.encode(buffer.toString())),
      const CsvParseConfig(),
    );
    expect(
      layout.blockingIssues.map((CsvBlockingIssue i) => i.code),
      contains('tooManyRows'),
    );
    expect(layout.dataRecords.length, 50001);
  });

  test('trailing delimiter produces a tolerated empty extra column', () {
    final CsvParsedLayout layout = buildCsvParsedLayout(
      Uint8List.fromList(
        utf8.encode(
          'Datum;Betrag;Bezeichnung;Notiz\n'
          '01.12.2026;-4,50;Kaffee;\n'
          '02.12.2026;-2,00;Brot;Notiz;\n',
        ),
      ),
      const CsvParseConfig(),
    );
    final CsvValidationResult result = validateCsvRows(
      CsvValidationRequest(
        columns: layout.columns,
        dataRecords: layout.dataRecords,
        mapping: autoMapCsvColumns(layout.columns),
        config: const CsvParseConfig(),
        accountId: accountId,
        today: '2026-12-25',
        activeCategories: const <CsvCategoryOption>[],
        lastUsedCategoryIdsByKey: const <String, String?>{},
        activeImportSlots: const <String>{},
      ),
    );
    expect(result.rows.first.state, CsvRowState.valid);
    expect(result.rows.first.title, 'Kaffee');
    expect(result.rows.last.state, CsvRowState.valid);
    expect(result.rows.last.title, 'Brot');
  });

  test(
    '10k row validation reports isolate progress',
    tags: 'benchmark',
    () async {
      final StringBuffer buffer = StringBuffer('Datum;Betrag;Bezeichnung\n');
      for (int i = 1; i <= 10000; i++) {
        final String day = (i % 28 + 1).toString().padLeft(2, '0');
        buffer.writeln('$day.11.2026;-$i,00;Text $i');
      }
      final Uint8List bytes = Uint8List.fromList(
        utf8.encode(buffer.toString()),
      );
      final CsvParsedLayout layout = buildCsvParsedLayout(
        bytes,
        const CsvParseConfig(),
      );
      const IsolateCsvImportEngine engine = IsolateCsvImportEngine(
        forceIsolate: true,
      );
      final List<int> progress = <int>[];
      final CsvValidationResult result = await engine.validate(
        CsvValidationRequest(
          columns: layout.columns,
          dataRecords: layout.dataRecords,
          mapping: autoMapCsvColumns(layout.columns),
          config: const CsvParseConfig(),
          accountId: accountId,
          today: '2026-12-25',
          activeCategories: const <CsvCategoryOption>[],
          lastUsedCategoryIdsByKey: const <String, String?>{},
          activeImportSlots: const <String>{},
        ),
        onProgress: (int processed, int total) => progress.add(processed),
      );
      expect(result.summary.importable, 10000);
      expect(progress.first, 0);
      expect(progress.last, 10000);
      expect(progress.length, greaterThan(2));
    },
  );

  test(
    '50k commit completes in background DB isolate with progress',
    () async {
      final Directory temp = await Directory.systemTemp.createTemp(
        'saldovo-import-50k-',
      );
      addTearDown(() async {
        if (await temp.exists()) {
          await temp.delete(recursive: true);
        }
      });
      final AppDatabase fileDb = AppDatabase.open(
        File('${temp.path}/db.sqlite'),
      );
      addTearDown(fileDb.close);
      await fileDb.ensureReady();
      final DbFixture fileFx = DbFixture(fileDb);
      final account = await fileFx.addAccount(id: 'acc-50k', name: 'Giro');
      final DriftTransactionRepository fileTxRepo = DriftTransactionRepository(
        fileDb,
      );
      final DriftImportRepository fileImportRepo = DriftImportRepository(
        fileDb,
        fileTxRepo,
      );
      final DateTime importedAt = DateTime.utc(2026, 12, 25, 12);
      final List<Transaction> transactions = <Transaction>[
        for (int i = 0; i < 50000; i++)
          Transaction(
            id: '00000000-0000-7000-8000-${i.toString().padLeft(12, '0')}',
            type: TransactionType.expense,
            amountCents: 100 + (i % 1000),
            occurredAt: '2026-12-01T00:00',
            accountId: account.id,
            title: 'Row $i',
            importBatchId: 'batch-50k',
            importHash: 'c' * 64,
            importOccurrence: i,
          ),
      ];
      final ImportBatch batch = ImportBatch(
        id: 'batch-50k',
        accountId: account.id,
        fileName: 'fifty-thousand.csv',
        fileSha256: 'd' * 64,
        fileSize: 1024,
        importedAt: importedAt,
        status: ImportBatchStatus.committed,
        mappingSnapshot: '{"formatVersion":1}',
        rowsTotal: 50000,
        rowsImported: 50000,
        rowsDuplicate: 0,
        rowsSkipped: 0,
        rowsWarning: 0,
        rowsError: 0,
        sumExpenseCents: transactions.fold<int>(
          0,
          (int sum, Transaction t) => sum + t.amountCents,
        ),
        sumIncomeCents: 0,
      );
      final List<int> progress = <int>[];
      await fileImportRepo.commitBatch(
        batch: batch,
        problems: const <ImportProblem>[],
        transactions: transactions,
        mappingTemplate: ImportMappingTemplate(
          id: 'template-50k',
          headerSignature: encodeHeaderSignature(<String>[
            'datum',
            'betrag',
            'bezeichnung',
          ]),
          mappingSnapshot: encodeImportTemplate(
            mapping: const CsvImportMapping(
              dateColumn: 0,
              amountColumn: 1,
              title: DirectionalColumnMapping(single: 2),
            ),
            config: const CsvParseConfig(),
            headerLineNumber: 1,
          ),
        ),
        now: DateTime(2026, 12, 25, 12),
        onProgress: (int processed, int total) => progress.add(processed),
      );
      expect(progress.first, 0);
      expect(progress.last, 50000);
      expect(progress.length, 101);
      final countRow = await fileDb
          .customSelect(
            'SELECT COUNT(*) AS n FROM transactions WHERE import_batch_id = ?',
            variables: <Variable<Object>>[const Variable<String>('batch-50k')],
          )
          .getSingle();
      expect(countRow.read<int>('n'), 50000);
      final List<ImportMappingTemplate> templates = await fileImportRepo
          .getMappingTemplates();
      expect(templates, hasLength(1));
      expect(templates.single.id, 'template-50k');
      expect(
        decodeImportTemplate(templates.single.mappingSnapshot)
            .mapping
            .amountColumn,
        1,
      );
      await fileDb.checkFtsIntegrity();
    },
    timeout: const Timeout(Duration(minutes: 3)),
    tags: 'benchmark',
  );
}
