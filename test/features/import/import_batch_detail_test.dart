import 'dart:convert';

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
import 'package:saldovo/features/import/presentation/import_batch_detail_screen.dart';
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

class _DetailHarness {
  _DetailHarness({required this.transactions, required this.controllable});

  final DriftTransactionRepository transactions;
  final ControllableImportRepository controllable;
}

Future<_DetailHarness> _pumpDetail(
  WidgetTester tester,
  AppDatabase db,
  String batchId, {
  ControllableImportRepository? controllable,
  double textScale = 1,
  Size? surfaceSize,
}) async {
  final DriftTransactionRepository transactions = DriftTransactionRepository(
    db,
  );
  final ControllableImportRepository repo =
      controllable ??
      ControllableImportRepository(DriftImportRepository(db, transactions));
  await pumpTestApp(
    tester,
    ImportBatchDetailScreen(batchId: batchId),
    textScale: textScale,
    surfaceSize: surfaceSize,
    overrides: <Override>[
      transactionRepositoryProvider.overrideWithValue(transactions),
      accountRepositoryProvider.overrideWithValue(
        DriftAccountRepository(db, transactions: transactions),
      ),
      categoryRepositoryProvider.overrideWithValue(DriftCategoryRepository(db)),
      importRepositoryProvider.overrideWithValue(repo),
    ],
  );
  await tester.pumpAndSettle();
  return _DetailHarness(transactions: transactions, controllable: repo);
}

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late DriftTransactionRepository transactions;
  late DriftImportRepository repo;
  late String accountId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    transactions = DriftTransactionRepository(db);
    repo = DriftImportRepository(db, transactions);
    accountId = (await fx.addAccount(id: 'acc', name: 'Girokonto')).id;
    await fx.addCategory(id: 'food', name: 'Lebensmittel');
  });

  tearDown(() => db.close());

  Future<void> seedBatch({
    String id = 'batch-1',
    ImportBatchStatus status = ImportBatchStatus.committed,
    String? mappingSnapshot,
  }) async {
    final DateTime importedAt = DateTime.utc(2026, 12, 25, 12);
    final String hash = computeImportHash(
      accountId: accountId,
      isoDate: '2026-12-01',
      signedAmountCents: -450,
      title: 'Kaffee',
      payee: 'REWE',
    );
    final ImportBatch batch = ImportBatch(
      id: id,
      accountId: accountId,
      fileName: 'umsatz.csv',
      fileSha256: 'a' * 64,
      fileSize: 2048,
      importedAt: importedAt,
      status: ImportBatchStatus.committed,
      mappingSnapshot:
          mappingSnapshot ??
          encodeImportSnapshot(
            mapping: const CsvImportMapping(
              dateColumn: 0,
              amountColumn: 1,
              title: DirectionalColumnMapping(single: 2),
              fallbackCategoryId: 'food',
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
              CsvColumn(index: 0, label: 'Datum', rawName: 'Datum'),
              CsvColumn(index: 1, label: 'Betrag', rawName: 'Betrag'),
              CsvColumn(index: 2, label: 'Bezeichnung', rawName: 'Bezeichnung'),
            ],
          ),
      rowsTotal: 2,
      rowsImported: 1,
      rowsDuplicate: 0,
      rowsSkipped: 0,
      rowsWarning: 1,
      rowsError: 0,
      dateMin: '2026-12-01',
      dateMax: '2026-12-02',
      sumExpenseCents: 450,
      sumIncomeCents: 0,
    );
    final List<ImportProblem> problems = <ImportProblem>[
      ImportProblem(
        id: 'p-$id',
        importBatchId: id,
        rowNumber: 3,
        severity: ImportProblemSeverity.warning,
        code: 'valueDateUsed',
        message: 'Wertstellung statt Buchungstag verwendet.',
        rawExcerpt: '01.12.26;-4,50;Kaffee',
      ),
    ];
    final List<Transaction> rows = <Transaction>[
      Transaction(
        id: 'tx-$id',
        type: TransactionType.expense,
        amountCents: 450,
        occurredAt: '2026-12-01T00:00',
        accountId: accountId,
        categoryId: 'food',
        title: 'Kaffee',
        payee: 'REWE',
        importBatchId: id,
        importHash: hash,
        importOccurrence: 0,
      ),
    ];
    await repo.commitBatch(
      batch: batch,
      problems: problems,
      transactions: status == ImportBatchStatus.failed
          ? const <Transaction>[]
          : rows,
      now: DateTime(2026, 12, 25, 12),
    );
    if (status == ImportBatchStatus.undone) {
      await repo.undoBatch(id, DateTime.utc(2026, 12, 26));
    } else if (status == ImportBatchStatus.failed) {
      await rawInsert(
        db,
        "UPDATE import_batches SET status = 'failed' WHERE id = '$id'",
      );
    }
  }

  testWidgets(
    'shows summary, mapping snapshot and problems; undo confirms and updates status',
    (WidgetTester tester) async {
      await seedBatch();
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      await _pumpDetail(tester, db, 'batch-1');
      expect(find.text(l10n.importDetailTitle), findsOneWidget);
      expect(find.text('umsatz.csv'), findsOneWidget);
      expect(find.text('Girokonto'), findsOneWidget);
      expect(find.text(l10n.importStatusCommitted), findsOneWidget);
      expect(
        find.text(l10n.importSumsValue('4,50\u00A0€', '0,00\u00A0€')),
        findsOneWidget,
      );
      expect(find.text('01.12.2026 – 02.12.2026'), findsOneWidget);
      expect(
        find.text('Lebensmittel'),
        findsOneWidget,
      ); // fallback category name
      expect(find.text('Datum'), findsWidgets);
      expect(
        find.textContaining('Wertstellung statt Buchungstag'),
        findsOneWidget,
      );
      expect(find.text('01.12.26;-4,50;Kaffee'), findsOneWidget);
      final SemanticsHandle semantics = tester.ensureSemantics();
      expect(
        find.bySemanticsLabel(
          RegExp('Wertstellung statt Buchungstag.*01\\.12\\.26;-4,50;Kaffee'),
        ),
        findsOneWidget,
      );
      semantics.dispose();
      expect(
        find.byKey(const ValueKey<String>('import-undo-button')),
        findsOneWidget,
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-undo-button')),
      );
      expect(find.text(l10n.importUndoDialogTitle), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-undo-cancel')),
      );
      expect(
        (await repo.getBatch('batch-1'))?.status,
        ImportBatchStatus.committed,
      );
      expect((await transactions.listPage()).items, hasLength(1));

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-undo-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-undo-confirm')),
      );
      expect(find.text(l10n.importStatusUndone), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('import-undo-button')),
        findsNothing,
      );
      expect(
        (await repo.getBatch('batch-1'))?.status,
        ImportBatchStatus.undone,
      );
      expect((await transactions.listPage()).items, isEmpty);
    },
  );

  testWidgets(
    'undo error shows retry banner and stays committed until retry succeeds',
    (WidgetTester tester) async {
      await seedBatch();
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      final DriftTransactionRepository tx = DriftTransactionRepository(db);
      final ControllableImportRepository controllable =
          ControllableImportRepository(DriftImportRepository(db, tx))
            ..failUndo = true;
      await _pumpDetail(tester, db, 'batch-1', controllable: controllable);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-undo-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-undo-confirm')),
      );
      expect(
        find.byKey(const ValueKey<String>('import-undo-error')),
        findsOneWidget,
      );
      expect(find.text(l10n.importUndoError), findsNothing);
      expect(find.textContaining(l10n.importUndoError), findsOneWidget);
      expect(
        (await repo.getBatch('batch-1'))?.status,
        ImportBatchStatus.committed,
      );
      expect(
        find.byKey(const ValueKey<String>('import-undo-button')),
        findsOneWidget,
      );

      controllable.failUndo = false;
      await _tap(tester, find.text(l10n.actionRetry));
      expect(
        find.byKey(const ValueKey<String>('import-undo-error')),
        findsNothing,
      );
      expect(
        (await repo.getBatch('batch-1'))?.status,
        ImportBatchStatus.undone,
      );
      expect(
        find.byKey(const ValueKey<String>('import-undo-button')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'failed and undone batches are read-only; missing batch shows not found',
    (WidgetTester tester) async {
      await seedBatch(id: 'failed-batch', status: ImportBatchStatus.failed);
      await seedBatch(id: 'undone-batch', status: ImportBatchStatus.undone);
      await _pumpDetail(tester, db, 'failed-batch');
      expect(
        find.text(
          (await AppLocalizations.delegate.load(const Locale('de')))
              .importStatusFailed,
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('import-undo-button')),
        findsNothing,
      );

      await _pumpDetail(tester, db, 'undone-batch');
      expect(
        find.text(
          (await AppLocalizations.delegate.load(const Locale('de')))
              .importStatusUndone,
        ),
        findsWidgets,
      );
      expect(
        find.byKey(const ValueKey<String>('import-undo-button')),
        findsNothing,
      );

      await _pumpDetail(tester, db, 'missing');
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      expect(find.text(l10n.importBatchNotFoundTitle), findsOneWidget);
      expect(find.text(l10n.importBatchNotFoundDescription), findsOneWidget);
    },
  );

  testWidgets('detail load error retries and can recover', (
    WidgetTester tester,
  ) async {
    await seedBatch();
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    final DriftTransactionRepository tx = DriftTransactionRepository(db);
    final ControllableImportRepository controllable =
        ControllableImportRepository(DriftImportRepository(db, tx))
          ..failGetBatch = true;
    await _pumpDetail(tester, db, 'batch-1', controllable: controllable);
    expect(find.text(l10n.importDetailLoadError), findsOneWidget);
    controllable.failGetBatch = false;
    await _tap(tester, find.widgetWithText(FilledButton, l10n.actionRetry));
    expect(find.text('umsatz.csv'), findsOneWidget);
  });

  testWidgets(
    'mapping snapshot with non-string format values renders parsed details',
    (WidgetTester tester) async {
      await seedBatch(
        id: 'bad-format-batch',
        mappingSnapshot: jsonEncode(<String, Object?>{
          'formatVersion': 1,
          'encoding': 'utf8',
          'delimiter': 'comma',
          'headerless': false,
          'headerline': 1,
          'dateFormat': 123,
          'numberFormat': true,
          'columns': <String>['Datum', 'Betrag'],
          'mapping': <String, Object?>{
            'date': 0,
            'amount': 1,
            'fallbackCategoryId': 99,
          },
        }),
      );
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      await _pumpDetail(tester, db, 'bad-format-batch');

      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey<String>('import-mapping-raw')),
        findsNothing,
      );
      expect(find.text(l10n.importDateFormatLabel), findsOneWidget);
      expect(find.text(l10n.importNumberFormatLabel), findsOneWidget);
      expect(find.text(l10n.captureWithoutCategory), findsOneWidget);
    },
  );

  testWidgets(
    'mapping snapshot fallback renders raw snapshot and no problems hint',
    (WidgetTester tester) async {
      await seedBatch(id: 'raw-batch', mappingSnapshot: 'not-json');
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      await _pumpDetail(tester, db, 'raw-batch');
      expect(find.text('not-json'), findsOneWidget);
      // Remove seeded problems to exercise the empty problems state.
      await rawInsert(
        db,
        "DELETE FROM import_problems WHERE import_batch_id = 'raw-batch'",
      );
      await tester.pumpWidget(const SizedBox());
      await _pumpDetail(tester, db, 'raw-batch');
      expect(find.text(l10n.importNoProblems), findsOneWidget);
      expect(find.text(l10n.importNoProblemsDescription), findsOneWidget);
    },
  );

  testWidgets('detail reflows at 200 % text in narrow portrait and landscape', (
    WidgetTester tester,
  ) async {
    await seedBatch();
    await _pumpDetail(
      tester,
      db,
      'batch-1',
      textScale: 2,
      surfaceSize: const Size(320, 568),
    );
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(const Size(800, 400));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
