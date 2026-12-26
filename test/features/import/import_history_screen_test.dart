import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/accounts/data/account_repository_provider.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/categories/data/category_repository_provider.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/import/data/drift_import_repository.dart';
import 'package:saldovo/features/import/data/import_repository_provider.dart';
import 'package:saldovo/features/import/domain/csv_amount_parser.dart';
import 'package:saldovo/features/import/domain/csv_date_parser.dart';
import 'package:saldovo/features/import/domain/csv_encoding.dart';
import 'package:saldovo/features/import/domain/csv_models.dart';
import 'package:saldovo/features/import/domain/csv_parser.dart';
import 'package:saldovo/features/import/domain/import_hash.dart';
import 'package:saldovo/features/import/domain/import_models.dart';
import 'package:saldovo/features/import/domain/import_snapshot.dart';
import 'package:saldovo/features/import/presentation/import_history_screen.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/data/transaction_repository_provider.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../helpers/controllable_import_repository.dart';
import '../../helpers/database_fixture.dart';
import '../../helpers/pump_app.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

class _HistoryHarness {
  _HistoryHarness({required this.transactions, required this.controllable});

  final DriftTransactionRepository transactions;
  final ControllableImportRepository controllable;
}

Future<_HistoryHarness> _pumpHistory(
  WidgetTester tester,
  AppDatabase db, {
  double textScale = 1,
  Size? surfaceSize,
}) async {
  final DriftTransactionRepository transactions = DriftTransactionRepository(
    db,
  );
  final ControllableImportRepository controllable =
      ControllableImportRepository(DriftImportRepository(db, transactions));
  await pumpTestApp(
    tester,
    const ImportHistoryScreen(),
    textScale: textScale,
    surfaceSize: surfaceSize,
    overrides: <Override>[
      transactionRepositoryProvider.overrideWithValue(transactions),
      accountRepositoryProvider.overrideWithValue(
        DriftAccountRepository(db, transactions: transactions),
      ),
      categoryRepositoryProvider.overrideWithValue(DriftCategoryRepository(db)),
      importRepositoryProvider.overrideWithValue(controllable),
    ],
  );
  await tester.pumpAndSettle();
  return _HistoryHarness(
    transactions: transactions,
    controllable: controllable,
  );
}

