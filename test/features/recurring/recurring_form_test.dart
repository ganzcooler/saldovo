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
import 'package:saldovo/features/recurring/data/drift_recurring_repository.dart';
import 'package:saldovo/features/recurring/data/recurring_repository_provider.dart';
import 'package:saldovo/features/recurring/domain/recurring_repository.dart';
import 'package:saldovo/features/recurring/domain/recurring_rule.dart';
import 'package:saldovo/features/recurring/presentation/recurring_form_routes.dart';
import 'package:saldovo/features/recurring/presentation/recurring_form_screen.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/data/transaction_repository_provider.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';

import '../../helpers/controllable_recurring_repository.dart';
import '../../helpers/database_fixture.dart';
import '../../helpers/pump_app.dart';

DateTime _fixedNow() => DateTime(2026, 12, 24, 12);

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enterText(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pump();
}

List<Override> _overrides(AppDatabase db, RecurringRepository recurring) {
  final TransactionRepository transactions = DriftTransactionRepository(db);
  return <Override>[
    transactionRepositoryProvider.overrideWithValue(transactions),
    accountRepositoryProvider.overrideWithValue(
      DriftAccountRepository(db, transactions: transactions),
    ),
    categoryRepositoryProvider.overrideWithValue(DriftCategoryRepository(db)),
    recurringRepositoryProvider.overrideWithValue(recurring),
  ];
}

