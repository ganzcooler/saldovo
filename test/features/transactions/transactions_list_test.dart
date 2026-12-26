import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/theme/app_colors.dart';
import 'package:saldovo/core/theme/app_typography.dart';
import 'package:saldovo/core/widgets/app_tappable.dart';
import 'package:saldovo/core/widgets/delayed_skeleton.dart';
import 'package:saldovo/features/accounts/data/account_repository_provider.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/categories/data/category_repository_provider.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/data/transaction_repository_provider.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';
import 'package:saldovo/features/transactions/presentation/capture_screen.dart';
import 'package:saldovo/features/transactions/presentation/ledger_refresh.dart';
import 'package:saldovo/features/transactions/presentation/transactions_revision.dart';
import 'package:saldovo/features/transactions/presentation/transactions_screen.dart';

import '../../helpers/database_fixture.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/router_app.dart';

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

Finder _listScrollable() => find.descendant(
  of: find.byType(CustomScrollView),
  matching: find.byType(Scrollable),
);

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

DateTime _fixedNow() => DateTime(2026, 12, 18, 12, 0);

Future<void> _pumpTransactions(
  WidgetTester tester,
  AppDatabase db, {
  DateTime Function()? clock,
  TransactionListFilter? filter,
  TransactionRepository? transactionRepository,
  double textScale = 1,
  Size? surfaceSize,
}) async {
  final TransactionRepository transactions =
      transactionRepository ?? DriftTransactionRepository(db);
  final DriftAccountRepository accounts = DriftAccountRepository(
    db,
    transactions: transactions,
  );
  final DriftCategoryRepository categories = DriftCategoryRepository(db);
  await pumpTestApp(
    tester,
    TransactionsScreen(clock: clock ?? _fixedNow, initialFilter: filter),
    textScale: textScale,
    surfaceSize: surfaceSize,
    overrides: <Override>[
      accountRepositoryProvider.overrideWithValue(accounts),
      categoryRepositoryProvider.overrideWithValue(categories),
      transactionRepositoryProvider.overrideWithValue(transactions),
    ],
  );
  await tester.pumpAndSettle();
}

class _FixedPageTransactionRepository extends DriftTransactionRepository {
  _FixedPageTransactionRepository(
    super.db, {
    required this.pages,
    this.failOnPageCall,
  });

  final List<TransactionPage> pages;
  final Set<int>? failOnPageCall;
  int pageCallCount = 0;
  int _nextPage = 0;

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) {
    final int call = pageCallCount + 1;
    pageCallCount = call;
    if (failOnPageCall?.contains(call) ?? false) {
      return Future<TransactionPage>.error(const StorageFailure());
    }
    if (_nextPage >= pages.length) {
      return Future<TransactionPage>.value(
        const TransactionPage(items: <Transaction>[], hasMore: false),
      );
    }
    return Future<TransactionPage>.value(pages[_nextPage++]);
  }

  @override
  Future<List<RunningBalance>> runningBalancesForPage(
    List<String> transactionIds, {
    String? accountFilter,
  }) {
    return Future<List<RunningBalance>>.value(const <RunningBalance>[]);
  }
}

class _DelayedFirstPageRepository extends DriftTransactionRepository {
  _DelayedFirstPageRepository(super.db);

