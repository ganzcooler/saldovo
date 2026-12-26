import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/ids/uuid_v7.dart';
import 'package:saldovo/features/accounts/data/account_repository_provider.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/accounts/domain/account_repository.dart';
import 'package:saldovo/features/accounts/presentation/account_detail_screen.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/data/transaction_repository_provider.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';
import 'package:saldovo/features/transactions/presentation/capture_screen.dart';

import '../../helpers/controllable_account_repository.dart';
import '../../helpers/database_fixture.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/router_app.dart';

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

void main() {
  late AppDatabase db;
  late DbFixture fx;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
  });

  tearDown(() => db.close());

  Future<void> pumpDetail(
    WidgetTester tester,
    String accountId, {
    DateTime Function()? clock,
    ControllableAccountRepository? accountRepository,
    TransactionRepository? transactionRepository,
  }) async {
    final TransactionRepository txRepo =
        transactionRepository ?? DriftTransactionRepository(db);
    final AccountRepository accountRepo =
        accountRepository ?? DriftAccountRepository(db, transactions: txRepo);
    await pumpTestApp(
      tester,
      AccountDetailScreen(
        accountId: accountId,
        clock: clock ?? () => DateTime(2026, 12, 24, 15, 30),
      ),
      overrides: <Override>[
        accountRepositoryProvider.overrideWithValue(accountRepo),
        transactionRepositoryProvider.overrideWithValue(txRepo),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'header, active reconcile action and overflow edit/archive; archived shows '
    'badge, restore and no reconcile',
    (WidgetTester tester) async {
      final Account active = await fx.addAccount(
        id: 'active',
        name: 'Giro',
        icon: AccountIcon.bank,
        iban: 'DE89370400440532013000',
      );
      await fx.addTransaction(
        accountId: active.id,
        type: TransactionType.income,
        amountCents: 10000,
      );
      await pumpRouterApp(tester, db, initialLocation: '/accounts/active');
      final AppLocalizations l10n = await _l10n();
      expect(find.byType(AccountDetailScreen), findsOneWidget);
      expect(find.text('Giro'), findsOneWidget);
      expect(find.text(l10n.accountTypeAsset), findsOneWidget);
      expect(
        find.text('${l10n.accountIbanDisplayLabel}: DE89370400440532013000'),
        findsOneWidget,
      );
      expect(find.text(AppFormats.currencyCents(10000)), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('account-reconcile-button')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('account-detail-overflow')),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.actionEdit), findsOneWidget);
      expect(find.text(l10n.actionArchive), findsOneWidget);
      expect(find.text(l10n.actionRestore), findsNothing);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      final Account archived = await fx.addAccount(
        id: 'archived',
        name: 'Alt',
        sortOrder: 1,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/accounts/${archived.id}',
      );
      expect(find.text('Alt'), findsOneWidget);
      expect(find.text(l10n.accountsArchivedBadge), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('account-reconcile-button')),
        findsNothing,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('account-detail-overflow')),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.actionEdit), findsOneWidget);
      expect(find.text(l10n.actionRestore), findsOneWidget);
      expect(find.text(l10n.actionArchive), findsNothing);
    },
  );

  testWidgets(
    'archive with non-zero balance confirms, cancel keeps active, confirm '
    'archives and restore returns it',
    (WidgetTester tester) async {
      final Account account = await fx.addAccount(
        id: 'a',
        name: 'Giro',
        sortOrder: 2,
      );
      await fx.addTransaction(
        accountId: account.id,
        type: TransactionType.income,
        amountCents: 5000,
      );
      await pumpRouterApp(tester, db, initialLocation: '/accounts/a');
      final AppLocalizations l10n = await _l10n();

      await tester.tap(
        find.byKey(const ValueKey<String>('account-detail-overflow')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.actionArchive));
      await tester.pumpAndSettle();
      expect(find.text(l10n.accountsArchiveDialogTitle), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, l10n.actionCancel));
      await tester.pumpAndSettle();
      expect(
        (await DriftAccountRepository(db).getById('a'))?.archivedAt,
        isNull,
      );
      expect(
        find.byKey(const ValueKey<String>('account-reconcile-button')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('account-detail-overflow')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.actionArchive));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, l10n.actionArchive));
      await tester.pumpAndSettle();
      final Account archived = (await DriftAccountRepository(db).getById('a'))!;
      expect(archived.archivedAt, isNotNull);
      expect(archived.sortOrder, 2);
      expect(find.text(l10n.accountsArchivedBadge), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('account-reconcile-button')),
        findsNothing,
      );
      expect(find.text(AppFormats.currencyCents(5000)), findsWidgets);

      await tester.tap(
        find.byKey(const ValueKey<String>('account-detail-overflow')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.actionRestore));
      await tester.pumpAndSettle();
      final Account restored = (await DriftAccountRepository(db).getById('a'))!;
      expect(restored.archivedAt, isNull);
      expect(restored.sortOrder, 2);
      expect(find.text(l10n.accountsArchivedBadge), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('account-reconcile-button')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'archive with affected rules shows the pause count and pauses rules '
    'without auto-resume',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addAccount(id: 'b', name: 'Sparkonto', sortOrder: 1);
      await fx.addCategory(id: 'c', name: 'Wohnen');
      await fx.addRecurringRule(
        id: 'r-src',
        accountId: 'a',
        categoryId: 'c',
        startDate: '2026-12-24',
        anchorMonth: 12,
        anchorDay: 24,
        nextDueDate: '2026-12-24',
      );
      await fx.addRecurringRule(
        id: 'r-target',
        type: TransactionType.transfer,
        accountId: 'b',
        targetAccountId: 'a',
        title: 'Sparrate',
        startDate: '2026-12-24',
        anchorMonth: 12,
        anchorDay: 24,
        nextDueDate: '2026-12-24',
      );
      await pumpRouterApp(tester, db, initialLocation: '/accounts/a');
      final AppLocalizations l10n = await _l10n();

      await tester.tap(
        find.byKey(const ValueKey<String>('account-detail-overflow')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.actionArchive));
      await tester.pumpAndSettle();
      expect(find.text(l10n.accountsArchiveDialogTitle), findsOneWidget);
      expect(find.text(l10n.recurringArchivePauseCount(2)), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, l10n.actionArchive));
      await tester.pumpAndSettle();

      expect(
        (await DriftAccountRepository(db).getById('a'))?.archivedAt,
        isNotNull,
      );
      final Map<String, bool> paused = <String, bool>{
        for (final RecurringRuleRow row
            in await db.select(db.recurringRules).get())
          row.id: row.paused,
      };
      expect(paused['r-src'], isTrue);
      expect(paused['r-target'], isTrue);

      await tester.tap(
        find.byKey(const ValueKey<String>('account-detail-overflow')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.actionRestore));
      await tester.pumpAndSettle();
      expect(
        (await DriftAccountRepository(db).getById('a'))?.archivedAt,
        isNull,
      );
      expect(
        (await db.select(db.recurringRules).get())
            .firstWhere((row) => row.id == 'r-src')
            .paused,
        isTrue,
      );
    },
  );

  testWidgets('archive with zero balance skips the confirmation dialog', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'zero', name: 'Leer');
    await pumpRouterApp(tester, db, initialLocation: '/accounts/zero');
    final AppLocalizations l10n = await _l10n();
    await tester.tap(
      find.byKey(const ValueKey<String>('account-detail-overflow')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.actionArchive));
    await tester.pumpAndSettle();
    expect(find.text(l10n.accountsArchiveDialogTitle), findsNothing);
    expect(
      (await DriftAccountRepository(db).getById('zero'))?.archivedAt,
      isNotNull,
    );
    expect(find.text(l10n.accountsArchivedBadge), findsOneWidget);
  });

  testWidgets('archive failure keeps header with inline banner and retry', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    final ControllableAccountRepository repo = ControllableAccountRepository(
      DriftAccountRepository(db, transactions: DriftTransactionRepository(db)),
    )..failArchive = true;
    await pumpRouterApp(
      tester,
      db,
      initialLocation: '/accounts/a',
      accountRepository: repo,
    );
    final AppLocalizations l10n = await _l10n();
    await tester.tap(
      find.byKey(const ValueKey<String>('account-detail-overflow')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.actionArchive));
    await tester.pumpAndSettle();
    expect(find.text(l10n.errorStorage), findsOneWidget);
    expect(find.text('Giro'), findsOneWidget);

    repo.failArchive = false;
    await tester.tap(find.text(l10n.actionRetry));
    await tester.pumpAndSettle();
    expect(find.text(l10n.errorStorage), findsNothing);
    expect(find.text(l10n.accountsArchivedBadge), findsOneWidget);
  });

  testWidgets(
    'bookings group by month with adjustment badge, active empty CTA opens '
    'capture preselected and archived empty has no CTA',
    (WidgetTester tester) async {
      final Account account = await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        accountId: account.id,
        type: TransactionType.adjustment,
        amountCents: 10000,
        occurredAt: '2026-01-05T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        accountId: account.id,
        type: TransactionType.expense,
        amountCents: 2500,
        occurredAt: '2026-02-10T10:00',
        title: 'Einkauf',
      );
      await pumpRouterApp(tester, db, initialLocation: '/accounts/a');
      final AppLocalizations l10n = await _l10n();
      expect(find.text('Februar 2026'), findsOneWidget);
      expect(find.text('Januar 2026'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Februar 2026')).dy,
        lessThan(tester.getTopLeft(find.text('Januar 2026')).dy),
      );
      expect(find.text(l10n.adjustmentBadge), findsOneWidget);
      expect(find.text('Anfangsbestand'), findsOneWidget);
      expect(find.text('Einkauf'), findsOneWidget);

      // Active empty account CTA opens capture with the account preselected.
      final Account empty = await fx.addAccount(
        id: 'empty',
        name: 'Leeres Konto',
        sortOrder: 1,
      );
      await pumpRouterApp(tester, db, initialLocation: '/accounts/${empty.id}');
      expect(find.text(l10n.accountDetailNoBookingsTitle), findsOneWidget);
      expect(
        find.text(l10n.accountDetailNoBookingsDescription),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.widgetWithText(FilledButton, l10n.accountDetailCreateBooking),
      );
      expect(find.byType(CaptureScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-account-row')),
          matching: find.text('Leeres Konto'),
        ),
        findsOneWidget,
      );

      final Account archived = await fx.addAccount(
        id: 'archived-empty',
        name: 'Archiviert',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/accounts/${archived.id}',
      );
      expect(find.text(l10n.accountDetailNoBookingsTitle), findsOneWidget);
      expect(
        find.text(l10n.accountDetailArchivedNoBookingsDescription),
        findsOneWidget,
      );
      expect(find.text(l10n.accountDetailCreateBooking), findsNothing);
    },
  );

  testWidgets('lists first 50 bookings and loads remaining pages', (
    WidgetTester tester,
  ) async {
    final Account account = await fx.addAccount(id: 'a', name: 'Giro');
    for (int i = 0; i < 55; i++) {
      final int day = (i % 28) + 1;
      final int month = (i ~/ 28) + 1;
      await fx.addTransaction(
        id: generateUuidV7(),
        accountId: account.id,
        type: TransactionType.expense,
        amountCents: 100 + i,
        occurredAt:
            '2026-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}T10:00',
        title: 'Buchung $i',
      );
    }
    await pumpDetail(tester, account.id);
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.accountDetailLoadMore), findsNothing);
    final Finder list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('account-load-more-button')),
      400,
      scrollable: list,
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('account-load-more-button')),
      findsOneWidget,
    );
    await _tap(tester, find.text(l10n.accountDetailLoadMore));
    await tester.scrollUntilVisible(
      find.text(l10n.accountDetailAllLoaded(55)),
      400,
      scrollable: list,
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.accountDetailAllLoaded(55)), findsOneWidget);
  });

  testWidgets(
    'reconciliation creates signed adjustment today, updates balance and '
    'snackbar edit opens restricted editor without undo',
    (WidgetTester tester) async {
      final Account account = await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        accountId: account.id,
        type: TransactionType.adjustment,
        amountCents: 100000,
        occurredAt: '2026-01-01T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        accountId: account.id,
        type: TransactionType.expense,
        amountCents: 2000,
        occurredAt: '2026-12-24T10:00',
        title: 'Kaffee',
      );
      await pumpDetail(tester, account.id);
      final AppLocalizations l10n = await _l10n();

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('account-reconcile-button')),
      );
      expect(find.text(l10n.reconcileTitle), findsWidgets);
      expect(
        find.text(l10n.reconcileCalculatedLabel.toUpperCase()),
        findsOneWidget,
      );
      // Computed balance up to now is 98.000 cents.
      expect(find.text(AppFormats.currencyCents(98000)), findsWidgets);
      // Date picker blocks future days.
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('reconcile-date-field')),
      );
      final DatePickerDialog picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.lastDate, DateTime(2026, 12, 24));
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('reconcile-actual-field')),
        '990,00',
      );
      expect(find.text(AppFormats.currencyCents(1000)), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('reconcile-submit-button')),
      );
      expect(find.text(l10n.reconcileSuccess), findsOneWidget);
      expect(find.text(l10n.actionEdit), findsOneWidget);
      expect(find.text('Rückgängig'), findsNothing);
      expect(find.text(AppFormats.currencyCents(99000)), findsWidgets);
      expect(find.text('Saldenabgleich'), findsOneWidget);
      expect(find.text(l10n.adjustmentBadge), findsNWidgets(2));

      final List<TransactionRow> rows = await db.select(db.transactions).get();
      final TransactionRow adjustment = rows.firstWhere(
        (TransactionRow row) => row.title == 'Saldenabgleich',
      );
      expect(adjustment.type, 'adjustment');
      expect(adjustment.amountCents, 1000);
      expect(adjustment.occurredAt, '2026-12-24T15:30');
      expect(adjustment.categoryId, isNull);
      expect(adjustment.payee, isNull);

      await _tap(tester, find.text(l10n.actionEdit));
      expect(find.text(l10n.adjustmentEditTitle), findsOneWidget);
      expect(find.text(l10n.adjustmentTypeValue), findsWidgets);
      expect(find.text('Giro'), findsWidgets);
    },
  );

  testWidgets(
    'zero difference and liability default sign create no booking and show '
    'Keine Differenz',
    (WidgetTester tester) async {
      final Account liability = await fx.addAccount(
        id: 'card',
        name: 'Karte',
        type: AccountType.liability,
        icon: AccountIcon.card,
      );
      await fx.addTransaction(
        accountId: liability.id,
        type: TransactionType.adjustment,
        amountCents: -50000,
        occurredAt: '2026-01-01T00:00',
        title: 'Anfangsbestand',
      );
      await pumpDetail(tester, liability.id);
      final AppLocalizations l10n = await _l10n();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('account-reconcile-button')),
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('reconcile-actual-field')),
        '500',
      );
      expect(find.text(AppFormats.currencyCents(0)), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('reconcile-submit-button')),
      );
      expect(find.text(l10n.reconcileNoDifference), findsOneWidget);
      expect(find.text(l10n.reconcileSuccess), findsNothing);
      final List<TransactionRow> rows = await db.select(db.transactions).get();
      expect(rows, hasLength(1));
      expect(rows.single.title, 'Anfangsbestand');
    },
  );

  testWidgets('reconcile failure keeps sheet inputs and retry succeeds', (
    WidgetTester tester,
  ) async {
    final Account account = await fx.addAccount(id: 'a', name: 'Giro');
    await fx.addTransaction(
      accountId: account.id,
      type: TransactionType.adjustment,
      amountCents: 10000,
      occurredAt: '2026-01-01T00:00',
      title: 'Anfangsbestand',
    );
    final ControllableAccountRepository repo = ControllableAccountRepository(
      DriftAccountRepository(db, transactions: DriftTransactionRepository(db)),
    )..failReconcile = true;
    await pumpDetail(tester, account.id, accountRepository: repo);
    final AppLocalizations l10n = await _l10n();
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('account-reconcile-button')),
    );
    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('reconcile-actual-field')),
      '120,00',
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('reconcile-submit-button')),
    );
    expect(find.text(l10n.errorStorage), findsOneWidget);
    expect(find.text(l10n.adjustmentEditTitle), findsNothing);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('reconcile-actual-field')),
          )
          .controller
          ?.text,
      '120,00',
    );
    repo.failReconcile = false;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.text(l10n.reconcileSuccess), findsOneWidget);
  });

  testWidgets(
    'adjustment editor validates zero, edits signed amount and note, applies '
    'immediately and keeps fixed fields',
    (WidgetTester tester) async {
      final Account account = await fx.addAccount(id: 'a', name: 'Giro');
      final Transaction opening = await fx.addTransaction(
        id: 'opening',
        accountId: account.id,
        type: TransactionType.adjustment,
        amountCents: -500,
        occurredAt: '2026-12-10T08:15',
        title: 'Anfangsbestand',
      );
      await pumpDetail(tester, account.id);
      final AppLocalizations l10n = await _l10n();
      expect(find.text(AppFormats.currencyCents(-500)), findsWidgets);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('account-tx-opening')),
      );
      expect(find.text(l10n.adjustmentEditTitle), findsOneWidget);
      expect(find.text('Anfangsbestand'), findsWidgets);

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('adjustment-amount-field')),
        '0',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('adjustment-save-button')),
      );
      expect(find.text(l10n.adjustmentAmountNonZero), findsOneWidget);
      expect((await db.select(db.transactions).getSingle()).amountCents, -500);

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('adjustment-amount-field')),
        '12,34',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('account-sign-negative')),
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('adjustment-note-field')),
        'Korrigiert',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('adjustment-save-button')),
      );
      final TransactionRow row = await db.select(db.transactions).getSingle();
      expect(row.id, opening.id);
      expect(row.type, 'adjustment');
      expect(row.title, 'Anfangsbestand');
      expect(row.accountId, account.id);
      expect(row.amountCents, -1234);
      expect(row.occurredAt, '2026-12-10T00:00');
      expect(row.note, 'Korrigiert');
      expect(row.categoryId, isNull);
      expect(row.payee, isNull);
      expect(find.text(l10n.adjustmentEditTitle), findsNothing);
      expect(find.text(AppFormats.currencyCents(-1234)), findsWidgets);
    },
  );

  testWidgets(
    'adjustments are locked on archived accounts and save errors keep inputs '
    'with retry',
    (WidgetTester tester) async {
      final Account archived = await fx.addAccount(
        id: 'archived',
        name: 'Alt',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      final Transaction opening = await fx.addTransaction(
        id: 'archived-opening',
        accountId: archived.id,
        type: TransactionType.adjustment,
        amountCents: 1000,
        occurredAt: '2026-01-01T00:00',
        title: 'Anfangsbestand',
      );
      await pumpDetail(tester, archived.id);
      final AppLocalizations l10n = await _l10n();
      await _tap(
        tester,
        find.byKey(ValueKey<String>('account-tx-${opening.id}')),
      );
      expect(find.text(l10n.adjustmentEditTitle), findsNothing);

      final Account active = await fx.addAccount(
        id: 'active',
        name: 'Giro',
        sortOrder: 1,
      );
      final Transaction activeOpening = await fx.addTransaction(
        id: 'active-opening',
        accountId: active.id,
        type: TransactionType.adjustment,
        amountCents: 2000,
        occurredAt: '2026-01-01T00:00',
        title: 'Anfangsbestand',
      );
      await pumpDetail(tester, active.id);
      await _tap(
        tester,
        find.byKey(ValueKey<String>('account-tx-${activeOpening.id}')),
      );
      await rawInsert(
        db,
        'CREATE TRIGGER fail_update BEFORE UPDATE ON transactions '
        "BEGIN SELECT RAISE(ABORT, 'boom'); END",
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('adjustment-amount-field')),
        '30',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('adjustment-save-button')),
      );
      expect(find.text(l10n.errorStorage), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('adjustment-amount-field')),
            )
            .controller
            ?.text,
        '30',
      );
      await rawInsert(db, 'DROP TRIGGER fail_update');
      await _tap(tester, find.text(l10n.actionRetry));
      expect(find.text(l10n.adjustmentEditTitle), findsNothing);
      expect(
        (await db.select(db.transactions).get())
            .firstWhere((TransactionRow row) => row.id == activeOpening.id)
            .amountCents,
        3000,
      );
    },
  );

  testWidgets(
    'detail and reconcile sheet reflow at 200 % text in narrow portrait and '
    'landscape',
    (WidgetTester tester) async {
      final Account account = await fx.addAccount(
        id: 'a',
        name: 'Langnamiges Girokonto mit Zusatz',
      );
      await fx.addTransaction(
        id: 'opening',
        accountId: account.id,
        type: TransactionType.adjustment,
        amountCents: 5000,
        occurredAt: '2026-01-01T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        accountId: account.id,
        type: TransactionType.income,
        amountCents: 1234567,
        occurredAt: '2026-01-02T00:00',
        title: 'Gehalt',
      );
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/accounts/a',
        textScale: 2,
        surfaceSize: const Size(320, 568),
      );
      final AppLocalizations l10n = await _l10n();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('account-reconcile-button')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('account-reconcile-button')),
      );
      expect(tester.takeException(), isNull);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('account-tx-opening')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('account-tx-opening')),
      );
      expect(find.text(l10n.adjustmentEditTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      await tester.binding.setSurfaceSize(const Size(800, 400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(320, 568));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
