import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/accounts/data/account_repository_provider.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/categories/data/category_repository_provider.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/recurring/data/drift_recurring_repository.dart';
import 'package:saldovo/features/recurring/data/recurring_repository_provider.dart';
import 'package:saldovo/features/recurring/domain/recurring_repository.dart';
import 'package:saldovo/features/recurring/presentation/recurring_form_screen.dart';
import 'package:saldovo/features/recurring/presentation/recurring_rules_screen.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/data/transaction_repository_provider.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';

import '../../helpers/controllable_recurring_repository.dart';
import '../../helpers/database_fixture.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/router_app.dart';

DateTime _fixedNow() => DateTime(2026, 12, 24, 12);

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _pumpList(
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
    RecurringRulesScreen(clock: clock ?? _fixedNow),
    textScale: textScale,
    surfaceSize: surfaceSize,
    overrides: <Override>[
      transactionRepositoryProvider.overrideWithValue(transactions),
      accountRepositoryProvider.overrideWithValue(
        DriftAccountRepository(db, transactions: transactions),
      ),
      categoryRepositoryProvider.overrideWithValue(DriftCategoryRepository(db)),
      recurringRepositoryProvider.overrideWithValue(recurring),
    ],
  );
  await tester.pumpAndSettle();
}

Finder _row(String id) => find.byKey(ValueKey<String>('recurring-row-$id'));

Finder _rowText(String id, String text) =>
    find.descendant(of: _row(id), matching: find.text(text));

