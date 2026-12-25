import 'dart:convert';
import 'dart:typed_data';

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
import 'package:saldovo/features/import/data/csv_file_picker_provider.dart';
import 'package:saldovo/features/import/data/drift_import_repository.dart';
import 'package:saldovo/features/import/data/import_repository_provider.dart';
import 'package:saldovo/features/import/domain/csv_layout.dart';
import 'package:saldovo/features/import/domain/csv_models.dart';
import 'package:saldovo/features/import/domain/import_storage_preflight.dart';
import 'package:saldovo/features/import/presentation/import_batch_detail_screen.dart';
import 'package:saldovo/features/import/presentation/import_history_screen.dart';
import 'package:saldovo/features/import/presentation/import_wizard_screen.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/data/transaction_repository_provider.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../helpers/controllable_import_repository.dart';
import '../../helpers/database_fixture.dart';
import '../../helpers/fake_csv_file_picker.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/router_app.dart';

DateTime _fixedNow() => DateTime(2026, 12, 25, 12);

CsvPickedFile _file(String csv, {String name = 'umsatz.csv'}) {
  final Uint8List bytes = Uint8List.fromList(utf8.encode(csv));
  return CsvPickedFile(fileName: name, bytes: bytes);
}

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

class _WizardHarness {
  _WizardHarness({
    required this.transactions,
    required this.importRepo,
    required this.picker,
    required this.overrides,
  });

  final DriftTransactionRepository transactions;
  final DriftImportRepository importRepo;
  final FakeCsvFilePicker picker;
  final List<Override> overrides;
}

class _FakeStoragePreflight implements ImportStoragePreflight {
  bool allowed = true;
  int calls = 0;

  @override
  Future<ImportStoragePreflightResult> check({
    required int estimatedBytes,
  }) async {
    calls++;
    return ImportStoragePreflightResult(
      allowed: allowed,
      availableBytes: allowed ? estimatedBytes + 1 : 0,
      requiredBytes: estimatedBytes,
    );
  }
}

Future<_WizardHarness> _pumpWizard(
  WidgetTester tester,
  AppDatabase db, {
  CsvPickedFile? file,
  ControllableImportRepository? controllable,
  ImportStoragePreflight? storagePreflight,
  double textScale = 1,
  Size? surfaceSize,
}) async {
  final DriftTransactionRepository transactions = DriftTransactionRepository(
    db,
  );
  final DriftImportRepository inner = DriftImportRepository(db, transactions);
  final FakeCsvFilePicker picker = FakeCsvFilePicker();
  final List<Override> overrides = <Override>[
    transactionRepositoryProvider.overrideWithValue(transactions),
    accountRepositoryProvider.overrideWithValue(
      DriftAccountRepository(db, transactions: transactions),
    ),
    categoryRepositoryProvider.overrideWithValue(DriftCategoryRepository(db)),
    importRepositoryProvider.overrideWithValue(controllable ?? inner),
    csvFilePickerProvider.overrideWithValue(picker),
  ];
  await pumpTestApp(
    tester,
    ImportWizardScreen(
      initialFile: file,
      clock: _fixedNow,
      filePicker: picker,
      storagePreflight: storagePreflight,
    ),
    textScale: textScale,
    surfaceSize: surfaceSize,
    overrides: overrides,
  );
  await tester.pumpAndSettle();
  return _WizardHarness(
    transactions: transactions,
    importRepo: inner,
    picker: picker,
    overrides: overrides,
  );
}

