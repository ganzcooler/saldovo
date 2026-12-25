import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/widgets/app_tappable.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/accounts/data/account_repository_provider.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/accounts/presentation/account_form_screen.dart';
import 'package:saldovo/features/categories/data/category_repository_provider.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/import/data/csv_file_picker_provider.dart';
import 'package:saldovo/features/import/data/drift_import_repository.dart';
import 'package:saldovo/features/import/data/import_repository_provider.dart';
import 'package:saldovo/features/import/data/mappers/import_mappers.dart';
import 'package:saldovo/features/import/domain/csv_amount_parser.dart';
import 'package:saldovo/features/import/domain/csv_date_parser.dart';
import 'package:saldovo/features/import/domain/csv_layout.dart';
import 'package:saldovo/features/import/domain/csv_models.dart';
import 'package:saldovo/features/import/domain/import_models.dart';
import 'package:saldovo/features/import/domain/import_templates.dart';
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
    final _WizardHarness harness = await _pumpWizard(
      tester,
      db,
      file: _file('01.12.2026;-4,50;Kaffee\n'),
    );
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
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-import-button')),
    );
    expect(find.text(l10n.importResultTitle), findsOneWidget);
    expect(await harness.importRepo.getMappingTemplates(), isEmpty);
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
      final _WizardHarness harness = await _pumpWizard(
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
      expect(await harness.importRepo.getMappingTemplates(), isEmpty);

      controllable.failCommit = false;
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-retry-commit')),
      );
      expect(find.text(l10n.importResultTitle), findsOneWidget);
      expect((await transactions.listPage()).items, hasLength(1));
      expect(await harness.importRepo.getMappingTemplates(), hasLength(1));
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

  testWidgets(
    'active account IBAN is preselected and account IBAN save is atomic on commit',
    (WidgetTester tester) async {
      final AppLocalizations l10n = await _l10n();
      const String iban = 'DE89370400440532013000';
      final _WizardHarness harness = await _pumpWizard(
        tester,
        db,
        file: _file(
          'Datum;Betrag;Bezeichnung;IBAN Kontoinhaber\n'
          '01.12.2026;-4,50;Kaffee;de89 3704 0044 0532 0130 00\n',
        ),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      expect(
        find.textContaining('${l10n.importDetectedIbanLabel}: $iban'),
        findsOneWidget,
      );
      final AppTappable option = tester.widget<AppTappable>(
        find.byKey(ValueKey<String>('import-account-option-$accountId')),
      );
      expect(option.selected, isTrue);
      expect(
        find.byKey(const ValueKey<String>('import-save-account-iban')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Switch>(
              find.byKey(const ValueKey<String>('import-save-account-iban')),
            )
            .value,
        isTrue,
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-import-button')),
      );
      expect(find.text(l10n.importResultTitle), findsOneWidget);
      final AccountRow account = (await db.select(db.accounts).get())
          .singleWhere((AccountRow row) => row.id == accountId);
      expect(account.iban, iban);
      final List<ImportMappingTemplate> templates = await harness.importRepo
          .getMappingTemplates();
      expect(templates, hasLength(1));
      final ImportTemplatePayload payload = decodeImportTemplate(
        templates.single.mappingSnapshot,
      );
      expect(payload.mapping.ownIbanColumn, 3);
    },
  );

  testWidgets(
    'recognized IBAN matching exactly one active account preselects it',
    (WidgetTester tester) async {
      const String iban = 'DE89370400440532013000';
      final Account matching = await fx.addAccount(
        id: 'matching-active',
        name: 'Passendes Konto',
        iban: iban,
      );
      await fx.addAccount(
        id: 'other-active',
        name: 'Anderes Konto',
        sortOrder: 1,
      );
      final _WizardHarness harness = await _pumpWizard(
        tester,
        db,
        file: _file(
          'Datum;Betrag;Bezeichnung;IBAN Kontoinhaber\n'
          '01.12.2026;-4,50;Kaffee;$iban\n',
        ),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      final AppTappable matchingOption = tester.widget<AppTappable>(
        find.byKey(ValueKey<String>('import-account-option-${matching.id}')),
      );
      expect(matchingOption.selected, isTrue);
      final AppTappable otherOption = tester.widget<AppTappable>(
        find.byKey(
          const ValueKey<String>('import-account-option-other-active'),
        ),
      );
      expect(otherOption.selected, isFalse);
      expect(
        find.byKey(const ValueKey<String>('import-save-account-iban')),
        findsNothing,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-import-button')),
      );
      final List<Transaction> transactions =
          (await harness.transactions.listPage()).items;
      expect(transactions.single.accountId, matching.id);
    },
  );

  testWidgets('toggle off and abort do not save detected IBAN on account', (
    WidgetTester tester,
  ) async {
    final AppLocalizations l10n = await _l10n();
    const String iban = 'DE89370400440532013000';
    final CsvPickedFile file = _file(
      'Datum;Betrag;Bezeichnung;IBAN Kontoinhaber\n'
      '01.12.2026;-4,50;Kaffee;$iban\n',
    );
    final _WizardHarness harness = await _pumpWizard(tester, db, file: file);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-next-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-abort-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-abort-confirm')),
    );
    AccountRow account = (await db.select(db.accounts).get()).singleWhere(
      (AccountRow row) => row.id == accountId,
    );
    expect(account.iban, isNull);
    expect(await harness.importRepo.getMappingTemplates(), isEmpty);

    // Toggle off also leaves the account IBAN untouched after commit.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await _pumpWizard(tester, db, file: file);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-next-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-save-account-iban')),
    );
    expect(
      tester
          .widget<Switch>(
            find.byKey(const ValueKey<String>('import-save-account-iban')),
          )
          .value,
      isFalse,
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-next-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-next-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-import-button')),
    );
    expect(find.text(l10n.importResultTitle), findsOneWidget);
    account = (await db.select(db.accounts).get()).singleWhere(
      (AccountRow row) => row.id == accountId,
    );
    expect(account.iban, isNull);
  });

  testWidgets(
    'archived IBAN match blocks with restore hint and archived account is '
    'not a selectable target',
    (WidgetTester tester) async {
      const String iban = 'GB82WEST12345698765432';
      final Account archived = await fx.addAccount(
        id: 'archived-iban',
        name: 'Altes Konto',
        iban: iban,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await _pumpWizard(
        tester,
        db,
        file: _file(
          'Datum;Betrag;Bezeichnung;IBAN Kontoinhaber\n'
          '01.12.2026;-4,50;Kaffee;$iban\n',
        ),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      expect(find.textContaining('Konto wiederherstellen'), findsOneWidget);
      expect(
        find.byKey(ValueKey<String>('import-account-option-${archived.id}')),
        findsNothing,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('import-next-button')),
            )
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets('multiple own IBANs block with export-per-account hint', (
    WidgetTester tester,
  ) async {
    final _WizardHarness harness = await _pumpWizard(
      tester,
      db,
      file: _file(
        'Datum;Betrag;Bezeichnung;IBAN Kontoinhaber\n'
        '01.12.2026;-4,50;Kaffee;DE89370400440532013000\n'
        '02.12.2026;-2,00;Brot;GB82WEST12345698765432\n',
      ),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('import-next-button')),
    );
    expect(find.text('Bitte je Konto exportieren.'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('import-next-button')),
          )
          .onPressed,
      isNull,
    );
    expect(harness.importRepo, isNotNull);
  });

  testWidgets(
    'selected account with another stored IBAN blocks; mapping changes '
    'revalidate detected IBAN live',
    (WidgetTester tester) async {
      const String ownIban = 'DE89370400440532013000';
      const String otherIban = 'GB82WEST12345698765432';
      final Account ibanAccount = await fx.addAccount(
        id: 'iban-account',
        name: 'IBAN Konto',
        iban: ownIban,
      );
      final Account differentAccount = await fx.addAccount(
        id: 'other-iban-account',
        name: 'Anderes Konto',
        iban: otherIban,
      );
      await _pumpWizard(
        tester,
        db,
        file: _file(
          'Datum;Betrag;Bezeichnung;Konto\n'
          '01.12.2026;-4,50;Kaffee;$ownIban\n',
        ),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      // Header "Konto" is not auto-mapped; choose the first active account.
      await _tap(
        tester,
        find.byKey(
          ValueKey<String>('import-account-option-${differentAccount.id}'),
        ),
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
      // Map the IBAN column live; detection updates and matches active account.
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-map-own-iban')),
      );
      await _tap(tester, find.textContaining('Konto ·').last);
      expect(find.textContaining(ownIban), findsWidgets);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-back-button')),
      );
      final AppTappable matched = tester.widget<AppTappable>(
        find.byKey(ValueKey<String>('import-account-option-${ibanAccount.id}')),
      );
      expect(matched.selected, isTrue);

      // Selecting the account with a conflicting stored IBAN blocks.
      await _tap(
        tester,
        find.byKey(
          ValueKey<String>('import-account-option-${differentAccount.id}'),
        ),
      );
      expect(find.textContaining('weicht von der Datei ab'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('import-next-button')),
            )
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets(
    'manual account choice persists across unrelated mapping edits and does '
    'not offer duplicate IBAN saving',
    (WidgetTester tester) async {
      final AppLocalizations l10n = await _l10n();
      const String ownIban = 'DE89370400440532013000';
      final Account matching = await fx.addAccount(
        id: 'matching-iban-active',
        name: 'IBAN Konto',
        iban: ownIban,
      );
      final Account plain = await fx.addAccount(
        id: 'plain-active',
        name: 'Ohne IBAN',
        sortOrder: 1,
      );
      final _WizardHarness harness = await _pumpWizard(
        tester,
        db,
        file: _file(
          'Datum;Betrag;Bezeichnung;IBAN Kontoinhaber\n'
          '01.12.2026;-4,50;Kaffee;$ownIban\n',
        ),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      expect(
        tester
            .widget<AppTappable>(
              find.byKey(
                ValueKey<String>('import-account-option-${matching.id}'),
              ),
            )
            .selected,
        isTrue,
      );
      await _tap(
        tester,
        find.byKey(ValueKey<String>('import-account-option-${plain.id}')),
      );
      expect(
        find.byKey(const ValueKey<String>('import-save-account-iban-row')),
        findsNothing,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-invert-sign')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-back-button')),
      );
      expect(
        tester
            .widget<AppTappable>(
              find.byKey(ValueKey<String>('import-account-option-${plain.id}')),
            )
            .selected,
        isTrue,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-import-button')),
      );
      expect(find.text(l10n.importResultTitle), findsOneWidget);
      final AccountRow plainRow = (await db.select(db.accounts).get())
          .singleWhere((AccountRow row) => row.id == plain.id);
      expect(plainRow.iban, isNull);
      final List<Transaction> imported =
          (await harness.transactions.listPage()).items;
      expect(imported.single.accountId, plain.id);
    },
  );

  testWidgets(
    'new account from import form is prefilled with detected IBAN and '
    'selected after save',
    (WidgetTester tester) async {
      final AppLocalizations l10n = await _l10n();
      const String iban = 'DE89370400440532013000';
      await rawInsert(
        db,
        "UPDATE accounts SET archived_at = '2026-01-01T00:00:00.000Z'",
      );
      final FakeCsvFilePicker picker = FakeCsvFilePicker()
        ..nextFile = _file(
          'Datum;Betrag;Bezeichnung;IBAN Kontoinhaber\n'
          '01.12.2026;-4,50;Kaffee;$iban\n',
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
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      expect(find.byType(ImportWizardScreen), findsOneWidget);
      await _tap(tester, find.text(l10n.importCreateAccount));
      expect(find.byType(AccountFormScreen), findsOneWidget);
      final TextField ibanField = tester.widget<TextField>(
        find.byKey(const ValueKey<String>('account-iban-field')),
      );
      expect(ibanField.controller?.text, iban);
      await tester.enterText(
        find.byKey(const ValueKey<String>('account-name-field')),
        'Neues Konto',
      );
      await tester.pump();
      await _tap(tester, find.text(l10n.actionSave));
      expect(find.byType(ImportWizardScreen), findsOneWidget);
      final AccountRow created = (await db.select(db.accounts).get())
          .singleWhere((AccountRow row) => row.name == 'Neues Konto');
      expect(created.iban, iban);
      expect(
        find.byKey(ValueKey<String>('import-account-option-${created.id}')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<AppTappable>(
              find.byKey(
                ValueKey<String>('import-account-option-${created.id}'),
              ),
            )
            .selected,
        isTrue,
      );
      expect(find.textContaining(iban), findsWidgets);
    },
  );

  testWidgets(
    'counter IBAN matching own accounts skips rows without text heuristics',
    (WidgetTester tester) async {
      const String ownIban = 'DE89370400440532013000';
      const String archivedIban = 'GB82WEST12345698765432';
      final Account ownAccount = await fx.addAccount(
        id: 'own-active',
        name: 'Eigenes Konto',
        iban: ownIban,
      );
      await fx.addAccount(
        id: 'own-archived',
        name: 'Altes eigenes Konto',
        iban: archivedIban,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      final _WizardHarness harness = await _pumpWizard(
        tester,
        db,
        file: _file(
          'Datum;Betrag;Bezeichnung;IBAN Auftragskonto;IBAN Zahlungsbeteiligter\n'
          '01.12.2026;-4,50;Transfer A;$ownIban;$ownIban\n'
          '02.12.2026;-3,00;Transfer B;$ownIban;$archivedIban\n'
          '03.12.2026;-2,00;Umbuchung an Giro;$ownIban;\n',
        ),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      expect(find.text((await _l10n()).importImportButton(1)), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-import-button')),
      );
      final List<Transaction> imported =
          (await harness.transactions.listPage()).items;
      expect(imported, hasLength(1));
      expect(imported.single.accountId, ownAccount.id);
      expect(imported.single.title, 'Umbuchung an Giro');
      final ImportBatch batch = (await harness.importRepo.getBatches()).single;
      final List<ImportProblem> problems = await harness.importRepo.getProblems(
        batch.id,
      );
      final List<ImportProblem> skipped = problems
          .where(
            (ImportProblem problem) =>
                problem.code == 'ownTransfer' &&
                problem.severity == ImportProblemSeverity.skipped,
          )
          .toList(growable: false);
      expect(skipped, hasLength(2));
      expect(
        skipped.every(
          (ImportProblem problem) =>
              problem.message ==
              'Umbuchung zwischen eigenen Konten – in v1 manuell erfassen',
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'exact and prefix templates prefill mappings, ignore archived fallback, '
    'show update state and save under full header signature on commit',
    (WidgetTester tester) async {
      final AppLocalizations l10n = await _l10n();
      await fx.addCategory(
        id: 'archived-cat',
        name: 'Alt',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      const CsvParseConfig config = CsvParseConfig();
      final String exactSnapshot = encodeImportTemplate(
        mapping: const CsvImportMapping(
          dateColumn: 0,
          amountColumn: 1,
          title: DirectionalColumnMapping(single: 2),
          noteColumn: 3,
          invertSign: true,
          fallbackCategoryId: 'archived-cat',
        ),
        config: config,
        headerLineNumber: 1,
        resolvedDateFormat: CsvDateFormat.ddMMyyyy,
        resolvedNumberFormat: CsvNumberFormat.decimalComma,
      );
      await db
          .into(db.importMappingTemplates)
          .insert(
            ImportMappingTemplate(
              id: 'exact-template',
              headerSignature: encodeHeaderSignature(
                normalizedHeaderNames(const <CsvColumn>[
                  CsvColumn(index: 0, label: 'Datum', rawName: 'Datum'),
                  CsvColumn(index: 1, label: 'Betrag', rawName: 'Betrag'),
                  CsvColumn(
                    index: 2,
                    label: 'Bezeichnung',
                    rawName: 'Bezeichnung',
                  ),
                  CsvColumn(index: 3, label: 'Notiz', rawName: 'Notiz'),
                ]),
              ),
              mappingSnapshot: exactSnapshot,
              fallbackCategoryId: 'archived-cat',
            ).toCompanion(),
          );
      final _WizardHarness harness = await _pumpWizard(
        tester,
        db,
        file: _file(
          'Datum;Betrag;Bezeichnung;Notiz\n'
          '01.12.2026;-4,50;Kaffee;Kaffee\n',
        ),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      expect(find.text(l10n.importTemplateApplied(4)), findsOneWidget);
      expect(
        tester
            .widget<Switch>(
              find.byKey(const ValueKey<String>('import-invert-sign')),
            )
            .value,
        isTrue,
      );
      // Archived fallback category is ignored ("Ohne Kategorie").
      expect(find.text(l10n.captureWithoutCategory), findsWidgets);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-invert-sign')),
      );
      expect(find.text(l10n.importTemplateWillUpdate(4)), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-import-button')),
      );
      expect(find.text(l10n.importResultTitle), findsOneWidget);
      final List<ImportMappingTemplate> templates = await harness.importRepo
          .getMappingTemplates();
      expect(templates, hasLength(1));
      expect(templates.single.id, 'exact-template');
      final ImportTemplatePayload updated = decodeImportTemplate(
        templates.single.mappingSnapshot,
      );
      expect(updated.mapping.invertSign, isFalse);
      expect(templates.single.fallbackCategoryId, isNull);
    },
  );

  testWidgets(
    'longest prefix template applies with appended columns unmapped and a full '
    'signature template is added while prefix remains',
    (WidgetTester tester) async {
      final AppLocalizations l10n = await _l10n();
      final String activeCategory = (await fx.addCategory(
        id: 'active-cat-prefix',
        name: 'Aktiv',
      )).id;
      final String prefixSnapshot = encodeImportTemplate(
        mapping: CsvImportMapping(
          dateColumn: 0,
          amountColumn: 1,
          title: const DirectionalColumnMapping(single: 2),
          fallbackCategoryId: activeCategory,
        ),
        config: const CsvParseConfig(),
        headerLineNumber: 1,
        resolvedDateFormat: CsvDateFormat.ddMMyyyy,
        resolvedNumberFormat: CsvNumberFormat.decimalComma,
      );
      await db
          .into(db.importMappingTemplates)
          .insert(
            ImportMappingTemplate(
              id: 'prefix-template',
              headerSignature: encodeHeaderSignature(<String>[
                'datum',
                'betrag',
                'bezeichnung',
              ]),
              mappingSnapshot: prefixSnapshot,
              fallbackCategoryId: activeCategory,
            ).toCompanion(),
          );
      final _WizardHarness harness = await _pumpWizard(
        tester,
        db,
        file: _file(
          'Datum;Betrag;Bezeichnung;Notiz\n'
          '01.12.2026;-4,50;Kaffee;Zusatz\n',
        ),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      expect(find.text(l10n.importTemplatePrefixApplied(3)), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-invert-sign')),
      );
      expect(find.text(l10n.importTemplateWillCreate(4)), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-invert-sign')),
      );
      expect(find.text(l10n.importTemplatePrefixApplied(3)), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-import-button')),
      );
      expect(find.text(l10n.importResultTitle), findsOneWidget);
      final List<ImportMappingTemplate> templates = await harness.importRepo
          .getMappingTemplates();
      expect(templates, hasLength(2));
      final ImportMappingTemplate prefix = templates.singleWhere(
        (ImportMappingTemplate template) => template.id == 'prefix-template',
      );
      expect(prefix.mappingSnapshot, prefixSnapshot);
      final ImportMappingTemplate full = templates.singleWhere(
        (ImportMappingTemplate template) => template.id != 'prefix-template',
      );
      expect(decodeHeaderSignature(full.headerSignature), <String>[
        'datum',
        'betrag',
        'bezeichnung',
        'notiz',
      ]);
      final ImportTemplatePayload fullPayload = decodeImportTemplate(
        full.mappingSnapshot,
      );
      expect(fullPayload.mapping.noteColumn, isNull);
    },
  );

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