void main() {
  late AppDatabase db;
  late DbFixture fx;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
  });

  tearDown(() => db.close());

  testWidgets(
    'empty state shows title, description, CTA and + action without sections',
    (WidgetTester tester) async {
      await _pumpList(tester, db);
      final AppLocalizations l10n = await _l10n();

      expect(find.byType(RecurringRulesScreen), findsOneWidget);
      expect(find.text(l10n.recurringTitle), findsWidgets);
      expect(find.text(l10n.recurringEmptyTitle), findsOneWidget);
      expect(find.text(l10n.recurringEmptyDescription), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, l10n.recurringCreate),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('recurring-create-button')),
        findsOneWidget,
      );
      expect(
        find.text(l10n.recurringSectionActive.toUpperCase()),
        findsNothing,
      );
      expect(
        find.text(l10n.recurringSectionPaused.toUpperCase()),
        findsNothing,
      );
      expect(find.text(l10n.recurringSectionEnded.toUpperCase()), findsNothing);
    },
  );

  testWidgets(
    'shows active, paused and ended sections sorted with status badges, '
    'plan summaries and next due dates',
    (WidgetTester tester) async {
      final String source = (await fx.addAccount(
        id: 'src',
        name: 'Girokonto',
      )).id;
      final String target = (await fx.addAccount(
        id: 'dst',
        name: 'Sparkonto',
        sortOrder: 1,
      )).id;
      final String archivedAccount = (await fx.addAccount(
        id: 'old-account',
        name: 'Altkonto',
        sortOrder: 2,
        archivedAt: DateTime.utc(2026, 1, 1),
      )).id;
      final String food = (await fx.addCategory(
        id: 'food',
        name: 'Lebensmittel',
      )).id;
      final String archivedCategory = (await fx.addCategory(
        id: 'old-category',
        name: 'Altkategorie',
        archivedAt: DateTime.utc(2026, 1, 1),
      )).id;

      await fx.addRecurringRule(
        id: 'a-miete',
        accountId: source,
        categoryId: food,
        title: 'Miete',
        amountCents: 2500,
        startDate: '2026-12-31',
        anchorMonth: 12,
        anchorDay: 31,
        nextDueDate: '2026-12-31',
      );
      await fx.addRecurringRule(
        id: 'a-apfel',
        accountId: source,
        categoryId: food,
        title: 'Apfel',
        amountCents: 5000,
        type: TransactionType.income,
        startDate: '2026-12-31',
        anchorMonth: 12,
        anchorDay: 31,
        nextDueDate: '2026-12-31',
      );
      await fx.addRecurringRule(
        id: 'a-yearly',
        accountId: source,
        categoryId: food,
        title: 'Zeta',
        startDate: '2026-06-15',
        anchorMonth: 6,
        anchorDay: 15,
        intervalMonths: 12,
        nextDueDate: '2027-06-15',
      );
      await fx.addRecurringRule(
        id: 'a-transfer',
        accountId: source,
        targetAccountId: target,
        title: 'Sparrate',
        type: TransactionType.transfer,
        categoryId: null,
        amountCents: 10000,
        startDate: '2026-12-24',
        anchorMonth: 12,
        anchorDay: 24,
        intervalMonths: 3,
        nextDueDate: '2027-03-24',
        endDate: '2027-12-31',
      );
      await fx.addRecurringRule(
        id: 'p-manual',
        accountId: source,
        categoryId: food,
        title: 'Pausiert manuell',
        startDate: '2026-01-20',
        anchorMonth: 1,
        anchorDay: 20,
        nextDueDate: '2026-12-20',
        paused: true,
      );
      await fx.addRecurringRule(
        id: 'p-account',
        accountId: archivedAccount,
        categoryId: food,
        title: 'Konto archiviert',
        startDate: '2026-01-21',
        anchorMonth: 1,
        anchorDay: 21,
        nextDueDate: '2026-12-21',
        paused: true,
      );
      await fx.addRecurringRule(
        id: 'p-category',
        accountId: source,
        categoryId: archivedCategory,
        title: 'Kategorie archiviert',
        startDate: '2026-01-22',
        anchorMonth: 1,
        anchorDay: 22,
        nextDueDate: '2026-12-22',
        paused: true,
      );
      await fx.addRecurringRule(
        id: 'e-ended',
        accountId: source,
        categoryId: food,
        title: 'Altvertrag',
        startDate: '2026-01-31',
        anchorMonth: 1,
        anchorDay: 31,
        nextDueDate: '2027-01-31',
        endDate: '2026-12-31',
        paused: true,
      );
      await fx.addRecurringRule(
        id: 'deleted',
        accountId: source,
        title: 'Gelöscht',
        deletedAt: DateTime.utc(2026, 12, 24),
      );

      await _pumpList(tester, db, surfaceSize: const Size(800, 2200));
      final AppLocalizations l10n = await _l10n();

      expect(_row('deleted'), findsNothing);
      expect(
        find.text(l10n.recurringSectionActive.toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.text(l10n.recurringSectionPaused.toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.text(l10n.recurringSectionEnded.toUpperCase()),
        findsOneWidget,
      );
      expect(
        tester
            .getTopLeft(find.text(l10n.recurringSectionActive.toUpperCase()))
            .dy,
        lessThan(
          tester
              .getTopLeft(find.text(l10n.recurringSectionPaused.toUpperCase()))
              .dy,
        ),
      );
      expect(
        tester
            .getTopLeft(find.text(l10n.recurringSectionPaused.toUpperCase()))
            .dy,
        lessThan(
          tester
              .getTopLeft(find.text(l10n.recurringSectionEnded.toUpperCase()))
              .dy,
        ),
      );

      // Active order: due date ascending, then title (Apfel before Miete).
      expect(
        tester.getTopLeft(find.text('Apfel')).dy,
        lessThan(tester.getTopLeft(find.text('Miete')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Miete')).dy,
        lessThan(tester.getTopLeft(find.text('Sparrate')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Sparrate')).dy,
        lessThan(tester.getTopLeft(find.text('Zeta')).dy),
      );
      // Paused order: due date ascending.
      expect(
        tester.getTopLeft(find.text('Pausiert manuell')).dy,
        lessThan(tester.getTopLeft(find.text('Konto archiviert')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Konto archiviert')).dy,
        lessThan(tester.getTopLeft(find.text('Kategorie archiviert')).dy),
      );

      expect(find.text(l10n.recurringBadgeActive), findsNWidgets(4));
      expect(find.text(l10n.recurringBadgePaused), findsOneWidget);
      expect(find.text(l10n.recurringPauseReasonAccount), findsOneWidget);
      expect(find.text(l10n.recurringPauseReasonCategory), findsOneWidget);
      expect(find.text(l10n.recurringBadgeEnded), findsOneWidget);

      expect(
        _rowText('a-miete', AppFormats.currencyCents(-2500)),
        findsOneWidget,
      );
      expect(
        _rowText('a-apfel', '+${AppFormats.currencyCents(5000)}'),
        findsOneWidget,
      );
      expect(
        _rowText('a-transfer', AppFormats.currencyCents(10000)),
        findsOneWidget,
      );

      expect(find.text(l10n.recurringPlanMonthly(31)), findsWidgets);
      expect(find.text(l10n.recurringPlanYearly('Juni', 15)), findsOneWidget);
      expect(
        find.text(
          l10n.recurringPlanUntil(
            l10n.recurringPlanEveryMonths(3, 'Dezember', 24),
            '31. Dez 2027',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.text(l10n.recurringNextDue('31. Dez 2026')),
        findsNWidgets(2),
      );
      expect(find.text('Girokonto · Lebensmittel'), findsWidgets);
      expect(find.text('Girokonto → Sparkonto'), findsOneWidget);

      // Overflow actions follow the derived status.
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-overflow-a-miete')),
      );
      expect(find.text(l10n.actionEdit), findsOneWidget);
      expect(find.text(l10n.recurringActionPause), findsOneWidget);
      expect(find.text(l10n.recurringActionSkip), findsOneWidget);
      expect(find.text(l10n.actionDelete), findsOneWidget);
      expect(find.text(l10n.recurringActionResume), findsNothing);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-overflow-p-manual')),
      );
      expect(find.text(l10n.recurringActionResume), findsOneWidget);
      expect(find.text(l10n.recurringActionPause), findsNothing);
      expect(find.text(l10n.recurringActionSkip), findsNothing);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-overflow-e-ended')),
      );
      expect(find.text(l10n.actionEdit), findsOneWidget);
      expect(find.text(l10n.actionDelete), findsOneWidget);
      expect(find.text(l10n.recurringActionPause), findsNothing);
      expect(find.text(l10n.recurringActionResume), findsNothing);
      expect(find.text(l10n.recurringActionSkip), findsNothing);
    },
  );

  testWidgets('skip confirms with date, advances pointers and has no undo', (
    WidgetTester tester,
  ) async {
    final String accountId = (await fx.addAccount(id: 'a', name: 'Giro')).id;
    await fx.addCategory(id: 'c', name: 'Wohnen');
    await fx.addRecurringRule(
      id: 'r-skip',
      accountId: accountId,
      categoryId: 'c',
      startDate: '2026-09-24',
      anchorMonth: 9,
      anchorDay: 24,
      nextDueDate: '2026-11-24',
    );
    await _pumpList(tester, db);
    final AppLocalizations l10n = await _l10n();

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-overflow-r-skip')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-skip-r-skip')),
    );
    expect(find.text(l10n.recurringSkipDialogTitle), findsOneWidget);
    expect(
      find.text(l10n.recurringSkipDialogBody('24. Nov 2026')),
      findsOneWidget,
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-skip-cancel')),
    );
    expect(
      (await DriftRecurringRepository(
        db,
        DriftTransactionRepository(db),
      ).getById('r-skip'))!.lastHandledDate,
      isNull,
    );

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-overflow-r-skip')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-skip-r-skip')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-skip-confirm')),
    );
    final rule = (await DriftRecurringRepository(
      db,
      DriftTransactionRepository(db),
    ).getById('r-skip'))!;
    expect(rule.lastHandledDate, '2026-11-24');
    expect(rule.nextDueDate, '2026-12-24');
    expect(find.text(l10n.recurringNextDue('24. Dez 2026')), findsOneWidget);
    expect(find.text(l10n.actionUndo), findsNothing);
  });

  testWidgets('pause stops generation and resume catches up only new dates', (
    WidgetTester tester,
  ) async {
    final String accountId = (await fx.addAccount(id: 'a', name: 'Giro')).id;
    await fx.addCategory(id: 'c', name: 'Wohnen');
    await fx.addRecurringRule(
      id: 'r-active',
      accountId: accountId,
      categoryId: 'c',
      startDate: '2026-09-24',
      anchorMonth: 9,
      anchorDay: 24,
      nextDueDate: '2026-12-24',
    );
    await fx.addRecurringRule(
      id: 'r-paused',
      accountId: accountId,
      categoryId: 'c',
      startDate: '2026-09-24',
      anchorMonth: 9,
      anchorDay: 24,
      nextDueDate: '2026-10-24',
      lastHandledDate: '2026-09-24',
      paused: true,
    );
    await _pumpList(tester, db);
    final AppLocalizations l10n = await _l10n();

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-overflow-r-active')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-pause-r-active')),
    );
    final repo = DriftRecurringRepository(db, DriftTransactionRepository(db));
    expect((await repo.getById('r-active'))!.paused, isTrue);
    expect(await repo.catchUpDue(today: '2026-12-24'), 0);
    expect(
      find.text(l10n.recurringSectionPaused.toUpperCase()),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(_row('r-active')).dy,
      greaterThan(
        tester
            .getTopLeft(find.text(l10n.recurringSectionPaused.toUpperCase()))
            .dy,
      ),
    );

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-overflow-r-paused')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-resume-r-paused')),
    );
    final resumed = (await repo.getById('r-paused'))!;
    expect(resumed.paused, isFalse);
    expect(resumed.nextDueDate, '2027-01-24');
    final txRows = await db
        .customSelect(
          'SELECT occurrence_date FROM transactions '
          "WHERE recurring_rule_id = 'r-paused'",
        )
        .get();
    expect(
      txRows.map((row) => row.read<String>('occurrence_date')).toList(),
      <String>['2026-12-24'],
    );
    expect(_row('r-paused'), findsOneWidget);
    expect(find.text(l10n.recurringBadgeActive), findsOneWidget);
  });

  testWidgets(
    'catch-up failure after resume shows a non-blocking retry banner that '
    'clears after an idempotent retry',
    (WidgetTester tester) async {
      final String accountId = (await fx.addAccount(id: 'a', name: 'Giro')).id;
      await fx.addCategory(id: 'c', name: 'Wohnen');
      await fx.addRecurringRule(
        id: 'r-resume',
        accountId: accountId,
        categoryId: 'c',
        startDate: '2026-09-24',
        anchorMonth: 9,
        anchorDay: 24,
        nextDueDate: '2026-10-24',
        lastHandledDate: '2026-09-24',
        paused: true,
      );
      final ControllableRecurringRepository repo =
          ControllableRecurringRepository(
            DriftRecurringRepository(db, DriftTransactionRepository(db)),
          )..failCatchUp = true;
      await _pumpList(tester, db, repository: repo);
      final AppLocalizations l10n = await _l10n();

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-overflow-r-resume')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-resume-r-resume')),
      );
      expect(find.text(l10n.recurringCatchUpError), findsOneWidget);
      expect(find.text(l10n.actionRetry), findsOneWidget);
      expect(_row('r-resume'), findsOneWidget);

      repo.failCatchUp = false;
      await _tap(tester, find.text(l10n.actionRetry));
      expect(find.text(l10n.recurringCatchUpError), findsNothing);
      expect(find.text(l10n.recurringNextDue('24. Jan 2027')), findsOneWidget);
      final List<String> occurrences =
          (await db
                  .customSelect(
                    'SELECT occurrence_date FROM transactions '
                    "WHERE recurring_rule_id = 'r-resume' "
                    'ORDER BY occurrence_date',
                  )
                  .get())
              .map((row) => row.read<String>('occurrence_date'))
              .toList();
      expect(occurrences, <String>['2026-12-24']);

      // A second trigger does not duplicate the occurrence or resurrect the
      // banner.
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-overflow-r-resume')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-pause-r-resume')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-overflow-r-resume')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-resume-r-resume')),
      );
      expect(find.text(l10n.recurringCatchUpError), findsNothing);
      final occurrencesAfter = await db
          .customSelect(
            'SELECT occurrence_date FROM transactions '
            "WHERE recurring_rule_id = 'r-resume'",
          )
          .get();
      expect(occurrencesAfter, hasLength(1));
    },
  );

  testWidgets('delete confirms with retained bookings hint and soft-deletes', (
    WidgetTester tester,
  ) async {
    final String accountId = (await fx.addAccount(id: 'a', name: 'Giro')).id;
    await fx.addCategory(id: 'c', name: 'Wohnen');
    await fx.addRecurringRule(
      id: 'r-delete',
      accountId: accountId,
      categoryId: 'c',
      startDate: '2026-12-24',
      anchorMonth: 12,
      anchorDay: 24,
      nextDueDate: '2026-12-24',
    );
    final tx = await fx.addTransaction(
      accountId: accountId,
      categoryId: 'c',
      amountCents: 2500,
      occurredAt: '2026-11-24T00:00',
      recurringRuleId: 'r-delete',
      occurrenceDate: '2026-11-24',
    );
    await _pumpList(tester, db);
    final AppLocalizations l10n = await _l10n();

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-overflow-r-delete')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-delete-r-delete')),
    );
    expect(find.text(l10n.recurringDeleteDialogTitle), findsOneWidget);
    expect(find.text(l10n.recurringDeleteDialogBody), findsOneWidget);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-delete-cancel')),
    );
    expect(_row('r-delete'), findsOneWidget);

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-overflow-r-delete')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-delete-r-delete')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-delete-confirm')),
    );
    expect(_row('r-delete'), findsNothing);
    final repo = DriftRecurringRepository(db, DriftTransactionRepository(db));
    expect((await repo.getById('r-delete'))!.deletedAt, isNotNull);
    expect(await repo.getAll(), isEmpty);
    final kept = await db
        .customSelect(
          'SELECT id FROM transactions WHERE id = ?',
          variables: [Variable<String>(tx.id)],
        )
        .get();
    expect(kept, hasLength(1));
  });

  testWidgets('load and action errors show retryable banners', (
    WidgetTester tester,
  ) async {
    final String accountId = (await fx.addAccount(id: 'a', name: 'Giro')).id;
    await fx.addCategory(id: 'c', name: 'Wohnen');
    await fx.addRecurringRule(
      id: 'r-1',
      accountId: accountId,
      categoryId: 'c',
      startDate: '2026-09-24',
      anchorMonth: 9,
      anchorDay: 24,
      nextDueDate: '2026-11-24',
    );
    final ControllableRecurringRepository repo =
        ControllableRecurringRepository(
          DriftRecurringRepository(db, DriftTransactionRepository(db)),
        )..failGetAll = true;
    await _pumpList(tester, db, repository: repo);
    final AppLocalizations l10n = await _l10n();

    expect(find.text(l10n.recurringLoadError), findsOneWidget);
    repo.failGetAll = false;
    await _tap(tester, find.widgetWithText(FilledButton, l10n.actionRetry));
    expect(_row('r-1'), findsOneWidget);

    repo.failSkip = true;
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-overflow-r-1')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-skip-r-1')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-skip-confirm')),
    );
    expect(find.text(l10n.errorStorage), findsOneWidget);
    expect(_row('r-1'), findsOneWidget);

    repo.failSkip = false;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.text(l10n.errorStorage), findsNothing);
    expect(find.text(l10n.recurringNextDue('24. Dez 2026')), findsOneWidget);
  });

  testWidgets('More entry and row navigation open create and edit routes', (
    WidgetTester tester,
  ) async {
    final String accountId = (await fx.addAccount(id: 'a', name: 'Giro')).id;
    await fx.addCategory(id: 'c', name: 'Wohnen');
    await fx.addRecurringRule(
      id: 'r-nav',
      accountId: accountId,
      categoryId: 'c',
      startDate: '2026-12-24',
      anchorMonth: 12,
      anchorDay: 24,
      nextDueDate: '2026-12-24',
    );
    await pumpRouterApp(tester, db, initialLocation: '/more/entry/recurring');
    final AppLocalizations l10n = await _l10n();

    expect(find.byType(RecurringRulesScreen), findsOneWidget);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('recurring-create-button')),
    );
    expect(find.byType(RecurringFormScreen), findsOneWidget);
    expect(find.text(l10n.recurringCreateTitle), findsWidgets);
    await _tap(tester, find.bySemanticsLabel(l10n.actionBack));
    expect(find.byType(RecurringRulesScreen), findsOneWidget);

    await _tap(tester, find.text(AppFormats.currencyCents(-2500)));
    expect(find.byType(RecurringFormScreen), findsOneWidget);
    expect(find.text(l10n.recurringEditTitle), findsWidgets);
  });

  testWidgets('list reflows at 200 % text in narrow portrait and landscape', (
    WidgetTester tester,
  ) async {
    final String accountId = (await fx.addAccount(
      id: 'a',
      name: 'Sehr langes Girokonto mit Zusatz',
    )).id;
    await fx.addCategory(id: 'c', name: 'Langnamige Kategorie mit Zusatz');
    await fx.addRecurringRule(
      id: 'r-long',
      accountId: accountId,
      categoryId: 'c',
      title: 'Sehr lange wiederkehrende Bezeichnung mit Zusatz',
      startDate: '2026-12-24',
      anchorMonth: 12,
      anchorDay: 24,
      nextDueDate: '2027-12-31',
      intervalMonths: 3,
      endDate: '2028-12-31',
    );
    await _pumpList(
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