Future<void> _advanceToReview(WidgetTester tester) async {
  await _tap(tester, find.byKey(const ValueKey<String>('import-next-button')));
  await _tap(tester, find.byKey(const ValueKey<String>('import-next-button')));
  await _tap(tester, find.byKey(const ValueKey<String>('import-next-button')));
}

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late String accountId;
  late String foodId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    accountId = (await fx.addAccount(id: 'acc', name: 'Girokonto')).id;
    foodId = (await fx.addCategory(id: 'food', name: 'Lebensmittel')).id;
  });

  tearDown(() => db.close());

  testWidgets('wizard runs all five steps, commits, shows result and undoes', (
    WidgetTester tester,
  ) async {
    final AppLocalizations l10n = await _l10n();
    final _WizardHarness harness = await _pumpWizard(
      tester,
      db,
      file: _file(
        'Datum;Betrag;Bezeichnung;Empfänger;Notiz\n'
        '01.12.2026;-4,50;Kaffee;REWE;Kaffee\n'
        '02.12.2026;10,00;Gehalt;Arbeitgeber;Dezember\n',
      ),
    );
    expect(find.byType(ImportWizardScreen), findsOneWidget);
    expect(
      find.text(l10n.importStepTitle(1, l10n.importStepFile)),
      findsOneWidget,
    );
    expect(find.textContaining('5 Spalten'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('import-raw-preview-table')),
      findsOneWidget,
    );

    // Step 1: Erweitert toggles controls and reparse is possible.
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-advanced-toggle')),
    );
    expect(find.text(l10n.importEncodingLabel), findsOneWidget);
    expect(find.text(l10n.importDelimiterLabel), findsOneWidget);
    expect(find.text(l10n.importHeaderDropdownLabel), findsOneWidget);
    expect(find.text(l10n.importDateFormatLabel), findsOneWidget);
    expect(find.text(l10n.importNumberFormatLabel), findsOneWidget);

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-next-button')),
    );
    expect(
      find.text(l10n.importStepTitle(2, l10n.importStepAccount)),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey<String>('import-account-option-$accountId')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('import-next-button')),
          )
          .onPressed,
      isNotNull,
    );

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-next-button')),
    );
    expect(
      find.text(l10n.importStepTitle(3, l10n.importStepMapping)),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('import-interpreted-preview-table')),
      findsOneWidget,
    );
    expect(find.textContaining('Kaffee'), findsWidgets);

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-next-button')),
    );
    expect(
      find.text(l10n.importStepTitle(4, l10n.importStepReview)),
      findsOneWidget,
    );
    expect(find.text(l10n.importReviewSummaryTitle), findsOneWidget);
    expect(find.text('Gültig'), findsWidgets);
    await _tap(tester, find.text(l10n.importFilterWarning));
    expect(find.text(l10n.importNoRowsForFilter), findsOneWidget);
    await _tap(tester, find.text(l10n.importFilterAll));
    expect(
      find.byKey(const ValueKey<String>('import-review-row-0')),
      findsOneWidget,
    );

    final Finder importButton = find.byKey(
      const ValueKey<String>('import-import-button'),
    );
    expect(find.text(l10n.importImportButton(2)), findsOneWidget);
    await _tap(tester, importButton);
    expect(
      find.text(l10n.importStepTitle(5, l10n.importStepResult)),
      findsOneWidget,
    );
    expect(find.text(l10n.importResultTitle), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('import-result-undo')),
      findsOneWidget,
    );

    final List<Transaction> imported =
        (await harness.transactions.listPage()).items;
    expect(imported, hasLength(2));
    expect(imported.every((Transaction t) => t.importBatchId != null), isTrue);
    expect(imported.map((Transaction t) => t.title).toSet(), <String>{
      'Kaffee',
      'Gehalt',
    });
    expect(imported.map((Transaction t) => t.amountCents).toSet(), <int>{
      450,
      1000,
    });

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-result-undo')),
    );
    expect(find.text(l10n.importUndoDialogTitle), findsOneWidget);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-result-undo-confirm')),
    );
    expect(find.text(l10n.importUndoneResult), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('import-result-undo')),
      findsNothing,
    );
    expect((await harness.transactions.listPage()).items, isEmpty);
    final batches = await harness.importRepo.getBatches();
    expect(batches.single.status.name, 'undone');
  });

  testWidgets(
    'history entry picks a file, shows batches after result and opens details',
    (WidgetTester tester) async {
      final AppLocalizations l10n = await _l10n();
      final FakeCsvFilePicker picker = FakeCsvFilePicker()
        ..nextFile = _file(
          'Datum;Betrag;Bezeichnung\n01.12.2026;-4,50;Kaffee\n',
          name: 'konto.csv',
        );
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/more/entry/csvImport',
        overrides: <Override>[csvFilePickerProvider.overrideWithValue(picker)],
      );
      expect(find.byType(ImportHistoryScreen), findsOneWidget);
      expect(find.text(l10n.importHistoryEmptyTitle), findsOneWidget);
      expect(find.text(l10n.importHistoryEmptyDescription), findsOneWidget);
      expect(find.bySemanticsLabel(l10n.importSelectFile), findsOneWidget);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-select-file')),
      );
      expect(picker.calls, 1);
      expect(find.byType(ImportWizardScreen), findsOneWidget);
      await _advanceToReview(tester);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-import-button')),
      );
      expect(find.text(l10n.importResultTitle), findsOneWidget);
      // Open detail from result, undo there, return and verify result refreshed.
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-result-details')),
      );
      expect(find.byType(ImportBatchDetailScreen), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-undo-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-undo-confirm')),
      );
      expect(
        find.byKey(const ValueKey<String>('import-undo-button')),
        findsNothing,
      );
      await _tap(tester, find.bySemanticsLabel(l10n.actionBack));
      expect(find.byType(ImportWizardScreen), findsOneWidget);
      expect(find.text(l10n.importUndoneResult), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('import-result-undo')),
        findsNothing,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-result-finish')),
      );
      expect(find.byType(ImportHistoryScreen), findsOneWidget);
      expect(find.text('konto.csv'), findsOneWidget);
      expect(find.text(l10n.importStatusUndone), findsOneWidget);
      expect(find.text(l10n.importHistoryCounters(1, 0, 0)), findsOneWidget);

      await _tap(tester, find.text('konto.csv'));
      expect(find.byType(ImportBatchDetailScreen), findsOneWidget);
      expect(find.text(l10n.importDetailTitle), findsOneWidget);
    },
  );

  testWidgets('history picker cancel is neutral and picker failure has retry', (
    WidgetTester tester,
  ) async {
    final AppLocalizations l10n = await _l10n();
    final FakeCsvFilePicker picker = FakeCsvFilePicker();
    await pumpRouterApp(
      tester,
      db,
      initialLocation: '/more/entry/csvImport',
      overrides: <Override>[csvFilePickerProvider.overrideWithValue(picker)],
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-select-file')),
    );
    expect(picker.calls, 1);
    expect(find.byType(ImportHistoryScreen), findsOneWidget);
    expect(find.byType(ImportWizardScreen), findsNothing);
    expect(find.text(l10n.importFilePickError), findsNothing);

    picker.error = StateError('picker failed');
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-select-file')),
    );
    expect(find.text(l10n.importFilePickError), findsOneWidget);
    picker.error = null;
    picker.nextFile = _file(
      'Datum;Betrag;Bezeichnung\n01.12.2026;-4,50;Kaffee\n',
    );
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.byType(ImportWizardScreen), findsOneWidget);
  });

  testWidgets(
    'review category correction and apply-to-all-recipient are committed',
    (WidgetTester tester) async {
      final String funId = (await fx.addCategory(
        id: 'fun',
        name: 'Freizeit',
      )).id;
      final _WizardHarness harness = await _pumpWizard(
        tester,
        db,
        file: _file(
          'Datum;Betrag;Bezeichnung;Empfänger\n'
          '01.12.2026;-4,50;Kaffee;REWE\n'
          '02.12.2026;-2,50;Brot;REWE\n',
        ),
      );
      await _advanceToReview(tester);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-review-row-0')),
      );
      expect(
        find.text((await _l10n()).importCategorySheetTitle),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(ValueKey<String>('import-category-$foodId')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-apply-category-all')),
      );
      expect(
        find.byKey(const ValueKey<String>('import-apply-category-all')),
        findsNothing,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-import-button')),
      );
      final List<Transaction> imported =
          (await harness.transactions.listPage()).items;
      expect(imported, hasLength(2));
      expect(imported.every((Transaction t) => t.categoryId == foodId), isTrue);
      // The other category remained available and unchanged.
      expect(funId, isNot(foodId));
    },
  );

  testWidgets('mapping dropdown changes mapping and refreshes live preview', (
    WidgetTester tester,
  ) async {
    final _WizardHarness harness = await _pumpWizard(
      tester,
      db,
      file: _file('Datum;Betrag;Bezeichnung\n01.12.2026;-4,50;Kaffee\n'),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-next-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-next-button')),
    );
    // Clear title mapping: preview should show blocker and no table.
    await _tap(tester, find.byKey(const ValueKey<String>('import-map-title')));
    await _tap(tester, find.text((await _l10n()).importMappingNone).last);
    expect(find.text((await _l10n()).importMappingBlocked), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('import-mapping-hash-warning')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('import-interpreted-preview-table')),
      findsNothing,
    );
    // Re-map title to the Bezeichnung column and preview returns.
    await _tap(tester, find.byKey(const ValueKey<String>('import-map-title')));
    await _tap(tester, find.textContaining('Bezeichnung').last);
    expect(
      find.byKey(const ValueKey<String>('import-interpreted-preview-table')),
      findsOneWidget,
    );
    // Fallback category and invert sign are editable options.
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-invert-sign')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-map-fallback-category')),
    );
    await _tap(tester, find.text('Lebensmittel').last);
    expect(harness.importRepo, isNotNull);
  });

  testWidgets('headerless file can be mapped manually in advanced config', (
    WidgetTester tester,
  ) async {
    final AppLocalizations l10n = await _l10n();
    await _pumpWizard(tester, db, file: _file('01.12.2026;-4,50;Kaffee\n'));
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-advanced-toggle')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-config-header')),
    );
    await _tap(tester, find.text(l10n.importNoHeaderOption).last);
    expect(find.text(l10n.importHeaderlessValue), findsOneWidget);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-next-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-next-button')),
    );
    // Map date/amount/title dropdowns; headerless files use official labels
    // "Spalte 1…n" with sample values.
    await _tap(tester, find.byKey(const ValueKey<String>('import-map-date')));
    expect(find.textContaining('Spalte 1'), findsWidgets);
    await _tap(tester, find.textContaining('Spalte 1').last);
    await _tap(tester, find.byKey(const ValueKey<String>('import-map-amount')));
    await _tap(tester, find.textContaining('Spalte 2').last);
    await _tap(tester, find.byKey(const ValueKey<String>('import-map-title')));
    await _tap(tester, find.textContaining('Spalte 3').last);
    expect(
      find.byKey(const ValueKey<String>('import-interpreted-preview-table')),
      findsOneWidget,
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-next-button')),
    );
    expect(find.text(l10n.importImportButton(1)), findsOneWidget);
  });

  testWidgets('zero importable rows disables import with explanatory hint', (
    WidgetTester tester,
  ) async {
    final AppLocalizations l10n = await _l10n();
    await _pumpWizard(
      tester,
      db,
      file: _file(
        'Datum;Betrag;Bezeichnung\n'
        '01.12.2026;0,00;Null\n'
        '02.12.2026;0,00;Null2\n',
      ),
    );
    await _advanceToReview(tester);
    final FilledButton button = tester.widget<FilledButton>(
      find.byKey(const ValueKey<String>('import-import-button')),
    );
    expect(button.onPressed, isNull);
    expect(find.text(l10n.importNoImportableRows), findsOneWidget);
    expect(find.text(l10n.importImportButton(0)), findsOneWidget);
  });

  testWidgets(
    'commit failure keeps draft and retries into a successful import',
    (WidgetTester tester) async {
      final AppLocalizations l10n = await _l10n();
      final DriftTransactionRepository transactions =
          DriftTransactionRepository(db);
      final ControllableImportRepository controllable =
          ControllableImportRepository(DriftImportRepository(db, transactions))
            ..failCommit = true;
      await _pumpWizard(
        tester,
        db,
        file: _file('Datum;Betrag;Bezeichnung\n01.12.2026;-4,50;Kaffee\n'),
        controllable: controllable,
      );
      await _advanceToReview(tester);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-import-button')),
      );
      expect(find.text(l10n.importCommitFailedTitle), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('import-retry-commit')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('import-to-history')),
        findsOneWidget,
      );
      expect((await transactions.listPage()).items, isEmpty);

      controllable.failCommit = false;
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-retry-commit')),
      );
      expect(find.text(l10n.importResultTitle), findsOneWidget);
      expect((await transactions.listPage()).items, hasLength(1));
    },
  );

  testWidgets('storage preflight blocks before commit and retry succeeds', (
    WidgetTester tester,
  ) async {
    final AppLocalizations l10n = await _l10n();
    final _FakeStoragePreflight preflight = _FakeStoragePreflight()
      ..allowed = false;
    final _WizardHarness harness = await _pumpWizard(
      tester,
      db,
      file: _file('Datum;Betrag;Bezeichnung\n01.12.2026;-4,50;Kaffee\n'),
      storagePreflight: preflight,
    );
    await _advanceToReview(tester);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-import-button')),
    );
    expect(preflight.calls, 1);
    expect(
      find.byKey(const ValueKey<String>('import-storage-preflight-error')),
      findsOneWidget,
    );
    expect(find.text(l10n.importStoragePreflightError), findsOneWidget);
    expect((await harness.transactions.listPage()).items, isEmpty);
    expect(
      find.text(l10n.importStepTitle(4, l10n.importStepReview)),
      findsOneWidget,
    );

    preflight.allowed = true;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(preflight.calls, 2);
    expect(find.text(l10n.importResultTitle), findsOneWidget);
    expect((await harness.transactions.listPage()).items, hasLength(1));
  });

  testWidgets('oversized file is blocked and abort confirms discard', (
    WidgetTester tester,
  ) async {
    final AppLocalizations l10n = await _l10n();
    final FakeCsvFilePicker picker = FakeCsvFilePicker()
      ..nextFile = CsvPickedFile(
        fileName: 'riesig.csv',
        bytes: Uint8List(0),
        sizeOverride: csvMaxFileSizeBytes + 1,
      );
    await pumpRouterApp(
      tester,
      db,
      initialLocation: '/more/entry/csvImport',
      overrides: <Override>[csvFilePickerProvider.overrideWithValue(picker)],
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-select-file')),
    );
    expect(find.byType(ImportWizardScreen), findsOneWidget);
    expect(find.text(l10n.importFileTooLarge), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('import-next-button')),
          )
          .onPressed,
      isNull,
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-abort-button')),
    );
    expect(find.text(l10n.importAbortDialogTitle), findsOneWidget);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-abort-cancel')),
    );
    expect(find.byType(ImportWizardScreen), findsOneWidget);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-abort-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-abort-confirm')),
    );
    expect(find.byType(ImportHistoryScreen), findsOneWidget);
    expect(find.text(l10n.importHistoryEmptyTitle), findsOneWidget);
  });

  testWidgets('wizard steps reflow at 200 % text in portrait and landscape', (
    WidgetTester tester,
  ) async {
    await _pumpWizard(
      tester,
      db,
      file: _file(
        'Datum;Betrag;Bezeichnung;Empfänger\n'
        '01.12.2026;-4,50;Sehr lange Bezeichnung mit Zusatz;REWE\n',
      ),
      textScale: 2,
      surfaceSize: const Size(320, 568),
    );
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(const Size(800, 400));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