ImportSnapshotView _snapshotView() {
  return ImportSnapshotView.parse(
    encodeImportSnapshot(
      mapping: const CsvImportMapping(
        dateColumn: 0,
        amountColumn: 1,
        title: DirectionalColumnMapping(single: 2),
        noteColumn: 3,
        fallbackCategoryId: null,
      ),
      config: const CsvParseConfig(),
      encoding: CsvEncoding.windows1252,
      delimiter: CsvDelimiter.semicolon,
      headerless: false,
      headerLineNumber: 1,
      columns: const <CsvColumn>[
        CsvColumn(index: 0, label: 'Datum', rawName: 'Datum'),
        CsvColumn(index: 1, label: 'Betrag', rawName: 'Betrag'),
        CsvColumn(index: 2, label: 'Bezeichnung', rawName: 'Bezeichnung'),
        CsvColumn(index: 3, label: 'Notiz', rawName: 'Notiz'),
      ],
    ),
  );
}

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late DriftTransactionRepository transactions;
  late DriftImportRepository repo;
  late String accountId;
  late ImportBatch batch;
  late List<ImportProblem> problems;
  late List<Transaction> transactionsToCommit;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    transactions = DriftTransactionRepository(db);
    repo = DriftImportRepository(db, transactions);
    accountId = (await fx.addAccount(id: 'acc', name: 'Girokonto')).id;
    await fx.addCategory(id: 'food', name: 'Lebensmittel');
    await fx.addCategory(
      id: 'archived',
      name: 'Alt',
      archivedAt: DateTime.utc(2026, 1, 1),
    );
    final String snapshot = encodeImportSnapshot(
      mapping: const CsvImportMapping(
        dateColumn: 0,
        amountColumn: 1,
        title: DirectionalColumnMapping(single: 2),
        noteColumn: 3,
      ),
      config: const CsvParseConfig(
        dateFormatOverride: CsvDateFormat.ddMMyy,
        numberFormatOverride: CsvNumberFormat.decimalComma,
      ),
      encoding: CsvEncoding.windows1252,
      delimiter: CsvDelimiter.semicolon,
      headerless: false,
      headerLineNumber: 1,
      columns: const <CsvColumn>[
        CsvColumn(
          index: 0,
          label: 'Datum',
          rawName: 'Datum',
          sample: '01.12.26',
        ),
        CsvColumn(
          index: 1,
          label: 'Betrag',
          rawName: 'Betrag',
          sample: '-4,50',
        ),
        CsvColumn(index: 2, label: 'Bezeichnung', rawName: 'Bezeichnung'),
        CsvColumn(index: 3, label: 'Notiz', rawName: 'Notiz'),
      ],
    );
    final DateTime importedAt = DateTime.utc(2026, 12, 25, 12);
    final String hash = computeImportHash(
      accountId: accountId,
      isoDate: '2026-12-01',
      signedAmountCents: -450,
      title: 'Kaffee',
      payee: 'REWE',
    );
    transactionsToCommit = <Transaction>[
      Transaction(
        id: 'tx-1',
        type: TransactionType.expense,
        amountCents: 450,
        occurredAt: '2026-12-01T00:00',
        accountId: accountId,
        categoryId: 'food',
        title: 'Kaffee',
        payee: 'REWE',
        note: 'Notiz',
        importBatchId: 'batch-1',
        importHash: hash,
        importOccurrence: 0,
      ),
      Transaction(
        id: 'tx-2',
        type: TransactionType.income,
        amountCents: 1000,
        occurredAt: '2026-12-02T00:00',
        accountId: accountId,
        title: 'Gehalt',
        payee: 'Arbeitgeber',
        importBatchId: 'batch-1',
        importHash: hash,
        importOccurrence: 1,
      ),
    ];
    problems = <ImportProblem>[
      const ImportProblem(
        id: 'p-1',
        importBatchId: 'batch-1',
        rowNumber: 3,
        severity: ImportProblemSeverity.warning,
        code: 'valueDateUsed',
        message: 'Wertstellung statt Buchungstag verwendet.',
        rawExcerpt: ';02.12.26;-4,50;Kaffee;Notiz',
      ),
      const ImportProblem(
        id: 'p-2',
        importBatchId: 'batch-1',
        rowNumber: 4,
        severity: ImportProblemSeverity.error,
        code: 'futureDate',
        message: 'Datum liegt in der Zukunft.',
        rawExcerpt: '26.12.26;-5,00;Zukunft;Notiz',
      ),
    ];
    batch = ImportBatch(
      id: 'batch-1',
      accountId: accountId,
      fileName: 'umsatz.csv',
      fileSha256: 'a' * 64,
      fileSize: 2048,
      importedAt: importedAt,
      status: ImportBatchStatus.committed,
      mappingSnapshot: snapshot,
      rowsTotal: 4,
      rowsImported: 2,
      rowsDuplicate: 0,
      rowsSkipped: 0,
      rowsWarning: 1,
      rowsError: 1,
      dateMin: '2026-12-01',
      dateMax: '2026-12-02',
      sumExpenseCents: 450,
      sumIncomeCents: 1000,
    );
    await repo.commitBatch(
      batch: batch,
      problems: problems,
      transactions: transactionsToCommit,
      now: DateTime(2026, 12, 25, 12),
    );
  });

  tearDown(() => db.close());

  testWidgets('shows batches sorted with status, counters and file/account/time', (
    WidgetTester tester,
  ) async {
    final ImportBatch second = batch.copyWith(
      id: 'batch-2',
      fileName: 'zweite.csv',
      status: ImportBatchStatus.failed,
      importedAt: DateTime.utc(2026, 12, 26, 9),
      rowsImported: 0,
      sumExpenseCents: 0,
      sumIncomeCents: 0,
    );
    await repo.commitBatch(
      batch: second.copyWith(status: ImportBatchStatus.committed),
      problems: const <ImportProblem>[],
      transactions: const <Transaction>[],
      now: DateTime(2026, 12, 26, 9),
    );
    // Mark the second batch failed directly to exercise read-only status.
    await rawInsert(
      db,
      "UPDATE import_batches SET status = 'failed' WHERE id = 'batch-2'",
    );
    await rawInsert(
      db,
      "INSERT INTO import_batches (id, account_id, file_name, file_sha256, "
      "file_size, imported_at, status, mapping_snapshot, rows_total, rows_imported, "
      "rows_duplicate, rows_skipped, rows_warning, rows_error, sum_expense_cents, "
      "sum_income_cents) VALUES ('batch-3', '$accountId', 'dritte.csv', '${'b' * 64}', 10, "
      "'2026-12-27T10:00:00.000Z', 'committed', '{}', 1, 1, 0, 0, 0, 0, 0, 0)",
    );
    await rawInsert(
      db,
      "UPDATE import_batches SET status = 'undone', undone_at = '2026-12-27T11:00:00.000Z' WHERE id = 'batch-3'",
    );
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );

    await _pumpHistory(tester, db);
    expect(find.byType(ImportHistoryScreen), findsOneWidget);
    expect(find.text('umsatz.csv'), findsOneWidget);
    expect(find.text('zweite.csv'), findsOneWidget);
    expect(find.text('dritte.csv'), findsOneWidget);
    expect(find.text(l10n.importStatusCommitted), findsOneWidget);
    expect(find.text(l10n.importStatusFailed), findsOneWidget);
    expect(find.text(l10n.importStatusUndone), findsOneWidget);
    expect(find.text(l10n.importHistoryCounters(2, 0, 1)), findsOneWidget);
    expect(find.textContaining('Girokonto'), findsWidgets);
    // Newest batch first.
    expect(
      tester.getTopLeft(find.text('dritte.csv')).dy,
      lessThan(tester.getTopLeft(find.text('zweite.csv')).dy),
    );
    expect(
      tester.getTopLeft(find.text('zweite.csv')).dy,
      lessThan(tester.getTopLeft(find.text('umsatz.csv')).dy),
    );
  });

  testWidgets('history load error shows retry and keeps header action', (
    WidgetTester tester,
  ) async {
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    final DriftTransactionRepository tx = DriftTransactionRepository(db);
    final ControllableImportRepository controllable =
        ControllableImportRepository(DriftImportRepository(db, tx))
          ..failGetBatches = true;
    await pumpTestApp(
      tester,
      const ImportHistoryScreen(),
      overrides: <Override>[
        transactionRepositoryProvider.overrideWithValue(tx),
        accountRepositoryProvider.overrideWithValue(
          DriftAccountRepository(db, transactions: tx),
        ),
        categoryRepositoryProvider.overrideWithValue(
          DriftCategoryRepository(db),
        ),
        importRepositoryProvider.overrideWithValue(controllable),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.importHistoryLoadError), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('import-select-file')),
      findsOneWidget,
    );
    controllable.failGetBatches = false;
    await _tap(tester, find.widgetWithText(FilledButton, l10n.actionRetry));
    expect(find.text('umsatz.csv'), findsOneWidget);
  });

  testWidgets(
    'history reflows at 200 % text in narrow portrait and landscape',
    (WidgetTester tester) async {
      await _pumpHistory(
        tester,
        db,
        textScale: 2,
        surfaceSize: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(800, 400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  test('snapshot parser exposes columns and mapping for detail display', () {
    final ImportSnapshotView view = _snapshotView();
    expect(view.mappingColumn('date'), 'Datum');
    expect(view.mappingColumn('amount'), 'Betrag');
    expect(view.mappingColumn('title', nested: 'single'), 'Bezeichnung');
    expect(view.mappingColumn('note'), 'Notiz');
    expect(view.encoding, 'windows1252');
    expect(view.delimiter, 'semicolon');
  });
}