  final Completer<TransactionPage> firstPage = Completer<TransactionPage>();
  final Completer<List<RunningBalance>> balances =
      Completer<List<RunningBalance>>();

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) {
    return firstPage.future;
  }

  @override
  Future<List<RunningBalance>> runningBalancesForPage(
    List<String> transactionIds, {
    String? accountFilter,
  }) {
    return balances.future;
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

  testWidgets('empty state shows the first-booking CTA and opens capture', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a1', name: 'Giro');
    await pumpRouterApp(tester, db, initialLocation: '/transactions');
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.transactionsEmptyTitle), findsOneWidget);
    expect(find.text(l10n.transactionsCreateFirst), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('transactions-footer')),
      findsNothing,
    );
    await _tap(tester, find.text(l10n.transactionsCreateFirst));
    expect(find.byType(CaptureScreen), findsOneWidget);
  });

  testWidgets(
    'groups by month and day with running balances for all booking types, '
    'badges, signs and archived marker',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addAccount(id: 'b', name: 'Kasse', sortOrder: 1);
      await fx.addAccount(
        id: 'archived-acc',
        name: 'Altkonto',
        sortOrder: 2,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addCategory(id: 'c1', name: 'Lebensmittel');
      final String archivedCategory = (await fx.addCategory(
        id: 'c2',
        name: 'Altkategorie',
        archivedAt: DateTime.utc(2026, 1, 1),
      )).id;

      await fx.addTransaction(
        id: 'nov-alt',
        accountId: 'archived-acc',
        categoryId: archivedCategory,
        amountCents: 1000,
        occurredAt: '2026-11-15T10:00',
        title: 'Alt',
      );
      await fx.addTransaction(
        id: 'open-a',
        type: TransactionType.adjustment,
        accountId: 'a',
        amountCents: 100000,
        occurredAt: '2026-11-30T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        id: 'open-b',
        type: TransactionType.adjustment,
        accountId: 'b',
        amountCents: 50000,
        occurredAt: '2026-11-30T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        id: 'expense',
        accountId: 'a',
        categoryId: 'c1',
        amountCents: 2000,
        occurredAt: '2026-12-17T10:00',
        title: 'Einkauf',
      );
      await fx.addTransaction(
        id: 'income',
        type: TransactionType.income,
        accountId: 'a',
        amountCents: 5000,
        occurredAt: '2026-12-18T09:00',
        title: 'Gehalt',
      );
      await fx.addTransaction(
        id: 'transfer',
        type: TransactionType.transfer,
        accountId: 'a',
        targetAccountId: 'b',
        amountCents: 10000,
        occurredAt: '2026-12-18T10:00',
        title: 'Umbuchung',
      );
      await _pumpTransactions(tester, db);
      final AppLocalizations l10n = await _l10n();

      expect(find.text('Dezember 2026'), findsOneWidget);
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text(l10n.transactionsRunningMonthBadge), findsOneWidget);
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('transaction-month-2026-12')))
            .dy,
        lessThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('transaction-month-2026-11')),
              )
              .dy,
        ),
      );
      expect(find.text('Heute · 18. Dezember'), findsOneWidget);
      expect(find.text('Gestern · 17. Dezember'), findsOneWidget);

      final Finder transferRow = find.byKey(
        const ValueKey<String>('transaction-row-transfer'),
      );
      expect(transferRow, findsOneWidget);
      expect(
        find.descendant(of: transferRow, matching: find.text('Giro → Kasse')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: transferRow,
          matching: find.text('Quelle ${AppFormats.currencyCents(93000)}'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: transferRow,
          matching: find.text('Ziel ${AppFormats.currencyCents(60000)}'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: transferRow,
          matching: find.text(AppFormats.currencyCents(10000)),
        ),
        findsOneWidget,
      );

      final Finder incomeRow = find.byKey(
        const ValueKey<String>('transaction-row-income'),
      );
      expect(
        find.descendant(
          of: incomeRow,
          matching: find.text('Ohne Kategorie · Giro'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: incomeRow,
          matching: find.text('+${AppFormats.currencyCents(5000)}'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: incomeRow,
          matching: find.text('Kontostand ${AppFormats.currencyCents(103000)}'),
        ),
        findsOneWidget,
      );
      final Text incomeAmount = tester.widget<Text>(
        find.descendant(
          of: incomeRow,
          matching: find.text('+${AppFormats.currencyCents(5000)}'),
        ),
      );
      expect(incomeAmount.style?.color, SaldovoColors.light.positive);
      expect(
        incomeAmount.style?.fontFeatures,
        SaldovoTypography.tabularFigures,
      );

      final Finder expenseRow = find.byKey(
        const ValueKey<String>('transaction-row-expense'),
      );
      expect(
        find.descendant(
          of: expenseRow,
          matching: find.text('Lebensmittel · Giro'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: expenseRow,
          matching: find.text(AppFormats.currencyCents(-2000)),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: expenseRow,
          matching: find.text('Kontostand ${AppFormats.currencyCents(98000)}'),
        ),
        findsOneWidget,
      );
      final Text expenseAmount = tester.widget<Text>(
        find.descendant(
          of: expenseRow,
          matching: find.text(AppFormats.currencyCents(-2000)),
        ),
      );
      expect(expenseAmount.style?.color, SaldovoColors.light.negative);

      final Finder openingRow = find.byKey(
        const ValueKey<String>('transaction-row-open-a'),
      );
      expect(
        find.descendant(
          of: openingRow,
          matching: find.text(l10n.adjustmentBadge),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: openingRow,
          matching: find.text('+${AppFormats.currencyCents(100000)}'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: openingRow,
          matching: find.text('Kontostand ${AppFormats.currencyCents(100000)}'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: openingRow,
          matching: find.byIcon(Icons.balance_outlined),
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.swap_horiz), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('transaction-swipe-open-a')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-swipe-expense')),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('transaction-row-nov-alt')),
        300,
        scrollable: _listScrollable(),
      );
      await tester.pumpAndSettle();
      expect(find.text('Montag, 30. November'), findsOneWidget);
      expect(find.text('Sonntag, 15. November'), findsOneWidget);
      final Finder archivedRow = find.byKey(
        const ValueKey<String>('transaction-row-nov-alt'),
      );
      expect(
        find.descendant(
          of: archivedRow,
          matching: find.text(l10n.accountsArchivedBadge),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: archivedRow,
          matching: find.text('Altkategorie · Altkonto'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'active account filter shows one running balance for the filtered account '
    'on transfers',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addAccount(id: 'b', name: 'Kasse', sortOrder: 1);
      await fx.addTransaction(
        id: 'open-b',
        type: TransactionType.adjustment,
        accountId: 'b',
        amountCents: 50000,
        occurredAt: '2026-11-30T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        id: 'transfer',
        type: TransactionType.transfer,
        accountId: 'a',
        targetAccountId: 'b',
        amountCents: 10000,
        occurredAt: '2026-12-18T10:00',
        title: 'Umbuchung',
      );
      await _pumpTransactions(
        tester,
        db,
        filter: const TransactionListFilter(accountId: 'b'),
      );
      final Finder transferRow = find.byKey(
        const ValueKey<String>('transaction-row-transfer'),
      );
      expect(transferRow, findsOneWidget);
      expect(
        find.descendant(
          of: transferRow,
          matching: find.text('Kontostand ${AppFormats.currencyCents(60000)}'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: transferRow,
          matching: find.textContaining('Quelle'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: transferRow, matching: find.textContaining('Ziel')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-open-b')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'initial load shows a skeleton only after the delay and then avoids a '
    'layout jump',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      final _DelayedFirstPageRepository repo = _DelayedFirstPageRepository(db);
      await pumpTestApp(
        tester,
        const TransactionsScreen(clock: _fixedNow),
        overrides: <Override>[
          accountRepositoryProvider.overrideWithValue(
            DriftAccountRepository(db, transactions: repo),
          ),
          categoryRepositoryProvider.overrideWithValue(
            DriftCategoryRepository(db),
          ),
          transactionRepositoryProvider.overrideWithValue(repo),
        ],
      );
      await tester.pump();
      // No skeleton rows before ~150 ms.
      expect(find.byType(SkeletonBox), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SkeletonBox), findsNothing);
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(SkeletonBox), findsWidgets);

      repo.firstPage.complete(
        const TransactionPage(
          items: <Transaction>[
            Transaction(
              id: 'tx1',
              type: TransactionType.expense,
              amountCents: 1000,
              occurredAt: '2026-12-18T10:00',
              accountId: 'a',
              title: 'Test',
            ),
          ],
          hasMore: false,
        ),
      );
      repo.balances.complete(<RunningBalance>[
        const RunningBalance(
          transactionId: 'tx1',
          accountId: 'a',
          balanceCents: -1000,
        ),
      ]);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('transaction-row-tx1')),
        findsOneWidget,
      );
      expect(find.byType(SkeletonBox), findsNothing);
    },
  );

  testWidgets(
    'manual load more appends without duplicates and updates footer',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      const Transaction tx1 = Transaction(
        id: 'tx1',
        type: TransactionType.expense,
        amountCents: 1000,
        occurredAt: '2026-12-18T10:00',
        accountId: 'a',
        title: 'Eins',
      );
      const Transaction tx2 = Transaction(
        id: 'tx2',
        type: TransactionType.expense,
        amountCents: 2000,
        occurredAt: '2026-12-17T10:00',
        accountId: 'a',
        title: 'Zwei',
      );
      const Transaction tx3 = Transaction(
        id: 'tx3',
        type: TransactionType.expense,
        amountCents: 3000,
        occurredAt: '2026-12-16T10:00',
        accountId: 'a',
        title: 'Drei',
      );
      final _FixedPageTransactionRepository repo =
          _FixedPageTransactionRepository(
            db,
            pages: <TransactionPage>[
              const TransactionPage(
                items: <Transaction>[tx1, tx2],
                hasMore: true,
                nextCursor: TransactionCursor(
                  occurredAt: '2026-12-17T10:00',
                  id: 'tx2',
                ),
              ),
              const TransactionPage(
                items: <Transaction>[tx2, tx3],
                hasMore: false,
              ),
            ],
          );
      await _pumpTransactions(tester, db, transactionRepository: repo);
      final AppLocalizations l10n = await _l10n();
      expect(
        find.text(l10n.transactionsLoadedMoreAvailable(2, 1)),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-tx3')),
        findsNothing,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-load-more-button')),
      );
      expect(find.text(l10n.transactionsAllLoaded(3)), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('transaction-row-tx3')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-tx2')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-tx1')),
        findsOneWidget,
      );
      expect(repo.pageCallCount, 2);
    },
  );

  testWidgets('infinite scroll near the end loads the next page', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    for (int i = 0; i < 55; i++) {
      final DateTime date = DateTime(2026, 12, 18).subtract(Duration(days: i));
      await fx.addTransaction(
        id: 'tx-$i',
        accountId: 'a',
        amountCents: 100 + i,
        occurredAt:
            '${date.year}-${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}T10:00',
        title: 'Buchung $i',
      );
    }
    await _pumpTransactions(tester, db);
    final AppLocalizations l10n = await _l10n();
    expect(
      find.text(l10n.transactionsLoadedMoreAvailable(50, 1)),
      findsNothing,
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('transactions-footer')),
      500,
      scrollable: _listScrollable(),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.transactionsAllLoaded(55)), findsOneWidget);
  });

  testWidgets('load more error keeps rows and retries from footer', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    const Transaction tx1 = Transaction(
      id: 'tx1',
      type: TransactionType.expense,
      amountCents: 1000,
      occurredAt: '2026-12-18T10:00',
      accountId: 'a',
      title: 'Eins',
    );
    const Transaction tx2 = Transaction(
      id: 'tx2',
      type: TransactionType.expense,
      amountCents: 2000,
      occurredAt: '2026-12-17T10:00',
      accountId: 'a',
      title: 'Zwei',
    );
    final _FixedPageTransactionRepository repo =
        _FixedPageTransactionRepository(
          db,
          failOnPageCall: <int>{2},
          pages: <TransactionPage>[
            const TransactionPage(
              items: <Transaction>[tx1],
              hasMore: true,
              nextCursor: TransactionCursor(
                occurredAt: '2026-12-18T10:00',
                id: 'tx1',
              ),
            ),
            const TransactionPage(items: <Transaction>[tx2], hasMore: false),
          ],
        );
    await _pumpTransactions(tester, db, transactionRepository: repo);
    final AppLocalizations l10n = await _l10n();
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-load-more-button')),
    );
    expect(find.text(l10n.transactionsLoadMoreError), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('transaction-row-tx1')),
      findsOneWidget,
    );
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.text(l10n.transactionsAllLoaded(2)), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('transaction-row-tx2')),
      findsOneWidget,
    );
  });

  testWidgets('stale page responses are discarded via sequence token', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    const Transaction initial = Transaction(
      id: 'initial',
      type: TransactionType.expense,
      amountCents: 1000,
      occurredAt: '2026-12-18T10:00',
      accountId: 'a',
      title: 'Alt',
    );
    const Transaction fresh = Transaction(
      id: 'fresh',
      type: TransactionType.expense,
      amountCents: 2000,
      occurredAt: '2026-12-18T11:00',
      accountId: 'a',
      title: 'Neu',
    );
    const Transaction stale = Transaction(
      id: 'stale',
      type: TransactionType.expense,
      amountCents: 3000,
      occurredAt: '2026-12-17T10:00',
      accountId: 'a',
      title: 'Veraltet',
    );
    final _StaleResponseRepository repo = _StaleResponseRepository(
      db,
      initial: initial,
      fresh: fresh,
      stale: stale,
    );
    await _pumpTransactions(tester, db, transactionRepository: repo);
    expect(
      find.byKey(const ValueKey<String>('transaction-row-initial')),
      findsOneWidget,
    );

    // Start loading page 2 (held open), then refresh with a newer response.
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-load-more-button')),
    );
    final BuildContext context = tester.element(
      find.byType(TransactionsScreen),
    );
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    container.read(transactionsRevisionProvider.notifier).bump();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('transaction-row-fresh')),
      findsOneWidget,
    );

    repo.stalePage.complete(
      const TransactionPage(items: <Transaction>[stale], hasMore: false),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('transaction-row-stale')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('transaction-row-fresh')),
      findsOneWidget,
    );
  });

  testWidgets('list load error shows retry and recovers', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    final _ListErrorRepository repo = _ListErrorRepository(db);
    await _pumpTransactions(tester, db, transactionRepository: repo);
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.transactionsLoadError), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('transactions-footer')),
      findsNothing,
    );
    repo.fail = false;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.text(l10n.transactionsEmptyTitle), findsOneWidget);
  });

  testWidgets('direct ledger insertion invalidates list after refresh helper', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    await _pumpTransactions(tester, db);
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.transactionsEmptyTitle), findsOneWidget);
    await fx.addTransaction(
      id: 'imported',
      accountId: 'a',
      amountCents: 1500,
      occurredAt: '2026-12-18T10:00',
      title: 'Importiert',
    );
    final BuildContext context = tester.element(
      find.byType(TransactionsScreen),
    );
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    refreshLedgerAfterMutation(container);
    await tester.pumpAndSettle();
    expect(find.text('Importiert'), findsOneWidget);
    expect(
      find.text('Kontostand ${AppFormats.currencyCents(-1500)}'),
      findsOneWidget,
    );
  });
  testWidgets(
    'detail sheet shows fields, badges, running balances, archived refs and '
    'adjustment explanation',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addAccount(id: 'b', name: 'Kasse', sortOrder: 1);
      await fx.addAccount(
        id: 'archived-acc',
        name: 'Altkonto',
        sortOrder: 2,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addCategory(id: 'c1', name: 'Lebensmittel');
      final String archivedCategory = (await fx.addCategory(
        id: 'c2',
        name: 'Altkategorie',
        archivedAt: DateTime.utc(2026, 1, 1),
      )).id;
      await fx.addTransaction(
        id: 'open-a',
        type: TransactionType.adjustment,
        accountId: 'a',
        amountCents: 100000,
        occurredAt: '2026-11-30T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        id: 'open-b',
        type: TransactionType.adjustment,
        accountId: 'b',
        amountCents: 50000,
        occurredAt: '2026-11-30T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        id: 'e2',
        accountId: 'archived-acc',
        categoryId: archivedCategory,
        amountCents: 1000,
        occurredAt: '2026-12-16T10:00',
        title: 'Alt',
      );
      await fx.addTransaction(
        id: 'e1',
        accountId: 'a',
        categoryId: 'c1',
        amountCents: 2000,
        occurredAt: '2026-12-17T10:00',
        title: 'Einkauf',
        payee: 'Rewe',
        note: 'Wochenkauf',
      );
      await fx.addTransaction(
        id: 't1',
        type: TransactionType.transfer,
        accountId: 'a',
        targetAccountId: 'b',
        amountCents: 5000,
        occurredAt: '2026-12-18T10:00',
        title: 'Umbuchung',
        note: 'Transfernotiz',
      );
      await _pumpTransactions(tester, db);
      final AppLocalizations l10n = await _l10n();

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-row-e1')),
      );
      expect(find.text(l10n.transactionsDetailTitle), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('transaction-detail-title')),
        findsOneWidget,
      );
      expect(find.text('Einkauf'), findsWidgets);
      expect(find.text(AppFormats.currencyCents(-2000)), findsWidgets);
      expect(find.text('17.12.2026'), findsOneWidget);
      expect(find.text('Lebensmittel'), findsOneWidget);
      expect(find.text('Giro'), findsWidgets);
      expect(find.text('Rewe'), findsOneWidget);
      expect(find.text('Wochenkauf'), findsOneWidget);
      expect(find.text(l10n.transactionsBalanceAfter), findsOneWidget);
      expect(find.text(AppFormats.currencyCents(98000)), findsOneWidget);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('transaction-row-t1')),
        -300,
        scrollable: _listScrollable(),
      );
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-row-t1')),
      );
      expect(find.text(l10n.transactionsBalanceSourceAfter), findsOneWidget);
      expect(find.text(l10n.transactionsBalanceTargetAfter), findsOneWidget);
      expect(find.text(AppFormats.currencyCents(93000)), findsOneWidget);
      expect(find.text(AppFormats.currencyCents(55000)), findsOneWidget);
      expect(find.text('Giro'), findsWidgets);
      expect(find.text('Kasse'), findsWidgets);
      expect(find.text('Transfernotiz'), findsOneWidget);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('transaction-row-e2')),
        300,
        scrollable: _listScrollable(),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-row-e2')),
      );
      expect(find.text(l10n.accountsArchivedBadge), findsWidgets);
      expect(find.text('Altkategorie'), findsOneWidget);
      expect(find.text('Altkonto'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('transaction-detail-category')),
        findsOneWidget,
      );
      expect(find.text(l10n.transactionsArchivedNote), findsOneWidget);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('transaction-row-open-a')),
        300,
        scrollable: _listScrollable(),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-row-open-a')),
      );
      expect(find.text(l10n.adjustmentBadge), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('transaction-detail-delete')),
        findsNothing,
      );
      expect(find.text(l10n.transactionsAdjustmentNote), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('transaction-detail-edit')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'editing an adjustment validates inline with focus, closes with a '
    'success message and no undo, and archived accounts lock it',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addAccount(
        id: 'archived-acc',
        name: 'Altkonto',
        sortOrder: 1,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addTransaction(
        id: 'adj',
        type: TransactionType.adjustment,
        accountId: 'a',
        amountCents: 100000,
        occurredAt: '2026-11-30T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        id: 'archived-adj',
        type: TransactionType.adjustment,
        accountId: 'archived-acc',
        amountCents: -500,
        occurredAt: '2026-11-29T00:00',
        title: 'Anfangsbestand',
      );
      await _pumpTransactions(tester, db);
      final AppLocalizations l10n = await _l10n();

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-row-archived-adj')),
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('transaction-detail-edit')),
            )
            .onPressed,
        isNull,
      );
      expect(
        find.textContaining(l10n.transactionsAdjustmentLockedNote),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-row-adj')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-detail-edit')),
      );
      expect(find.text(l10n.adjustmentEditTitle), findsOneWidget);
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
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('adjustment-amount-field')),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('adjustment-amount-field')),
        '50,00',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('adjustment-save-button')),
      );
      expect(find.text(l10n.adjustmentEditTitle), findsNothing);
      expect(find.text(l10n.transactionsDetailTitle), findsNothing);
      expect(find.text(l10n.transactionsSavedMessage), findsOneWidget);
      expect(find.text(l10n.actionUndo), findsNothing);
      final TransactionRow row = (await db.select(db.transactions).get())
          .firstWhere((TransactionRow row) => row.id == 'adj');
      expect(row.amountCents, 5000);
      expect(find.text('+${AppFormats.currencyCents(5000)}'), findsOneWidget);
    },
  );

  testWidgets(
    'editing an expense validates with first-error focus, hides archived '
    'choices, edits category/account/amount/payee/note and keeps time',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addAccount(id: 'b', name: 'Kasse', sortOrder: 1);
      await fx.addAccount(
        id: 'archived-acc',
        name: 'Altkonto',
        sortOrder: 2,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addCategory(id: 'c1', name: 'Lebensmittel');
      await fx.addCategory(id: 'c3', name: 'Sonstiges');
      await fx.addCategory(
        id: 'c2',
        name: 'Altkategorie',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addTransaction(
        id: 'open-a',
        type: TransactionType.adjustment,
        accountId: 'a',
        amountCents: 100000,
        occurredAt: '2026-11-30T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        id: 'e1',
        accountId: 'a',
        categoryId: 'c1',
        amountCents: 2000,
        occurredAt: '2026-12-17T09:15',
        title: 'Einkauf',
        payee: 'Rewe',
        note: 'Wochenkauf',
      );
      await _pumpTransactions(tester, db);
      final AppLocalizations l10n = await _l10n();

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-row-e1')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-detail-edit')),
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('transaction-edit-title')),
            )
            .controller
            ?.text,
        'Einkauf',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('transaction-edit-amount')),
            )
            .controller
            ?.text,
        '20,00',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('transaction-edit-payee')),
            )
            .controller
            ?.text,
        'Rewe',
      );
      expect(find.text('17.12.2026'), findsOneWidget);
      expect(find.text('Lebensmittel'), findsOneWidget);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-category')),
      );
      expect(
        find.byKey(const ValueKey<String>('capture-category-c2')),
        findsNothing,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-category-c3')),
      );
      expect(
        tester
            .widget<AppTappable>(
              find.descendant(
                of: find.byKey(
                  const ValueKey<String>('transaction-edit-category'),
                ),
                matching: find.byType(AppTappable),
              ),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-account')),
      );
      expect(
        find.byKey(const ValueKey<String>('capture-account-archived-acc')),
        findsNothing,
      );
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-amount')),
        '0',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-title')),
        '   ',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-save')),
      );
      expect(find.text(l10n.captureAmountRequired), findsOneWidget);
      expect(find.text(l10n.captureTitleRequired), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('transaction-edit-amount')),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );
      expect(
        (await db.select(db.transactions).get())
            .firstWhere((TransactionRow row) => row.id == 'e1')
            .title,
        'Einkauf',
      );

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-amount')),
        '25,50',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-title')),
        'Wocheneinkauf',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-category')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-category-none')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-account')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-account-b')),
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-payee')),
        'Supermarkt',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-note')),
        'Geändert',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-save')),
      );
      expect(find.text(l10n.transactionsDetailTitle), findsNothing);
      expect(find.text(l10n.transactionsSavedMessage), findsOneWidget);
      expect(find.text(l10n.actionUndo), findsNothing);
      final TransactionRow row = (await db.select(db.transactions).get())
          .firstWhere((TransactionRow row) => row.id == 'e1');
      expect(row.title, 'Wocheneinkauf');
      expect(row.amountCents, 2550);
      expect(row.categoryId, isNull);
      expect(row.accountId, 'b');
      expect(row.payee, 'Supermarkt');
      expect(row.note, 'Geändert');
      expect(row.occurredAt, '2026-12-17T09:15');
      expect(find.text('Wocheneinkauf'), findsOneWidget);
      expect(find.text('Ohne Kategorie · Kasse'), findsOneWidget);
      expect(
        find.text('Kontostand ${AppFormats.currencyCents(-2550)}'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'editing a booking with archived references keeps the current archived '
    'values selectable but hides other archived values',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addAccount(
        id: 'archived-acc',
        name: 'Altkonto',
        sortOrder: 1,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addAccount(
        id: 'archived-acc-2',
        name: 'Noch alt',
        sortOrder: 2,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addCategory(id: 'c1', name: 'Lebensmittel');
      await fx.addCategory(
        id: 'archived-cat',
        name: 'Altkategorie',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addCategory(
        id: 'archived-cat-2',
        name: 'Noch alt',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addTransaction(
        id: 'e1',
        accountId: 'archived-acc',
        categoryId: 'archived-cat',
        amountCents: 500,
        occurredAt: '2026-12-10T10:00',
        title: 'Alt',
      );
      await _pumpTransactions(tester, db);
      final AppLocalizations l10n = await _l10n();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-row-e1')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-detail-edit')),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('transaction-edit-category')),
          matching: find.text(l10n.accountsArchivedBadge),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('transaction-edit-account')),
          matching: find.text(l10n.accountsArchivedBadge),
        ),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-category')),
      );
      expect(
        find.byKey(const ValueKey<String>('capture-category-archived-cat')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('capture-category-archived-cat-2')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('capture-category-c1')),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-account')),
      );
      expect(
        find.byKey(const ValueKey<String>('capture-account-archived-acc')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('capture-account-archived-acc-2')),
        findsNothing,
      );
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-title')),
        'Alt geändert',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-save')),
      );
      final TransactionRow row = (await db.select(db.transactions).get())
          .firstWhere((TransactionRow row) => row.id == 'e1');
      expect(row.title, 'Alt geändert');
      expect(row.accountId, 'archived-acc');
      expect(row.categoryId, 'archived-cat');
    },
  );

  testWidgets('changing the date updates occurred_at without changing time '
      'semantics', (WidgetTester tester) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    await fx.addTransaction(
      id: 'e1',
      accountId: 'a',
      amountCents: 1000,
      occurredAt: '2026-12-18T10:00',
      title: 'Buchung',
    );
    await _pumpTransactions(tester, db);
    final AppLocalizations l10n = await _l10n();
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transaction-row-e1')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transaction-detail-edit')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transaction-edit-date')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('capture-date-2026-12-17')),
    );
    expect(find.text('17.12.2026'), findsOneWidget);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transaction-edit-save')),
    );
    final TransactionRow row = (await db.select(db.transactions).getSingle());
    expect(row.occurredAt, '2026-12-17T00:00');
    await tester.pumpAndSettle();
    expect(find.text(l10n.transactionsSavedMessage), findsOneWidget);
  });

  testWidgets(
    'editing a transfer validates target != source, has no category or payee, '
    'and saves source/target changes',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addAccount(id: 'b', name: 'Kasse', sortOrder: 1);
      await fx.addAccount(id: 'c', name: 'Bank', sortOrder: 2);
      await fx.addTransaction(
        id: 'open-a',
        type: TransactionType.adjustment,
        accountId: 'a',
        amountCents: 100000,
        occurredAt: '2026-11-30T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        id: 'open-b',
        type: TransactionType.adjustment,
        accountId: 'b',
        amountCents: 50000,
        occurredAt: '2026-11-30T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        id: 't1',
        type: TransactionType.transfer,
        accountId: 'a',
        targetAccountId: 'b',
        amountCents: 10000,
        occurredAt: '2026-12-18T10:00',
        title: 'Umbuchung',
        note: 'Notiz',
      );
      await _pumpTransactions(tester, db);
      final AppLocalizations l10n = await _l10n();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-row-t1')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-detail-edit')),
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-edit-category')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-edit-payee')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-edit-source-account')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-edit-target-account')),
        findsOneWidget,
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-source-account')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-account-b')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-target-account')),
      );
      expect(
        find.byKey(const ValueKey<String>('capture-account-b')),
        findsNothing,
      );
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-save')),
      );
      expect(find.text(l10n.captureTargetSameAsSource), findsOneWidget);
      expect(
        tester
            .widget<AppTappable>(
              find.descendant(
                of: find.byKey(
                  const ValueKey<String>('transaction-edit-target-account'),
                ),
                matching: find.byType(AppTappable),
              ),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-target-account')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('capture-account-c')),
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-amount')),
        '15,00',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-note')),
        'Geändert',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-save')),
      );
      expect(find.text(l10n.transactionsDetailTitle), findsNothing);
      final TransactionRow row = (await db.select(db.transactions).get())
          .firstWhere((TransactionRow row) => row.id == 't1');
      expect(row.amountCents, 1500);
      expect(row.accountId, 'b');
      expect(row.targetAccountId, 'c');
      expect(row.note, 'Geändert');
      expect(row.categoryId, isNull);
      expect(row.payee, isNull);
      expect(row.occurredAt, '2026-12-18T10:00');
      await tester.pumpAndSettle();
      expect(find.text('Kasse → Bank'), findsOneWidget);
    },
  );

  testWidgets(
    'swipe delete removes row immediately, updates balances, supports 5s undo '
    'and second delete replaces the last undo',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        id: 'open',
        type: TransactionType.adjustment,
        accountId: 'a',
        amountCents: 100000,
        occurredAt: '2026-11-30T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        id: 'e1',
        accountId: 'a',
        amountCents: 2000,
        occurredAt: '2026-12-17T10:00',
        title: 'Eins',
      );
      await fx.addTransaction(
        id: 'e2',
        accountId: 'a',
        amountCents: 1000,
        occurredAt: '2026-12-18T10:00',
        title: 'Zwei',
      );
      await _pumpTransactions(tester, db);
      final AppLocalizations l10n = await _l10n();
      expect(
        find.text('Kontostand ${AppFormats.currencyCents(97000)}'),
        findsOneWidget,
      );

      await tester.drag(
        find.byKey(const ValueKey<String>('transaction-row-e1')),
        const Offset(-120, 0),
      );
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-swipe-delete-e1')),
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-e1')),
        findsNothing,
      );
      expect(find.text(l10n.transactionsDeletedMessage), findsOneWidget);
      expect(find.text(l10n.actionUndo), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).duration,
        const Duration(seconds: 5),
      );
      final TransactionRow deleted = (await db.select(db.transactions).get())
          .firstWhere((TransactionRow row) => row.id == 'e1');
      expect(deleted.deletedAt, isNotNull);
      expect(
        find.text('Kontostand ${AppFormats.currencyCents(99000)}'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<AppTappable>(
              find.descendant(
                of: find.byKey(const ValueKey<String>('transaction-row-open')),
                matching: find.byType(AppTappable),
              ),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );

      await _tap(tester, find.text(l10n.actionUndo));
      expect(
        find.byKey(const ValueKey<String>('transaction-row-e1')),
        findsOneWidget,
      );
      expect(
        (await db.select(db.transactions).get())
            .firstWhere((TransactionRow row) => row.id == 'e1')
            .deletedAt,
        isNull,
      );
      expect(
        find.text('Kontostand ${AppFormats.currencyCents(97000)}'),
        findsOneWidget,
      );
      expect(find.text(l10n.transactionsRestoredMessage), findsOneWidget);

      await tester.drag(
        find.byKey(const ValueKey<String>('transaction-row-e1')),
        const Offset(-120, 0),
      );
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-swipe-delete-e1')),
      );
      await tester.drag(
        find.byKey(const ValueKey<String>('transaction-row-e2')),
        const Offset(-120, 0),
      );
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-swipe-delete-e2')),
      );
      expect(find.text(l10n.actionUndo), findsOneWidget);
      await _tap(tester, find.text(l10n.actionUndo));
      final List<TransactionRow> rows = await db.select(db.transactions).get();
      expect(
        rows.firstWhere((TransactionRow row) => row.id == 'e1').deletedAt,
        isNotNull,
      );
      expect(
        rows.firstWhere((TransactionRow row) => row.id == 'e2').deletedAt,
        isNull,
      );
    },
  );

  testWidgets(
    'detail sheet delete hides adjustment delete and undo restores from there',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        id: 'open',
        type: TransactionType.adjustment,
        accountId: 'a',
        amountCents: 100000,
        occurredAt: '2026-11-30T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        id: 'e1',
        accountId: 'a',
        amountCents: 1000,
        occurredAt: '2026-12-18T10:00',
        title: 'Löschen',
      );
      await _pumpTransactions(tester, db);
      final AppLocalizations l10n = await _l10n();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-row-e1')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-detail-delete')),
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-e1')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-open')),
        findsOneWidget,
      );
      expect(find.text(l10n.transactionsDeletedMessage), findsOneWidget);
      expect(find.text(l10n.actionUndo), findsOneWidget);
      await _tap(tester, find.text(l10n.actionUndo));
      expect(
        find.byKey(const ValueKey<String>('transaction-row-e1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-open')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'capture save appears in list with running balance and undo removes it',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        id: 'open',
        type: TransactionType.adjustment,
        accountId: 'a',
        amountCents: 100000,
        occurredAt: '2020-01-01T00:00',
        title: 'Anfangsbestand',
      );
      await pumpRouterApp(tester, db, initialLocation: '/transactions');
      final AppLocalizations l10n = await _l10n();
      await _tap(tester, find.text(l10n.tabCapture).first);
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('capture-amount-field')),
        '12,50',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('capture-title-field')),
        'Kaffee',
      );
      await _tap(tester, find.byKey(const ValueKey<String>('capture-save')));
      expect(find.byType(CaptureScreen), findsNothing);
      expect(find.text('Kaffee'), findsOneWidget);
      expect(
        find.text('Kontostand ${AppFormats.currencyCents(98750)}'),
        findsOneWidget,
      );
      await _tap(tester, find.text(l10n.actionUndo));
      expect(find.text('Kaffee'), findsNothing);
      expect(
        find.text('Kontostand ${AppFormats.currencyCents(100000)}'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'delete undo snackbar persists with accessibility navigation until action',
    (WidgetTester tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        id: 'e1',
        accountId: 'a',
        amountCents: 1000,
        occurredAt: '2026-12-18T10:00',
        title: 'Buchung',
      );
      await _pumpTransactions(tester, db);
      final AppLocalizations l10n = await _l10n();
      await tester.drag(
        find.byKey(const ValueKey<String>('transaction-row-e1')),
        const Offset(-120, 0),
      );
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-swipe-delete-e1')),
      );
      expect(find.byType(SnackBar), findsOneWidget);
      expect(tester.widget<SnackBar>(find.byType(SnackBar)).persist, isTrue);
      await tester.pump(const Duration(seconds: 6));
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text(l10n.actionUndo), findsOneWidget);
      await _tap(tester, find.text(l10n.actionUndo));
      expect(
        find.byKey(const ValueKey<String>('transaction-row-e1')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'list, detail and edit reflow at 200 % text in narrow portrait and '
    'landscape',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Langnamiges Girokonto mit Zusatz');
      await fx.addCategory(id: 'c1', name: 'Lebensmittel und Haushalt');
      await fx.addTransaction(
        id: 'e1',
        accountId: 'a',
        categoryId: 'c1',
        amountCents: 1234567,
        occurredAt: '2026-12-18T10:00',
        title: 'Sehr lange Bezeichnung für eine Buchung',
        payee: 'Sehr langer Empfänger',
        note: 'Eine etwas längere Notiz',
      );
      await _pumpTransactions(
        tester,
        db,
        textScale: 2,
        surfaceSize: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
      final Finder row = find.byKey(
        const ValueKey<String>('transaction-row-e1'),
      );
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      final Rect rowRect = tester.getRect(row);
      await tester.tapAt(Offset(rowRect.center.dx, rowRect.top + 16));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-detail-edit')),
      );
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(800, 400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(320, 568));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'mutation refresh keeps loaded pages and recomputes balances in one bulk '
    'query',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      const Transaction tx1 = Transaction(
        id: 'tx1',
        type: TransactionType.expense,
        amountCents: 100,
        occurredAt: '2026-12-18T10:00',
        accountId: 'a',
        title: 'Eins',
      );
      const Transaction tx2 = Transaction(
        id: 'tx2',
        type: TransactionType.expense,
        amountCents: 200,
        occurredAt: '2026-12-17T10:00',
        accountId: 'a',
        title: 'Zwei',
      );
      const Transaction tx3 = Transaction(
        id: 'tx3',
        type: TransactionType.expense,
        amountCents: 300,
        occurredAt: '2026-12-16T10:00',
        accountId: 'a',
        title: 'Drei',
      );
      const Transaction tx4 = Transaction(
        id: 'tx4',
        type: TransactionType.expense,
        amountCents: 400,
        occurredAt: '2026-12-15T10:00',
        accountId: 'a',
        title: 'Vier',
      );
      final _CursorPageRepository repo = _CursorPageRepository(
        db,
        pagesByCursor: <String?, TransactionPage>{
          null: const TransactionPage(
            items: <Transaction>[tx1, tx2],
            hasMore: true,
            nextCursor: TransactionCursor(
              occurredAt: '2026-12-17T10:00',
              id: 'tx2',
            ),
          ),
          'tx2': const TransactionPage(
            items: <Transaction>[tx3, tx4],
            hasMore: true,
            nextCursor: TransactionCursor(
              occurredAt: '2026-12-15T10:00',
              id: 'tx4',
            ),
          ),
          'tx4': const TransactionPage(items: <Transaction>[], hasMore: false),
        },
      );
      await _pumpTransactions(tester, db, transactionRepository: repo);
      final AppLocalizations l10n = await _l10n();
      expect(
        find.text(l10n.transactionsLoadedMoreAvailable(2, 1)),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-load-more-button')),
      );
      expect(
        find.text(l10n.transactionsLoadedMoreAvailable(4, 2)),
        findsOneWidget,
      );

      final BuildContext context = tester.element(
        find.byType(TransactionsScreen),
      );
      final ProviderContainer container = ProviderScope.containerOf(
        context,
        listen: false,
      );
      refreshLedgerAfterMutation(container);
      await tester.pumpAndSettle();
      expect(
        find.text(l10n.transactionsLoadedMoreAvailable(4, 2)),
        findsOneWidget,
      );
      expect(repo.balanceIdBatches.last, hasLength(4));
      expect(
        find.byKey(const ValueKey<String>('transaction-row-tx1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-tx4')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'creating an account with opening balance refreshes the transaction list',
    (WidgetTester tester) async {
      final GoRouter router = await pumpRouterApp(
        tester,
        db,
        initialLocation: '/transactions',
      );
      final AppLocalizations l10n = await _l10n();
      expect(find.text(l10n.transactionsEmptyTitle), findsOneWidget);
      unawaited(router.push('/accounts/new'));
      await tester.pumpAndSettle();
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-name-field')),
        'Giro',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-balance-field')),
        '100,00',
      );
      await _tap(tester, find.text(l10n.actionSave));
      expect(find.text('Anfangsbestand'), findsOneWidget);
      expect(find.text('+${AppFormats.currencyCents(10000)}'), findsOneWidget);
    },
  );

  testWidgets(
    'account detail opens the same detail/edit flow for normal bookings',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        id: 'e1',
        accountId: 'a',
        amountCents: 1000,
        occurredAt: '2026-12-18T10:00',
        title: 'Buchung',
      );
      await pumpRouterApp(tester, db, initialLocation: '/accounts/a');
      final AppLocalizations l10n = await _l10n();
      await _tap(tester, find.byKey(const ValueKey<String>('account-tx-e1')));
      expect(find.text(l10n.transactionsDetailTitle), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('transaction-detail-edit')),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-detail-edit')),
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-edit-title')),
        findsOneWidget,
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-title')),
        'Geändert',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-save')),
      );
      expect(find.text(l10n.transactionsSavedMessage), findsOneWidget);
      expect(find.text('Geändert'), findsOneWidget);
      expect(find.text(AppFormats.currencyCents(-1000)), findsWidgets);
    },
  );
}