Future<void> _pumpCreate(
  WidgetTester tester,
  AppDatabase db, {
  DateTime Function()? clock,
  RecurringRepository? repository,
  double textScale = 1,
  Size? surfaceSize,
}) async {
  final TransactionRepository transactions = DriftTransactionRepository(db);
  final RecurringRepository recurring =
      repository ?? DriftRecurringRepository(db, transactions);
  await pumpTestApp(
    tester,
    RecurringCreateScreen(clock: clock ?? _fixedNow),
    textScale: textScale,
    surfaceSize: surfaceSize,
    overrides: _overrides(db, recurring),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpEdit(
  WidgetTester tester,
  AppDatabase db,
  String ruleId, {
  DateTime Function()? clock,
  RecurringRepository? repository,
}) async {
  final TransactionRepository transactions = DriftTransactionRepository(db);
  final RecurringRepository recurring =
      repository ?? DriftRecurringRepository(db, transactions);
  await pumpTestApp(
    tester,
    RecurringEditScreen(ruleId: ruleId, clock: clock ?? _fixedNow),
    overrides: _overrides(db, recurring),
  );
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late String accountId;
  late String categoryId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    accountId = (await fx.addAccount(id: 'a', name: 'Girokonto')).id;
    await fx.addAccount(id: 'b', name: 'Sparkonto', sortOrder: 1);
    categoryId = (await fx.addCategory(id: 'c', name: 'Wohnen')).id;
  });

  tearDown(() => db.close());

  testWidgets(
    'create validates inline with focus and saves a monthly rule at month end',
    (WidgetTester tester) async {
      await _pumpCreate(tester, db);
      final AppLocalizations l10n = await _l10n();

      expect(find.byType(RecurringFormScreen), findsOneWidget);
      expect(find.text(l10n.recurringCreateTitle), findsWidgets);
      expect(find.text(l10n.recurringDueDayHint), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('recurring-start-date-row')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('recurring-start-date-readonly')),
        findsNothing,
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-save-button')),
      );
      expect(find.text(l10n.captureAmountRequired), findsOneWidget);
      expect(find.text(l10n.captureTitleRequired), findsOneWidget);
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'recurring-amount',
      );

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-amount-field')),
        '12,50',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-title-field')),
        'Miete',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-due-day-field')),
        '32',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-save-button')),
      );
      expect(find.text(l10n.recurringDueDayInvalid), findsOneWidget);
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'recurring-due-day',
      );

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-due-day-field')),
        '31',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-category-row')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-category-option-c')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-save-button')),
      );

      final RecurringRule saved = (await DriftRecurringRepository(
        db,
        DriftTransactionRepository(db),
      ).getAll()).single;
      expect(saved.type, TransactionType.expense);
      expect(saved.amountCents, 1250);
      expect(saved.title, 'Miete');
      expect(saved.accountId, accountId);
      expect(saved.categoryId, categoryId);
      expect(saved.intervalMonths, 1);
      expect(saved.startDate, '2026-12-24');
      expect(saved.anchorMonth, 12);
      expect(saved.anchorDay, 31);
      expect(saved.nextDueDate, '2026-12-31');
      expect(saved.paused, isFalse);
      expect(find.text(l10n.recurringSavedMessage), findsOneWidget);
    },
  );

  testWidgets(
    'schedule controls expose intervals, anchor month, due day hint and date '
    'bounds; type switches clear incompatible fields',
    (WidgetTester tester) async {
      await _pumpCreate(tester, db);
      final AppLocalizations l10n = await _l10n();

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-amount-field')),
        '30,00',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-title-field')),
        'Abo',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-category-row')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-category-option-c')),
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-payee-field')),
        'Netflix',
      );

      await _tap(tester, find.text(l10n.transactionTypeTransfer));
      expect(
        find.byKey(const ValueKey<String>('recurring-category-row')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('recurring-payee-field')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('recurring-target-row')),
        findsOneWidget,
      );
      expect(find.text('Sparkonto'), findsOneWidget);

      await _tap(tester, find.text(l10n.transactionTypeExpense));
      expect(
        find.byKey(const ValueKey<String>('recurring-target-row')),
        findsNothing,
      );
      expect(find.text(l10n.captureWithoutCategory), findsOneWidget);
      final TextField payeeField = tester.widget<TextField>(
        find.byKey(const ValueKey<String>('recurring-payee-field')),
      );
      expect(payeeField.controller?.text, isEmpty);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-category-row')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-category-option-c')),
      );

      await _tap(tester, find.text(l10n.recurringIntervalCustomOption));
      expect(
        find.byKey(const ValueKey<String>('recurring-custom-interval-field')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('recurring-anchor-month-row')),
        findsOneWidget,
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-custom-interval-field')),
        '3',
      );
      expect(
        find.byKey(const ValueKey<String>('recurring-anchor-month-row')),
        findsOneWidget,
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-custom-interval-field')),
        '1',
      );
      expect(
        find.byKey(const ValueKey<String>('recurring-anchor-month-row')),
        findsNothing,
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-custom-interval-field')),
        '3',
      );

      await _tap(tester, find.text(l10n.recurringIntervalYearly));
      expect(
        find.byKey(const ValueKey<String>('recurring-custom-interval-field')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('recurring-anchor-month-row')),
        findsOneWidget,
      );
      await _tap(tester, find.text(l10n.recurringIntervalCustomOption));
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-custom-interval-field')),
        '3',
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-anchor-month-row')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-month-option-2')),
      );
      expect(find.text('Februar'), findsOneWidget);
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-due-day-field')),
        '31',
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-end-date-row')),
      );
      final DatePickerDialog endPicker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(endPicker.firstDate, DateTime(2026, 12, 24));
      final BuildContext dialogContext = tester.element(
        find.byType(DatePickerDialog),
      );
      await tester.tap(
        find
            .text(MaterialLocalizations.of(dialogContext).cancelButtonLabel)
            .last,
      );
      await tester.pumpAndSettle();

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-start-date-row')),
      );
      final DatePickerDialog startPicker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(startPicker.firstDate, DateTime(2026, 12, 24));
      expect(startPicker.initialDate, DateTime(2026, 12, 24));
      final BuildContext startDialogContext = tester.element(
        find.byType(DatePickerDialog),
      );
      await tester.tap(
        find
            .text(
              MaterialLocalizations.of(startDialogContext).cancelButtonLabel,
            )
            .last,
      );
      await tester.pumpAndSettle();

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-save-button')),
      );
      final RecurringRule saved = (await DriftRecurringRepository(
        db,
        DriftTransactionRepository(db),
      ).getAll()).single;
      expect(saved.intervalMonths, 3);
      expect(saved.anchorMonth, 2);
      expect(saved.anchorDay, 31);
      expect(saved.startDate, '2026-12-24');
      expect(saved.nextDueDate, '2027-02-28');
      expect(saved.endDate, isNull);
      expect(saved.categoryId, categoryId);
      expect(saved.payee, isNull);
    },
  );

  testWidgets('create requires an active account, not just a category', (
    WidgetTester tester,
  ) async {
    await db.delete(db.accounts).go();
    await _pumpCreate(tester, db);
    final AppLocalizations l10n = await _l10n();

    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('recurring-amount-field')),
      '10,00',
    );
    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('recurring-title-field')),
      'Test',
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-save-button')),
    );
    expect(find.text(l10n.captureAccountRequired), findsWidgets);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'recurring-account');
  });

  testWidgets(
    'edit keeps pointers on content changes, recalculates on plan changes and '
    'shows immutable start date',
    (WidgetTester tester) async {
      await fx.addRecurringRule(
        id: 'r-edit',
        accountId: accountId,
        categoryId: categoryId,
        title: 'Alt',
        amountCents: 2500,
        startDate: '2026-01-31',
        anchorMonth: 1,
        anchorDay: 31,
        nextDueDate: '2026-12-31',
        lastHandledDate: '2026-11-30',
        endDate: '2027-12-31',
      );
      await _pumpEdit(tester, db, 'r-edit');
      final AppLocalizations l10n = await _l10n();
      final repo = DriftRecurringRepository(db, DriftTransactionRepository(db));

      expect(find.text(l10n.recurringEditTitle), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('recurring-start-date-row')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('recurring-start-date-readonly')),
        findsOneWidget,
      );
      expect(find.text(l10n.recurringStartDateFixedHint), findsOneWidget);
      expect(find.text('31.12.2027'), findsOneWidget);

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-title-field')),
        'Neu',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-amount-field')),
        '30,00',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-save-button')),
      );
      RecurringRule updated = (await repo.getById('r-edit'))!;
      expect(updated.title, 'Neu');
      expect(updated.amountCents, 3000);
      expect(updated.nextDueDate, '2026-12-31');
      expect(updated.lastHandledDate, '2026-11-30');
      expect(updated.startDate, '2026-01-31');
      expect(find.text(l10n.recurringSavedMessage), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('recurring-due-day-field')),
        '15',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-save-button')),
      );
      updated = (await repo.getById('r-edit'))!;
      expect(updated.anchorDay, 15);
      expect(updated.nextDueDate, '2027-01-15');
      expect(updated.lastHandledDate, '2026-11-30');
    },
  );

  testWidgets(
    'edited archived references stay visible and block saving until an active '
    'replacement is selected',
    (WidgetTester tester) async {
      final String oldAccount = (await fx.addAccount(
        id: 'old-a',
        name: 'Altkonto',
        archivedAt: DateTime.utc(2026, 1, 1),
      )).id;
      final String oldCategory = (await fx.addCategory(
        id: 'old-c',
        name: 'Altkategorie',
        archivedAt: DateTime.utc(2026, 1, 1),
      )).id;
      await fx.addRecurringRule(
        id: 'r-arch',
        accountId: oldAccount,
        categoryId: oldCategory,
        title: 'Archiviert',
        startDate: '2026-01-24',
        anchorMonth: 1,
        anchorDay: 24,
        nextDueDate: '2026-12-24',
        paused: true,
      );
      await _pumpEdit(tester, db, 'r-arch');
      final AppLocalizations l10n = await _l10n();
      final repo = DriftRecurringRepository(db, DriftTransactionRepository(db));

      expect(find.text('Altkonto'), findsOneWidget);
      expect(find.text('Altkategorie'), findsOneWidget);
      expect(find.text(l10n.captureAccountArchived), findsNothing);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-save-button')),
      );
      expect(find.text(l10n.captureAccountArchived), findsOneWidget);
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'recurring-account',
      );
      expect((await repo.getById('r-arch'))!.accountId, oldAccount);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-account-row')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-account-option-a')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-category-row')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-category-option-c')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-save-button')),
      );
      final RecurringRule updated = (await repo.getById('r-arch'))!;
      expect(updated.accountId, accountId);
      expect(updated.categoryId, categoryId);
      expect(updated.paused, isTrue);
      expect(find.text(l10n.captureAccountArchived), findsNothing);
    },
  );

  testWidgets('clearing end_date revives an ended rule and runs catch-up', (
    WidgetTester tester,
  ) async {
    await fx.addRecurringRule(
      id: 'r-ended',
      accountId: accountId,
      categoryId: categoryId,
      title: 'Beendet',
      startDate: '2026-01-24',
      anchorMonth: 1,
      anchorDay: 24,
      nextDueDate: '2026-12-24',
      endDate: '2026-11-30',
    );
    await _pumpEdit(tester, db, 'r-ended');
    final AppLocalizations l10n = await _l10n();
    final repo = DriftRecurringRepository(db, DriftTransactionRepository(db));

    expect(find.text('30.11.2026'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('recurring-end-date-clear')),
      findsOneWidget,
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-end-date-clear')),
    );
    expect(find.text(l10n.recurringNoEndDate), findsOneWidget);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-save-button')),
    );
    final RecurringRule revived = (await repo.getById('r-ended'))!;
    expect(revived.endDate, isNull);
    expect(revived.nextDueDate, '2027-01-24');
    expect(find.text(l10n.recurringSavedWithOccurrences(1)), findsOneWidget);
    final occurrences = await db
        .customSelect(
          'SELECT occurrence_date FROM transactions '
          "WHERE recurring_rule_id = 'r-ended'",
        )
        .get();
    expect(
      occurrences.map((row) => row.read<String>('occurrence_date')).toList(),
      <String>['2026-12-24'],
    );
  });

  testWidgets('catch-up failure after create does not duplicate the rule', (
    WidgetTester tester,
  ) async {
    final ControllableRecurringRepository repo =
        ControllableRecurringRepository(
          DriftRecurringRepository(db, DriftTransactionRepository(db)),
        )..failCatchUp = true;
    await _pumpCreate(tester, db, repository: repo);
    final AppLocalizations l10n = await _l10n();

    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('recurring-amount-field')),
      '15,00',
    );
    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('recurring-title-field')),
      'Einmalig',
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-save-button')),
    );
    expect(find.text(l10n.errorStorage), findsNothing);
    expect(find.text(l10n.recurringSavedMessage), findsOneWidget);
    final rules = await DriftRecurringRepository(
      db,
      DriftTransactionRepository(db),
    ).getAll();
    expect(rules, hasLength(1));
    expect(rules.single.title, 'Einmalig');
  });

  testWidgets('save failure keeps input and retry banner saves successfully', (
    WidgetTester tester,
  ) async {
    final ControllableRecurringRepository repo =
        ControllableRecurringRepository(
          DriftRecurringRepository(db, DriftTransactionRepository(db)),
        )..failInsert = true;
    await _pumpCreate(tester, db, repository: repo);
    final AppLocalizations l10n = await _l10n();

    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('recurring-amount-field')),
      '15,00',
    );
    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('recurring-title-field')),
      'Retry',
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-save-button')),
    );
    expect(find.text(l10n.errorStorage), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    repo.failInsert = false;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.text(l10n.errorStorage), findsNothing);
    final rules = await DriftRecurringRepository(
      db,
      DriftTransactionRepository(db),
    ).getAll();
    expect(rules, hasLength(1));
    expect(rules.single.title, 'Retry');
    expect(find.text(l10n.recurringSavedWithOccurrences(1)), findsOneWidget);
  });

  testWidgets('form reflows at 200 % text in narrow portrait and landscape', (
    WidgetTester tester,
  ) async {
    await _pumpCreate(
      tester,
      db,
      textScale: 2,
      surfaceSize: const Size(320, 568),
    );
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(const Size(800, 400));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
