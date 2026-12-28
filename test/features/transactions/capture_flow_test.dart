import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/time/wall_clock.dart';
import 'package:saldovo/core/widgets/app_tappable.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';
import 'package:saldovo/features/transactions/presentation/capture_screen.dart';

import '../../helpers/database_fixture.dart';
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

Future<void> _openCapture(WidgetTester tester, AppLocalizations l10n) async {
  await tester.tap(find.text(l10n.tabCapture).first);
  await tester.pumpAndSettle();
  expect(find.byType(CaptureScreen), findsOneWidget);
}

Finder _amountField() =>
    find.byKey(const ValueKey<String>('capture-amount-field'));
Finder _titleField() =>
    find.byKey(const ValueKey<String>('capture-title-field'));

bool _hasFocus(WidgetTester tester, Finder field) {
  return tester.widget<TextField>(field).focusNode?.hasFocus ?? false;
}

String _pastOccurred(int daysAgo) {
  final DateTime now = DateTime.now().subtract(Duration(days: daysAgo));
  return WallClock.formatMinute(now);
}

class _FlakyTransactionRepository extends DriftTransactionRepository {
  _FlakyTransactionRepository(super.db);

  bool failInserts = false;
  int insertAttempts = 0;

  @override
  Future<void> insert(Transaction transaction, {DateTime? now}) {
    insertAttempts++;
    if (failInserts) {
      return Future<void>.error(const StorageFailure());
    }
    return super.insert(transaction, now: now);
  }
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