class _StaleResponseRepository extends DriftTransactionRepository {
  _StaleResponseRepository(
    super.db, {
    required this.initial,
    required this.fresh,
    required this.stale,
  });

  final Transaction initial;
  final Transaction fresh;
  final Transaction stale;
  final Completer<TransactionPage> stalePage = Completer<TransactionPage>();
  int pageOneCalls = 0;

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) {
    if (cursor != null) {
      return stalePage.future;
    }
    pageOneCalls++;
    if (pageOneCalls == 1) {
      return Future<TransactionPage>.value(
        TransactionPage(
          items: <Transaction>[initial],
          hasMore: true,
          nextCursor: const TransactionCursor(
            occurredAt: '2026-12-18T10:00',
            id: 'initial',
          ),
        ),
      );
    }
    return Future<TransactionPage>.value(
      TransactionPage(items: <Transaction>[fresh], hasMore: false),
    );
  }

  @override
  Future<List<RunningBalance>> runningBalancesForPage(
    List<String> transactionIds, {
    String? accountFilter,
  }) {
    return Future<List<RunningBalance>>.value(const <RunningBalance>[]);
  }
}

class _CursorPageRepository extends DriftTransactionRepository {
  _CursorPageRepository(super.db, {required this.pagesByCursor});

  final Map<String?, TransactionPage> pagesByCursor;
  final List<List<String>> balanceIdBatches = <List<String>>[];

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) {
    return Future<TransactionPage>.value(
      pagesByCursor[cursor?.id] ??
          const TransactionPage(items: <Transaction>[], hasMore: false),
    );
  }

  @override
  Future<List<RunningBalance>> runningBalancesForPage(
    List<String> transactionIds, {
    String? accountFilter,
  }) {
    balanceIdBatches.add(List<String>.of(transactionIds));
    return Future<List<RunningBalance>>.value(<RunningBalance>[
      for (final String id in transactionIds)
        RunningBalance(transactionId: id, accountId: 'a', balanceCents: -100),
    ]);
  }
}

class _ListErrorRepository extends DriftTransactionRepository {
  _ListErrorRepository(super.db);

  bool fail = true;

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) {
    if (fail) {
      return Future<TransactionPage>.error(const StorageFailure());
    }
    return super.listPage(
      cursor: cursor,
      limit: limit,
      filter: filter,
      search: search,
    );
  }
}