  testWidgets(
    'amount-first flow autofocuses amount, next moves to title and inline '
    'validation keeps primary actions active',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a1', name: 'Girokonto');
      await fx.addCategory(id: 'c1', name: 'Lebensmittel');
      await pumpRouterApp(tester, db, initialLocation: '/start');
      final AppLocalizations l10n = await _l10n();
      await _openCapture(tester, l10n);

      expect(find.text(l10n.captureAmountLabel), findsWidgets);
      expect(_hasFocus(tester, _amountField()), isTrue);
      final TextField amount = tester.widget<TextField>(_amountField());
      expect(
        amount.keyboardType,
        const TextInputType.numberWithOptions(decimal: true),
      );
      expect(
        tester
            .widget<SegmentedButton<TransactionType>>(
              find.byType(SegmentedButton<TransactionType>),
            )
            .selected,
        <TransactionType>{TransactionType.expense},
      );

      final FilledButton save = tester.widget<FilledButton>(
        find.byKey(const ValueKey<String>('capture-save')),
      );
      final OutlinedButton saveNew = tester.widget<OutlinedButton>(
        find.byKey(const ValueKey<String>('capture-save-and-new')),
      );
      expect(save.onPressed, isNotNull);
      expect(saveNew.onPressed, isNotNull);

      await _tap(tester, find.byKey(const ValueKey<String>('capture-save')));
      expect(find.text(l10n.captureAmountRequired), findsOneWidget);
      expect(find.text(l10n.captureTitleRequired), findsOneWidget);
      expect(_hasFocus(tester, _amountField()), isTrue);

      await _enterText(tester, _amountField(), '12,50');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      expect(_hasFocus(tester, _titleField()), isTrue);
      tester.widget<TextField>(_amountField()).focusNode!.requestFocus();
      await tester.pump();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-next-button')),
      );
      expect(_hasFocus(tester, _titleField()), isTrue);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text(l10n.captureTitleRequired), findsOneWidget);
      expect(_hasFocus(tester, _titleField()), isTrue);
      expect(find.text(l10n.captureAmountRequired), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('capture-save')),
            )
            .onPressed,
        isNotNull,
      );
    },
  );

  testWidgets(
    'suggestion selection adopts type, category and account while keeping '
    'amount and date, with a type-switch badge',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a1', name: 'Girokonto', sortOrder: 0);
      await fx.addAccount(id: 'a2', name: 'Bargeld', sortOrder: 1);
      await fx.addCategory(id: 'c1', name: 'Lebensmittel');
      await fx.addCategory(id: 'c2', name: 'Gehalt');
      await fx.addTransaction(
        id: 'tx1',
        accountId: 'a2',
        categoryId: 'c1',
        title: 'Rewe',
        amountCents: 2340,
        occurredAt: _pastOccurred(3),
      );
      await fx.addTransaction(
        id: 'tx2',
        accountId: 'a1',
        categoryId: 'c2',
        title: 'Gehalt',
        type: TransactionType.income,
        amountCents: 245000,
        occurredAt: _pastOccurred(1),
      );
      await pumpRouterApp(tester, db, initialLocation: '/start');
      final AppLocalizations l10n = await _l10n();
      await _openCapture(tester, l10n);
      await _enterText(tester, _amountField(), '12,50');
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-next-button')),
      );
      await _enterText(tester, _titleField(), 'geh');

      expect(
        find.byKey(const ValueKey<String>('capture-suggestion-income-gehalt')),
        findsOneWidget,
      );
      expect(
        find.text(l10n.captureSuggestionSwitch(l10n.transactionTypeIncome)),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-suggestion-income-gehalt')),
      );

      expect(
        tester
            .widget<SegmentedButton<TransactionType>>(
              find.byType(SegmentedButton<TransactionType>),
            )
            .selected,
        <TransactionType>{TransactionType.income},
      );
      expect(
        tester.widget<TextField>(_titleField()).controller!.text,
        'Gehalt',
      );
      expect(
        tester.widget<TextField>(_amountField()).controller!.text,
        '12,50',
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-category-row')),
          matching: find.text('Gehalt'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-account-row')),
          matching: find.text('Girokonto'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-date-row')),
          matching: find.text(AppFormats.date(DateTime.now())),
        ),
        findsOneWidget,
      );

      await _tap(tester, find.byKey(const ValueKey<String>('capture-save')));
      expect(find.byType(CaptureScreen), findsNothing);
      final TransactionPage page = await DriftTransactionRepository(db)
          .listPage();
      final Transaction saved = page.items.firstWhere(
        (Transaction transaction) => transaction.title == 'Gehalt',
      );
      expect(saved.type, TransactionType.income);
      expect(saved.amountCents, 1250);
      expect(saved.accountId, 'a1');
      expect(saved.categoryId, 'c2');
      expect(
        saved.occurredAt.substring(0, 10),
        WallClock.formatDate(DateTime.now()),
      );
    },
  );

  testWidgets(
    'saving closes the modal, shows a 5 s undo snackbar, and undo soft-deletes '
    'the booking and restores history and last-used defaults',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a1', name: 'Girokonto', sortOrder: 0);
      await fx.addAccount(id: 'a2', name: 'Tagesgeld', sortOrder: 1);
      await fx.addCategory(id: 'c1', name: 'Lebensmittel');
      await fx.addCategory(id: 'c2', name: 'Wohnen');
      await fx.addTransaction(
        id: 'old',
        accountId: 'a1',
        categoryId: 'c1',
        title: 'Alt',
        amountCents: 1000,
        occurredAt: _pastOccurred(5),
      );
      await pumpRouterApp(tester, db, initialLocation: '/start');
      final AppLocalizations l10n = await _l10n();
      await _openCapture(tester, l10n);
      await _enterText(tester, _amountField(), '12,34');

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-account-row')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-account-a2')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-category-row')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-category-c2')),
      );
      await _enterText(tester, _titleField(), 'Neu');

      await _tap(tester, find.byKey(const ValueKey<String>('capture-save')));
      expect(find.byType(CaptureScreen), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).duration,
        const Duration(seconds: 5),
      );
      expect(
        find.byKey(const ValueKey<String>('capture-countdown')),
        findsOneWidget,
      );
      expect(find.text(l10n.actionUndo), findsOneWidget);
      expect(find.textContaining('Ausgabe gespeichert'), findsOneWidget);

      final DriftTransactionRepository repo = DriftTransactionRepository(db);
      TransactionPage page = await repo.listPage();
      expect(page.items.first.title, 'Neu');
      expect(page.items, hasLength(2));

      await _tap(tester, find.text(l10n.actionUndo));
      page = await repo.listPage();
      expect(page.items.map((Transaction t) => t.title), <String>['Alt']);
      expect(await repo.captureHistory(), hasLength(1));

      await _openCapture(tester, l10n);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-category-row')),
          matching: find.text('Lebensmittel'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-account-row')),
          matching: find.text('Girokonto'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('capture-suggestion-expense-neu')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'save and new keeps type, category, account and date, clears inputs, '
    'focuses amount and replaces the previous undo opportunity',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a1', name: 'Girokonto', sortOrder: 0);
      await fx.addCategory(id: 'c1', name: 'Lebensmittel');
      await fx.addTransaction(
        id: 'old',
        accountId: 'a1',
        categoryId: 'c1',
        title: 'Alt',
        amountCents: 100,
        occurredAt: _pastOccurred(3),
      );
      await pumpRouterApp(tester, db, initialLocation: '/start');
      final AppLocalizations l10n = await _l10n();
      final DateTime yesterday = DateTime.now().subtract(
        const Duration(days: 1),
      );
      await _openCapture(tester, l10n);
      await _enterText(tester, _amountField(), '5,00');
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-next-button')),
      );
      await _enterText(tester, _titleField(), 'Eins');
      await _tap(tester, find.text(l10n.transactionTypeIncome));
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-more-row')),
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('capture-payee-field')),
        'Shop',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('capture-note-field')),
        'Notiz',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-date-row')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-date-yesterday')),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-date-row')),
          matching: find.text(AppFormats.date(yesterday)),
        ),
        findsOneWidget,
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-save-and-new')),
      );
      expect(find.byType(CaptureScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('capture-inline-snackbar')),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(_amountField()).controller!.text, '');
      expect(tester.widget<TextField>(_titleField()).controller!.text, '');
      expect(_hasFocus(tester, _amountField()), isTrue);
      expect(
        tester
            .widget<SegmentedButton<TransactionType>>(
              find.byType(SegmentedButton<TransactionType>),
            )
            .selected,
        <TransactionType>{TransactionType.income},
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-category-row')),
          matching: find.text('Lebensmittel'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-account-row')),
          matching: find.text('Girokonto'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-date-row')),
          matching: find.text(AppFormats.date(yesterday)),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('capture-suggestion-income-eins')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('capture-payee-field')),
            )
            .controller!
            .text,
        '',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('capture-note-field')),
            )
            .controller!
            .text,
        '',
      );

      final DriftTransactionRepository repo = DriftTransactionRepository(db);
      final TransactionPage afterFirst = await repo.listPage();
      final Transaction first = afterFirst.items.firstWhere(
        (Transaction t) => t.title == 'Eins',
      );
      expect(first.type, TransactionType.income);
      expect(first.payee, 'Shop');
      expect(first.note, 'Notiz');
      expect(first.categoryId, 'c1');
      expect(first.accountId, 'a1');
      expect(first.occurredAt, '${WallClock.formatDate(yesterday)}T00:00');

      await _enterText(tester, _amountField(), '7,00');
      await _enterText(tester, _titleField(), 'Zwei');
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-save-and-new')),
      );
      expect(
        find.byKey(const ValueKey<String>('capture-inline-snackbar')),
        findsOneWidget,
      );
      expect(
        (await repo.listPage()).items.where(
          (Transaction t) => t.title == 'Eins',
        ),
        hasLength(1),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-inline-undo')),
      );
      final TransactionPage afterUndo = await repo.listPage();
      expect(
        afterUndo.items.where((Transaction t) => t.title == 'Zwei'),
        isEmpty,
      );
      expect(
        afterUndo.items.where((Transaction t) => t.title == 'Eins'),
        hasLength(1),
      );
    },
  );

  testWidgets(
    'transfer replaces category with source and target, auto title is '
    'editable, and switching back removes an auto title',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a1', name: 'Girokonto', sortOrder: 0);
      await fx.addAccount(id: 'a2', name: 'Tagesgeld', sortOrder: 1);
      await fx.addAccount(id: 'a3', name: 'Kreditkarte', sortOrder: 2);
      await fx.addCategory(id: 'c1', name: 'Lebensmittel');
      await pumpRouterApp(tester, db, initialLocation: '/start');
      final AppLocalizations l10n = await _l10n();
      await _openCapture(tester, l10n);
      await _enterText(tester, _amountField(), '30');
      await _tap(tester, find.text(l10n.transactionTypeTransfer));

      expect(
        tester.widget<TextField>(_titleField()).controller!.text,
        'Umbuchung Girokonto → Tagesgeld',
      );
      expect(
        find.byKey(const ValueKey<String>('capture-category-row')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('capture-source-row')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('capture-target-row')),
        findsOneWidget,
      );

      await _tap(tester, find.text(l10n.transactionTypeExpense));
      expect(tester.widget<TextField>(_titleField()).controller!.text, '');
      await _tap(tester, find.text(l10n.transactionTypeTransfer));
      expect(
        tester.widget<TextField>(_titleField()).controller!.text,
        'Umbuchung Girokonto → Tagesgeld',
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-target-row')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-account-a3')),
      );
      expect(
        tester.widget<TextField>(_titleField()).controller!.text,
        'Umbuchung Girokonto → Kreditkarte',
      );

      await _enterText(tester, _titleField(), 'Sparen');
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-target-row')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-account-a2')),
      );
      expect(
        tester.widget<TextField>(_titleField()).controller!.text,
        'Sparen',
      );

      await _tap(tester, find.text(l10n.transactionTypeExpense));
      expect(
        tester.widget<TextField>(_titleField()).controller!.text,
        'Sparen',
      );
      expect(
        find.byKey(const ValueKey<String>('capture-category-row')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'transfer blocks without target, offers creating another account and '
    'preselects it as target on return',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a1', name: 'Girokonto');
      await pumpRouterApp(tester, db, initialLocation: '/start');
      final AppLocalizations l10n = await _l10n();
      await _openCapture(tester, l10n);
      await _enterText(tester, _amountField(), '10');
      await _tap(tester, find.text(l10n.transactionTypeTransfer));
      expect(
        tester.widget<TextField>(_titleField()).controller!.text,
        'Umbuchung Girokonto → Zielkonto wählen',
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-target-row')),
      );
      expect(find.text(l10n.captureCreateAnotherAccount), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('capture-account-a1')),
        findsNothing,
      );
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(const ValueKey<String>('capture-save')));
      expect(find.text(l10n.captureTargetRequired), findsOneWidget);
      expect(
        tester
            .widget<AppTappable>(
              find.byKey(const ValueKey<String>('capture-target-row')),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );
      expect(
        await DriftTransactionRepository(db).listPage().then(
          (TransactionPage p) => p.items.where(
            (Transaction t) => t.type == TransactionType.transfer,
          ),
        ),
        isEmpty,
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-target-row')),
      );
      await _tap(tester, find.text(l10n.captureCreateAnotherAccount));
      expect(find.text(l10n.accountFormTitle), findsOneWidget);
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-name-field')),
        'Tagesgeld',
      );
      await _tap(tester, find.text(l10n.actionSave));
      expect(find.byType(CaptureScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-target-row')),
          matching: find.text('Tagesgeld'),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(_titleField()).controller!.text,
        'Umbuchung Girokonto → Tagesgeld',
      );
      await _tap(tester, find.byKey(const ValueKey<String>('capture-save')));
      expect(find.byType(CaptureScreen), findsNothing);
      final Transaction saved = (await DriftTransactionRepository(
        db,
      ).listPage()).items.first;
      expect(saved.type, TransactionType.transfer);
      expect(saved.accountId, 'a1');
      expect(saved.targetAccountId, isNotNull);
      expect(saved.categoryId, isNull);
      expect(saved.payee, isNull);
      expect(saved.title, 'Umbuchung Girokonto → Tagesgeld');
    },
  );

  testWidgets('transfer save and new keeps source, target, type and date', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a1', name: 'Girokonto', sortOrder: 0);
    await fx.addAccount(id: 'a2', name: 'Tagesgeld', sortOrder: 1);
    await pumpRouterApp(tester, db, initialLocation: '/start');
    final AppLocalizations l10n = await _l10n();
    await _openCapture(tester, l10n);
    await _enterText(tester, _amountField(), '30');
    await _tap(tester, find.text(l10n.transactionTypeTransfer));
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('capture-save-and-new')),
    );
    expect(
      tester
          .widget<SegmentedButton<TransactionType>>(
            find.byType(SegmentedButton<TransactionType>),
          )
          .selected,
      <TransactionType>{TransactionType.transfer},
    );
    expect(tester.widget<TextField>(_amountField()).controller!.text, '');
    expect(tester.widget<TextField>(_titleField()).controller!.text, '');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('capture-source-row')),
        matching: find.text('Girokonto'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('capture-target-row')),
        matching: find.text('Tagesgeld'),
      ),
      findsOneWidget,
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('capture-inline-undo')),
    );
    expect((await DriftTransactionRepository(db).listPage()).items, isEmpty);
  });

  testWidgets(
    'sheets filter archived data, show account type and balance, include '
    'without category, and date sheet supports today/yesterday and month cap',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a1', name: 'Girokonto', sortOrder: 0);
      await fx.addAccount(
        id: 'a2',
        name: 'Kreditkarte',
        type: AccountType.liability,
        icon: AccountIcon.card,
        sortOrder: 1,
      );
      await fx.addAccount(
        id: 'a3',
        name: 'Archivkonto',
        archivedAt: DateTime.utc(2025, 1, 1),
      );
      await fx.addCategory(id: 'c1', name: 'Lebensmittel');
      await fx.addCategory(id: 'c2', name: 'Gehalt');
      await fx.addCategory(
        id: 'c3',
        name: 'Altkategorie',
        archivedAt: DateTime.utc(2025, 1, 1),
      );
      await fx.addTransaction(
        id: 'opening',
        type: TransactionType.adjustment,
        amountCents: 10000,
        accountId: 'a1',
        title: 'Anfangsbestand',
        occurredAt: '2025-01-01T00:00',
      );
      await fx.addTransaction(
        id: 'income',
        type: TransactionType.income,
        amountCents: 5000,
        accountId: 'a2',
        title: 'Gutschrift',
        occurredAt: '2025-01-02T10:00',
      );
      await pumpRouterApp(tester, db, initialLocation: '/start');
      final AppLocalizations l10n = await _l10n();
      await _openCapture(tester, l10n);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-category-row')),
      );
      expect(
        find.byKey(const ValueKey<String>('capture-category-none')),
        findsOneWidget,
      );
      expect(find.text('Lebensmittel'), findsOneWidget);
      expect(find.text('Gehalt'), findsOneWidget);
      expect(find.text('Altkategorie'), findsNothing);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-category-none')),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-category-row')),
          matching: find.text(l10n.captureWithoutCategory),
        ),
        findsOneWidget,
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-account-row')),
      );
      expect(
        find.byKey(const ValueKey<String>('capture-account-a1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('capture-account-a2')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('capture-account-a3')),
        findsNothing,
      );
      expect(find.textContaining(l10n.accountTypeAsset), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-account-a2')),
          matching: find.textContaining(l10n.accountTypeLiability),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('100,00'), findsOneWidget);
      expect(find.textContaining('50,00'), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-account-a2')),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-account-row')),
          matching: find.text('Kreditkarte'),
        ),
        findsOneWidget,
      );

      final DateTime now = DateTime.now();
      final String todayIso = WallClock.formatDate(now);
      final DateTime yesterday = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(const Duration(days: 1));
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-date-row')),
      );
      expect(find.text(l10n.captureDateToday), findsOneWidget);
      expect(find.text(l10n.captureDateYesterday), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey<String>('capture-date-next-month')),
            )
            .onPressed,
        isNull,
      );
      if (now.day < DateTime(now.year, now.month + 1, 0).day) {
        final String tomorrowIso = WallClock.formatDate(
          DateTime(now.year, now.month, now.day + 1),
        );
        expect(
          tester
              .widget<AppTappable>(
                find.byKey(ValueKey<String>('capture-date-$tomorrowIso')),
              )
              .onTap,
          isNull,
        );
      }
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-date-prev-month')),
      );
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey<String>('capture-date-next-month')),
            )
            .onPressed,
        isNotNull,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-date-next-month')),
      );
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey<String>('capture-date-next-month')),
            )
            .onPressed,
        isNull,
      );
      expect(find.text(AppFormats.monthYear(now)), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-date-yesterday')),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-date-row')),
          matching: find.text(AppFormats.date(yesterday)),
        ),
        findsOneWidget,
      );
      expect(todayIso, isNotEmpty);

      await _enterText(tester, _amountField(), '10');
      await _enterText(tester, _titleField(), 'Test');
      await _tap(tester, find.byKey(const ValueKey<String>('capture-save')));
      final Transaction saved = (await DriftTransactionRepository(
        db,
      ).listPage()).items.firstWhere((Transaction t) => t.title == 'Test');
      expect(saved.occurredAt, '${WallClock.formatDate(yesterday)}T00:00');
      expect(saved.accountId, 'a2');
      expect(saved.categoryId, isNull);
    },
  );

  testWidgets(
    'duplicate warning is account-independent, can be cancelled, and allows '
    'saving anyway; Enter in title triggers it',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a1', name: 'Girokonto', sortOrder: 0);
      await fx.addAccount(id: 'a2', name: 'Tagesgeld', sortOrder: 1);
      final String today = WallClock.formatDate(DateTime.now());
      await fx.addTransaction(
        id: 'existing',
        accountId: 'a1',
        title: 'Rewe',
        amountCents: 1250,
        occurredAt: '${today}T00:00',
      );
      await pumpRouterApp(tester, db, initialLocation: '/start');
      final AppLocalizations l10n = await _l10n();
      await _openCapture(tester, l10n);
      await _enterText(tester, _amountField(), '12,50');
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-account-row')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-account-a2')),
      );
      await _enterText(tester, _titleField(), '  rewe ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text(l10n.captureDuplicateTitle), findsOneWidget);
      expect(find.text(l10n.captureSaveAnyway), findsOneWidget);
      expect(find.text(l10n.captureBackToBooking), findsOneWidget);
      await _tap(tester, find.text(l10n.captureBackToBooking));
      expect(find.byType(CaptureScreen), findsOneWidget);
      expect(find.text(l10n.captureDuplicateTitle), findsNothing);
      expect(
        (await DriftTransactionRepository(db).listPage()).items,
        hasLength(1),
      );

      await _tap(tester, find.byKey(const ValueKey<String>('capture-save')));
      expect(find.text(l10n.captureDuplicateTitle), findsOneWidget);
      await _tap(tester, find.text(l10n.captureSaveAnyway));
      expect(find.byType(CaptureScreen), findsNothing);
      final TransactionPage page = await DriftTransactionRepository(db)
          .listPage();
      expect(page.items, hasLength(2));
      expect(page.items.first.title, 'rewe');
      expect(page.items.first.accountId, 'a2');
    },
  );

  testWidgets(
    'type switches apply separated last-used defaults when title is empty and '
    'retain amount and title otherwise',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a1', name: 'Girokonto', sortOrder: 0);
      await fx.addAccount(id: 'a2', name: 'Tagesgeld', sortOrder: 1);
      await fx.addCategory(id: 'c1', name: 'Lebensmittel');
      await fx.addCategory(id: 'c2', name: 'Gehalt');
      await fx.addTransaction(
        id: 'e1',
        accountId: 'a1',
        categoryId: 'c1',
        title: 'AltE',
        amountCents: 100,
        occurredAt: _pastOccurred(4),
      );
      await fx.addTransaction(
        id: 'i1',
        type: TransactionType.income,
        accountId: 'a2',
        categoryId: 'c2',
        title: 'AltI',
        amountCents: 200,
        occurredAt: _pastOccurred(3),
      );
      await fx.addTransaction(
        id: 't1',
        type: TransactionType.transfer,
        accountId: 'a1',
        targetAccountId: 'a2',
        title: 'AltT',
        amountCents: 300,
        occurredAt: _pastOccurred(2),
      );
      await pumpRouterApp(tester, db, initialLocation: '/start');
      final AppLocalizations l10n = await _l10n();
      await _openCapture(tester, l10n);

      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-category-row')),
          matching: find.text('Lebensmittel'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-account-row')),
          matching: find.text('Girokonto'),
        ),
        findsOneWidget,
      );

      await _tap(tester, find.text(l10n.transactionTypeIncome));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-category-row')),
          matching: find.text('Gehalt'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-account-row')),
          matching: find.text('Tagesgeld'),
        ),
        findsOneWidget,
      );

      await _tap(tester, find.text(l10n.transactionTypeTransfer));
      expect(
        tester.widget<TextField>(_titleField()).controller!.text,
        'Umbuchung Girokonto → Tagesgeld',
      );
      await _tap(tester, find.text(l10n.transactionTypeExpense));
      expect(tester.widget<TextField>(_titleField()).controller!.text, '');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-category-row')),
          matching: find.text('Lebensmittel'),
        ),
        findsOneWidget,
      );

      await _enterText(tester, _amountField(), '9,99');
      await _enterText(tester, _titleField(), 'Meine Buchung');
      await _tap(tester, find.text(l10n.transactionTypeIncome));
      expect(tester.widget<TextField>(_amountField()).controller!.text, '9,99');
      expect(
        tester.widget<TextField>(_titleField()).controller!.text,
        'Meine Buchung',
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-category-row')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-category-none')),
      );
      await _tap(tester, find.text(l10n.transactionTypeExpense));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-category-row')),
          matching: find.text('Lebensmittel'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('transfer suggestion adopts source and target accounts', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a1', name: 'Girokonto', sortOrder: 0);
    await fx.addAccount(id: 'a2', name: 'Tagesgeld', sortOrder: 1);
    await fx.addTransaction(
      id: 't1',
      type: TransactionType.transfer,
      accountId: 'a1',
      targetAccountId: 'a2',
      title: 'Umbuchung Tagesgeld',
      amountCents: 30000,
      occurredAt: _pastOccurred(2),
    );
    await pumpRouterApp(tester, db, initialLocation: '/start');
    final AppLocalizations l10n = await _l10n();
    await _openCapture(tester, l10n);
    await _enterText(tester, _amountField(), '30');
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('capture-next-button')),
    );
    await _enterText(tester, _titleField(), 'umb');
    final Finder suggestion = find.byKey(
      const ValueKey<String>('capture-suggestion-transfer-umbuchung tagesgeld'),
    );
    expect(suggestion, findsOneWidget);
    await _tap(tester, suggestion);
    expect(
      tester
          .widget<SegmentedButton<TransactionType>>(
            find.byType(SegmentedButton<TransactionType>),
          )
          .selected,
      <TransactionType>{TransactionType.transfer},
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('capture-source-row')),
        matching: find.text('Girokonto'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('capture-target-row')),
        matching: find.text('Tagesgeld'),
      ),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(_amountField()).controller!.text, '30');
    expect(
      find.byKey(const ValueKey<String>('capture-category-row')),
      findsNothing,
    );
  });

  testWidgets('date sheet keeps 48 dp day touch targets on narrow screens', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a1', name: 'Girokonto');
    await pumpRouterApp(
      tester,
      db,
      initialLocation: '/start',
      surfaceSize: const Size(360, 640),
    );
    final AppLocalizations l10n = await _l10n();
    await _openCapture(tester, l10n);
    await _tap(tester, find.byKey(const ValueKey<String>('capture-date-row')));
    final String today = WallClock.formatDate(DateTime.now());
    final Size size = tester.getSize(
      find.byKey(ValueKey<String>('capture-date-$today')),
    );
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets(
    'opening capture does not discard an active accessible undo snackbar',
    (WidgetTester tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await fx.addAccount(id: 'a1', name: 'Girokonto');
      await pumpRouterApp(tester, db, initialLocation: '/start');
      final AppLocalizations l10n = await _l10n();
      await _openCapture(tester, l10n);
      await _enterText(tester, _amountField(), '5');
      await _enterText(tester, _titleField(), 'Test');
      await _tap(tester, find.byKey(const ValueKey<String>('capture-save')));
      expect(find.byType(SnackBar), findsOneWidget);

      await _openCapture(tester, l10n);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('capture-save')),
            )
            .onPressed,
        isNotNull,
      );
      await _tap(tester, find.byIcon(Icons.close));
      expect(find.byType(SnackBar), findsOneWidget);
      await _tap(tester, find.text(l10n.actionUndo));
      expect((await DriftTransactionRepository(db).listPage()).items, isEmpty);
    },
  );

  testWidgets('undo snackbar auto-dismisses after five seconds', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a1', name: 'Girokonto');
    await pumpRouterApp(tester, db, initialLocation: '/start');
    final AppLocalizations l10n = await _l10n();
    await _openCapture(tester, l10n);
    await _enterText(tester, _amountField(), '5');
    await _enterText(tester, _titleField(), 'Test');
    await _tap(tester, find.byKey(const ValueKey<String>('capture-save')));
    expect(find.byType(SnackBar), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(
      (await DriftTransactionRepository(db).listPage()).items,
      hasLength(1),
    );
  });

  testWidgets(
    'with accessibility navigation undo snackbars stay until action or '
    'replacement',
    (WidgetTester tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await fx.addAccount(id: 'a1', name: 'Girokonto');
      await pumpRouterApp(tester, db, initialLocation: '/start');
      final AppLocalizations l10n = await _l10n();
      await _openCapture(tester, l10n);
      await _enterText(tester, _amountField(), '5');
      await _enterText(tester, _titleField(), 'Test');
      await _tap(tester, find.byKey(const ValueKey<String>('capture-save')));
      expect(find.byType(SnackBar), findsOneWidget);
      expect(tester.widget<SnackBar>(find.byType(SnackBar)).persist, isTrue);
      await tester.pump(const Duration(seconds: 6));
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text(l10n.actionUndo), findsOneWidget);
      await _tap(tester, find.text(l10n.actionUndo));
      expect((await DriftTransactionRepository(db).listPage()).items, isEmpty);

      await _openCapture(tester, l10n);
      await _enterText(tester, _amountField(), '6');
      await _enterText(tester, _titleField(), 'Test zwei');
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-save-and-new')),
      );
      expect(
        find.byKey(const ValueKey<String>('capture-inline-snackbar')),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 6));
      expect(
        find.byKey(const ValueKey<String>('capture-inline-snackbar')),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-inline-undo')),
      );
      expect((await DriftTransactionRepository(db).listPage()).items, isEmpty);
    },
  );

  testWidgets(
    'save failure keeps inputs and shows a persistent inline banner with '
    'retry',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a1', name: 'Girokonto');
      final _FlakyTransactionRepository repo = _FlakyTransactionRepository(db);
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/start',
        transactionRepository: repo,
      );
      final AppLocalizations l10n = await _l10n();
      await _openCapture(tester, l10n);
      await _enterText(tester, _amountField(), '12,50');
      await _enterText(tester, _titleField(), 'Test');
      repo.failInserts = true;
      await _tap(tester, find.byKey(const ValueKey<String>('capture-save')));
      expect(find.byType(CaptureScreen), findsOneWidget);
      expect(find.text(l10n.errorStorage), findsOneWidget);
      expect(find.text(l10n.actionRetry), findsOneWidget);
      expect(
        tester.widget<TextField>(_amountField()).controller!.text,
        '12,50',
      );
      expect(tester.widget<TextField>(_titleField()).controller!.text, 'Test');
      expect(repo.insertAttempts, 1);
      expect((await DriftTransactionRepository(db).listPage()).items, isEmpty);

      repo.failInserts = false;
      await _tap(tester, find.text(l10n.actionRetry));
      expect(find.byType(CaptureScreen), findsNothing);
      expect(repo.insertAttempts, 2);
      expect(
        (await DriftTransactionRepository(db).listPage()).items,
        hasLength(1),
      );
    },
  );

  testWidgets(
    'undo from the account detail empty-state CTA removes the booking from '
    'the detail list',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a1', name: 'Girokonto');
      await pumpRouterApp(tester, db, initialLocation: '/accounts/a1');
      final AppLocalizations l10n = await _l10n();
      await _tap(
        tester,
        find.widgetWithText(FilledButton, l10n.accountDetailCreateBooking),
      );
      expect(find.byType(CaptureScreen), findsOneWidget);
      await _enterText(tester, _amountField(), '12,50');
      await _enterText(tester, _titleField(), 'Neue Buchung');
      await _tap(tester, find.byKey(const ValueKey<String>('capture-save')));
      expect(find.byType(CaptureScreen), findsNothing);
      expect(find.text('Neue Buchung'), findsOneWidget);
      await _tap(tester, find.text(l10n.actionUndo));
      expect(find.text('Neue Buchung'), findsNothing);
      expect(find.text(l10n.accountDetailNoBookingsTitle), findsOneWidget);
    },
  );

  testWidgets(
    'capture and its sheets reflow at 200 % text in narrow portrait and '
    'landscape',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a1', name: 'Langnamiges Girokonto mit Zusatz');
      await fx.addCategory(id: 'c1', name: 'Lebensmittel und Haushalt');
      await fx.addTransaction(
        id: 'old',
        accountId: 'a1',
        categoryId: 'c1',
        title: 'Sehr lange Bezeichnung für einen Einkauf',
        amountCents: 1234,
        occurredAt: _pastOccurred(2),
      );
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/start',
        textScale: 2,
        surfaceSize: const Size(320, 568),
      );
      final AppLocalizations l10n = await _l10n();
      await _openCapture(tester, l10n);
      expect(tester.takeException(), isNull);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-category-row')),
      );
      expect(tester.takeException(), isNull);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-category-none')),
      );
      expect(tester.takeException(), isNull);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-date-row')),
      );
      expect(tester.takeException(), isNull);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-date-today')),
      );
      expect(tester.takeException(), isNull);

      await tester.binding.setSurfaceSize(const Size(800, 400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-account-row')),
      );
      expect(tester.takeException(), isNull);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-account-a1')),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
