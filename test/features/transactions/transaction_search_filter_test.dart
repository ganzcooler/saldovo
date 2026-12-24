import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/router/router.dart';
import 'package:saldovo/features/accounts/data/account_repository_provider.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/categories/data/category_repository_provider.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/data/transaction_repository_provider.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_drilldown.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';
import 'package:saldovo/features/transactions/presentation/transaction_actions.dart';
import 'package:saldovo/features/transactions/presentation/transaction_filter_sheet.dart';
import 'package:saldovo/features/transactions/presentation/transactions_screen.dart';

import '../../helpers/database_fixture.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/router_app.dart';

DateTime _fixedNow() => DateTime(2026, 12, 18, 12, 0);

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enterSearch(
  WidgetTester tester,
  String text, {
  Duration settle = const Duration(milliseconds: 300),
}) async {
  final Finder field = find.byKey(
    const ValueKey<String>('transactions-search-field'),
  );
  await tester.tap(field);
  await tester.pump();
  await tester.enterText(field, text);
  await tester.pump();
  await tester.pump(settle);
  await tester.pumpAndSettle();
}

Future<void> _pumpTransactions(
  WidgetTester tester,
  AppDatabase db, {
  TransactionRepository? transactionRepository,
  TransactionListFilter? filter,
  Size? surfaceSize,
}) async {
  final TransactionRepository transactions =
      transactionRepository ?? DriftTransactionRepository(db);
  await pumpTestApp(
    tester,
    TransactionsScreen(clock: _fixedNow, initialFilter: filter),
    surfaceSize: surfaceSize,
    overrides: <Override>[
      accountRepositoryProvider.overrideWithValue(
        DriftAccountRepository(db, transactions: transactions),
      ),
      categoryRepositoryProvider.overrideWithValue(DriftCategoryRepository(db)),
      transactionRepositoryProvider.overrideWithValue(transactions),
    ],
  );
  await tester.pumpAndSettle();
}

class _SearchSequenceRepository extends DriftTransactionRepository {
  _SearchSequenceRepository(super.db);

  final Completer<TransactionPage> oldSearch = Completer<TransactionPage>();
  final Completer<TransactionPage> newSearch = Completer<TransactionPage>();

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) {
    if (search == 'alt') {
      return oldSearch.future;
    }
    if (search == 'neu') {
      return newSearch.future;
    }
    return Future<TransactionPage>.value(
      const TransactionPage(
        items: <Transaction>[
          Transaction(
            id: 'initial',
            type: TransactionType.expense,
            amountCents: 1000,
            occurredAt: '2026-12-18T10:00',
            accountId: 'a',
            title: 'Initial',
          ),
        ],
        hasMore: false,
      ),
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

class _FailingTransactionRepository extends DriftTransactionRepository {
  _FailingTransactionRepository(super.db);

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

class _FilterSequenceRepository extends DriftTransactionRepository {
  _FilterSequenceRepository(super.db);

  final Completer<TransactionPage> oldFilter = Completer<TransactionPage>();
  final Completer<TransactionPage> newFilter = Completer<TransactionPage>();

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) {
    if (filter?.type == TransactionType.expense) {
      return oldFilter.future;
    }
    if (filter?.type == TransactionType.income) {
      return newFilter.future;
    }
    return Future<TransactionPage>.value(
      const TransactionPage(
        items: <Transaction>[
          Transaction(
            id: 'initial',
            type: TransactionType.expense,
            amountCents: 1000,
            occurredAt: '2026-12-18T10:00',
            accountId: 'a',
            title: 'Initial',
          ),
        ],
        hasMore: false,
      ),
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

class _LoadMoreRaceRepository extends DriftTransactionRepository {
  _LoadMoreRaceRepository(super.db);

  final Completer<TransactionPage> filterReload = Completer<TransactionPage>();
  int wrongCursorCalls = 0;

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) {
    if (cursor != null) {
      wrongCursorCalls++;
      return Future<TransactionPage>.error(const StorageFailure());
    }
    if (filter?.type == TransactionType.expense) {
      return filterReload.future;
    }
    return Future<TransactionPage>.value(
      const TransactionPage(
        items: <Transaction>[
          Transaction(
            id: 'initial',
            type: TransactionType.expense,
            amountCents: 1000,
            occurredAt: '2026-12-18T10:00',
            accountId: 'a',
            title: 'Initial',
          ),
        ],
        hasMore: true,
        nextCursor: TransactionCursor(
          occurredAt: '2026-12-18T10:00',
          id: 'initial',
        ),
      ),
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

class _GetByIdFailRepository extends DriftTransactionRepository {
  _GetByIdFailRepository(super.db);

  bool fail = true;

  @override
  Future<Transaction?> getById(String id) {
    if (fail) {
      fail = false;
      return Future<Transaction?>.error(const StorageFailure());
    }
    return super.getById(id);
  }
}

class _RecordingTransactionRepository extends DriftTransactionRepository {
  _RecordingTransactionRepository(super.db);

  final List<TransactionListFilter?> filters = <TransactionListFilter?>[];
  final List<TransactionCursor?> cursors = <TransactionCursor?>[];
  final List<String?> searches = <String?>[];

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) {
    filters.add(filter);
    cursors.add(cursor);
    searches.add(search);
    return super.listPage(
      cursor: cursor,
      limit: limit,
      filter: filter,
      search: search,
    );
  }
}

Future<void> _pickDay(WidgetTester tester, Finder field, int day) async {
  await _tap(tester, field);
  expect(find.byType(DatePickerDialog), findsOneWidget);
  final Finder cell = find.descendant(
    of: find.byType(CalendarDatePicker),
    matching: find.text('$day'),
  );
  await tester.tap(cell.last);
  await tester.pumpAndSettle();
  final BuildContext dialogContext = tester.element(
    find.byType(DatePickerDialog),
  );
  final String okLabel = MaterialLocalizations.of(dialogContext).okButtonLabel;
  await tester.tap(find.text(okLabel).last);
  await tester.pumpAndSettle();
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

  Future<void> seedSearchFixture() async {
    await fx.addAccount(id: 'a', name: 'Giro');
    await fx.addAccount(id: 'b', name: 'Kasse', sortOrder: 1);
    await fx.addCategory(id: 'c1', name: 'Lebensmittel');
    await fx.addTransaction(
      id: 'w',
      accountId: 'a',
      categoryId: 'c1',
      amountCents: 1500,
      occurredAt: '2026-12-10T10:00',
      title: 'Wocheneinkauf',
      payee: 'Supermarkt Müller',
      note: 'Bio Gemüse',
    );
    await fx.addTransaction(
      id: 'g',
      type: TransactionType.income,
      accountId: 'a',
      amountCents: 5000,
      occurredAt: '2026-12-18T09:00',
      title: 'Gehalt',
    );
    await fx.addTransaction(
      id: 'deleted',
      accountId: 'a',
      categoryId: 'c1',
      amountCents: 999,
      occurredAt: '2026-12-11T10:00',
      title: 'Wocheneinkauf gelöscht',
      deletedAt: DateTime.utc(2026, 12, 12),
    );
  }

  Future<void> seedFilterFixture() async {
    await fx.addAccount(id: 'a', name: 'Giro');
    await fx.addAccount(id: 'b', name: 'Kasse', sortOrder: 1);
    await fx.addAccount(
      id: 'archived-acc',
      name: 'Altkonto',
      sortOrder: 2,
      archivedAt: DateTime.utc(2026, 1, 1),
    );
    await fx.addCategory(id: 'c1', name: 'Lebensmittel');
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
      id: 'nov-food',
      accountId: 'a',
      categoryId: 'c1',
      amountCents: 1500,
      occurredAt: '2026-11-15T10:00',
      title: 'November Einkauf',
    );
    await fx.addTransaction(
      id: 'dec-food',
      accountId: 'a',
      categoryId: 'c1',
      amountCents: 2000,
      occurredAt: '2026-12-10T10:00',
      title: 'Bäckerei',
    );
    await fx.addTransaction(
      id: 'dec-income',
      type: TransactionType.income,
      accountId: 'a',
      categoryId: 'c1',
      amountCents: 5000,
      occurredAt: '2026-12-18T09:00',
      title: 'Gehalt',
    );
    await fx.addTransaction(
      id: 'dec-uncat',
      accountId: 'a',
      amountCents: 500,
      occurredAt: '2026-12-17T10:00',
      title: 'Kaffee',
    );
    await fx.addTransaction(
      id: 'dec-uncat-income',
      type: TransactionType.income,
      accountId: 'a',
      amountCents: 700,
      occurredAt: '2026-12-16T10:00',
      title: 'Erstattung',
    );
    await fx.addTransaction(
      id: 'dec-transfer',
      type: TransactionType.transfer,
      accountId: 'a',
      targetAccountId: 'b',
      amountCents: 10000,
      occurredAt: '2026-12-18T10:00',
      title: 'Sparen',
    );
    await fx.addTransaction(
      id: 'dec-arch',
      accountId: 'archived-acc',
      categoryId: 'c2',
      amountCents: 800,
      occurredAt: '2026-12-05T10:00',
      title: 'Alt',
    );
  }

  testWidgets(
    'search field debounces 250ms with spinner, supports clear, enter, escape '
    'and hints for invalid input',
    (WidgetTester tester) async {
      await seedSearchFixture();
      await _pumpTransactions(tester, db);
      final AppLocalizations l10n = await _l10n();
      final Finder field = find.byKey(
        const ValueKey<String>('transactions-search-field'),
      );
      expect(field, findsOneWidget);
      expect(
        tester.widget<TextField>(field).decoration?.hintText,
        l10n.transactionsSearchHint,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-search-spinner')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-search-clear')),
        findsNothing,
      );
      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('transaction-row-w')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-g')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-deleted')),
        findsNothing,
      );

      await tester.tap(field);
      await tester.enterText(field, 'woch');
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('transactions-search-spinner')),
        findsOneWidget,
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const ValueKey<String>('transactions-search-spinner')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-g')),
        findsOneWidget,
      );
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('transactions-search-spinner')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-w')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-g')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-search-clear')),
        findsOneWidget,
      );

      await _enterSearch(tester, 'Muller');
      expect(
        find.byKey(const ValueKey<String>('transaction-row-w')),
        findsOneWidget,
      );
      await _enterSearch(tester, 'gemuse');
      expect(
        find.byKey(const ValueKey<String>('transaction-row-w')),
        findsOneWidget,
      );
      await _enterSearch(tester, 'Lebensmittel');
      expect(
        find.byKey(const ValueKey<String>('transaction-row-w')),
        findsOneWidget,
      );
      await _enterSearch(tester, 'Giro');
      expect(
        find.byKey(const ValueKey<String>('transaction-row-w')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-g')),
        findsOneWidget,
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-search-clear')),
      );
      expect(tester.widget<TextField>(field).controller?.text, '');
      expect(
        find.byKey(const ValueKey<String>('transaction-row-w')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-g')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-search-spinner')),
        findsNothing,
      );

      await tester.enterText(field, 'gehalt');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const ValueKey<String>('transaction-row-w')),
        findsOneWidget,
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('transaction-row-w')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-g')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-search-spinner')),
        findsNothing,
      );

      await _enterSearch(tester, 'woch');
      expect(
        find.byKey(const ValueKey<String>('transaction-row-g')),
        findsNothing,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller?.text, '');
      expect(
        find.byKey(const ValueKey<String>('transaction-row-g')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-w')),
        findsOneWidget,
      );

      await _enterSearch(tester, 'a');
      expect(find.text(l10n.transactionsSearchTooShort), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('transaction-row-w')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-g')),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-search-clear')),
      );
      await _enterSearch(tester, '!?');
      expect(find.text(l10n.transactionsSearchIgnored), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('transaction-row-w')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-g')),
        findsOneWidget,
      );
    },
  );

  testWidgets('stale search responses are discarded via sequence token', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    final _SearchSequenceRepository repo = _SearchSequenceRepository(db);
    await _pumpTransactions(tester, db, transactionRepository: repo);
    expect(
      find.byKey(const ValueKey<String>('transaction-row-initial')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('transactions-search-field')),
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('transactions-search-field')),
      'alt',
    );
    await tester.pump(const Duration(milliseconds: 260));
    expect(
      find.byKey(const ValueKey<String>('transactions-search-spinner')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('transactions-search-field')),
      'neu',
    );
    await tester.pump(const Duration(milliseconds: 260));
    repo.newSearch.complete(
      const TransactionPage(
        items: <Transaction>[
          Transaction(
            id: 'fresh',
            type: TransactionType.expense,
            amountCents: 2000,
            occurredAt: '2026-12-18T11:00',
            accountId: 'a',
            title: 'Neu',
          ),
        ],
        hasMore: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('transaction-row-fresh')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('transactions-search-spinner')),
      findsNothing,
    );

    repo.oldSearch.complete(
      const TransactionPage(
        items: <Transaction>[
          Transaction(
            id: 'stale',
            type: TransactionType.expense,
            amountCents: 1000,
            occurredAt: '2026-12-18T10:00',
            accountId: 'a',
            title: 'Alt',
          ),
        ],
        hasMore: false,
      ),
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

  testWidgets(
    'no results keeps search and chips visible, opens filters and resets '
    'search and filters',
    (WidgetTester tester) async {
      await seedSearchFixture();
      await _pumpTransactions(tester, db);
      final AppLocalizations l10n = await _l10n();
      await _enterSearch(tester, 'xyz');
      expect(find.text(l10n.transactionsNoResultsTitle), findsOneWidget);
      expect(
        find.text(l10n.transactionsNoResultsForQuery('xyz')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-search-field')),
        findsOneWidget,
      );
      await _tap(tester, find.text(l10n.transactionsNoResultsAdjust));
      expect(find.text(l10n.transactionsFilterTitle), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-type-expense')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-done')),
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-type')),
        findsOneWidget,
      );
      expect(find.text(l10n.transactionsNoResultsTitle), findsOneWidget);
      expect(
        find.text(l10n.transactionsNoResultsForQueryAndFilters('xyz')),
        findsOneWidget,
      );

      await _tap(tester, find.text(l10n.transactionsNoResultsReset));
      expect(
        find.byKey(const ValueKey<String>('transactions-search-field')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('transactions-search-field')),
            )
            .controller
            ?.text,
        '',
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-type')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-w')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-g')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'filter sheet offers four single-selection dimensions, updates the list '
    'while open, and chips remove and clear filters',
    (WidgetTester tester) async {
      await seedFilterFixture();
      await _pumpTransactions(tester, db);
      final AppLocalizations l10n = await _l10n();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-button')),
      );
      expect(find.text(l10n.transactionsFilterTitle), findsOneWidget);
      expect(find.byType(TransactionFilterSheet), findsOneWidget);
      expect(
        find.text(l10n.transactionsFilterPeriod.toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.text(l10n.transactionsFilterAccount.toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.text(l10n.transactionsFilterCategory.toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.text(l10n.transactionsFilterType.toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-period-all')),
        findsOneWidget,
      );
      expect(find.text(l10n.accountsArchivedBadge), findsWidgets);

      await _tap(
        tester,
        find.byKey(
          const ValueKey<String>('transactions-filter-account-archived-acc'),
        ),
      );
      expect(find.text(l10n.transactionsFilterTitle), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-arch')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-food')),
        findsNothing,
      );
      expect(
        tester
            .widget<Text>(
              find.descendant(
                of: find.byKey(
                  const ValueKey<String>('transactions-filter-count'),
                ),
                matching: find.byType(Text),
              ),
            )
            .data,
        '1',
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-category-c2')),
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-account')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-category')),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-done')),
      );
      expect(find.byType(TransactionFilterSheet), findsNothing);

      final Finder categoryChip = find.byKey(
        const ValueKey<String>('transactions-filter-chip-category'),
      );
      expect(
        find.descendant(of: categoryChip, matching: find.text('Altkategorie')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-arch')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-food')),
        findsNothing,
      );

      await _tap(tester, categoryChip);
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-category')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-account')),
        findsOneWidget,
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-clear-filters')),
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-account')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-count')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-food')),
        findsOneWidget,
      );
    },
  );

  testWidgets('account filter matches source or target for transfers', (
    WidgetTester tester,
  ) async {
    await seedFilterFixture();
    await _pumpTransactions(tester, db);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-filter-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-filter-account-b')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-filter-done')),
    );
    expect(
      find.byKey(const ValueKey<String>('transaction-row-dec-transfer')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('transaction-row-dec-food')),
      findsNothing,
    );
  });

  testWidgets(
    'category filter covers uncategorized expenses/income excluding transfers '
    'and adjustments',
    (WidgetTester tester) async {
      await seedFilterFixture();
      await _pumpTransactions(tester, db);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-category-none')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-done')),
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-uncat')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-uncat-income')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-transfer')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-open-a')),
        findsNothing,
      );
      final Finder chip = find.byKey(
        const ValueKey<String>('transactions-filter-chip-category'),
      );
      expect(
        find.descendant(of: chip, matching: find.text('Ohne Kategorie')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'type and period filters combine with AND and validate custom range',
    (WidgetTester tester) async {
      await seedFilterFixture();
      await _pumpTransactions(tester, db);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-type-expense')),
      );
      await _tap(
        tester,
        find.byKey(
          const ValueKey<String>('transactions-filter-period-this-month'),
        ),
      );
      expect(find.byType(TransactionFilterSheet), findsOneWidget);
      final Finder periodChip = find.byKey(
        const ValueKey<String>('transactions-filter-chip-period'),
      );
      expect(
        find.descendant(of: periodChip, matching: find.text('Dezember 2026')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-food')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-transfer')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-nov-food')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-open-a')),
        findsNothing,
      );

      await _tap(
        tester,
        find.byKey(
          const ValueKey<String>('transactions-filter-period-last-month'),
        ),
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-nov-food')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-food')),
        findsNothing,
      );
      expect(
        find.descendant(of: periodChip, matching: find.text('November 2026')),
        findsOneWidget,
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-period-custom')),
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-from')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-to')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: periodChip, matching: find.text('November 2026')),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-from')),
      );
      final DatePickerDialog dialog = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(dialog.lastDate, DateTime(2026, 12, 18));
      expect(dialog.initialDate, DateTime(2026, 11, 1));
      await tester.tap(
        find
            .descendant(
              of: find.byType(CalendarDatePicker),
              matching: find.text('30'),
            )
            .last,
      );
      await tester.pumpAndSettle();
      final BuildContext dialogContext = tester.element(
        find.byType(DatePickerDialog),
      );
      await tester.tap(
        find.text(MaterialLocalizations.of(dialogContext).okButtonLabel).last,
      );
      await tester.pumpAndSettle();
      await _pickDay(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-to')),
        1,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-period-error')),
        findsOneWidget,
      );
      expect(
        find.text((await _l10n()).transactionsFilterFromAfterTo),
        findsOneWidget,
      );
      await _pickDay(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-from')),
        1,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-period-error')),
        findsNothing,
      );
      await _pickDay(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-to')),
        30,
      );
      expect(
        find.descendant(of: periodChip, matching: find.text('November 2026')),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-done')),
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-nov-food')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-food')),
        findsNothing,
      );
    },
  );

  testWidgets('clear filters keeps the search term', (
    WidgetTester tester,
  ) async {
    await seedFilterFixture();
    await _pumpTransactions(tester, db);
    final AppLocalizations l10n = await _l10n();
    await _enterSearch(tester, 'Sparen');
    expect(
      find.byKey(const ValueKey<String>('transaction-row-dec-transfer')),
      findsOneWidget,
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-filter-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-filter-type-expense')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-filter-done')),
    );
    expect(find.text(l10n.transactionsNoResultsTitle), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('transactions-filter-chip-type')),
      findsOneWidget,
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-clear-filters')),
    );
    expect(
      find.byKey(const ValueKey<String>('transactions-filter-chip-type')),
      findsNothing,
    );
    final Finder field = find.byKey(
      const ValueKey<String>('transactions-search-field'),
    );
    expect(tester.widget<TextField>(field).controller?.text, 'Sparen');
    expect(
      find.byKey(const ValueKey<String>('transaction-row-dec-transfer')),
      findsOneWidget,
    );
  });

  testWidgets(
    'filter and search changes reset cursor, page and scroll and discard stale '
    'responses',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      for (int i = 0; i < 55; i++) {
        final DateTime date = DateTime(
          2026,
          12,
          18,
        ).subtract(Duration(days: i));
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
      final _RecordingTransactionRepository repo =
          _RecordingTransactionRepository(db);
      await _pumpTransactions(tester, db, transactionRepository: repo);
      final Finder scrollView = find.byKey(
        const ValueKey<String>('transactions-list-scroll'),
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('transactions-footer')),
        500,
        scrollable: find.descendant(
          of: scrollView,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        repo.cursors.where((TransactionCursor? c) => c != null),
        isNotEmpty,
      );
      expect(
        tester.widget<CustomScrollView>(scrollView).controller!.offset,
        greaterThan(0),
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-type-expense')),
      );
      expect(find.byType(TransactionFilterSheet), findsOneWidget);
      expect(repo.cursors.last, isNull);
      expect(repo.filters.last?.type, TransactionType.expense);
      expect(tester.widget<CustomScrollView>(scrollView).controller!.offset, 0);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-done')),
      );

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('transactions-footer')),
        500,
        scrollable: find.descendant(
          of: scrollView,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      final int callsBeforeSearch = repo.cursors.length;
      await _enterSearch(tester, 'Buchung 54');
      expect(repo.cursors.length, greaterThan(callsBeforeSearch));
      expect(repo.cursors.last, isNull);
      expect(repo.searches.last, 'Buchung 54');
      expect(tester.widget<CustomScrollView>(scrollView).controller!.offset, 0);
    },
  );

  testWidgets('list load error keeps search and filter controls visible', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    final _FailingTransactionRepository repo = _FailingTransactionRepository(
      db,
    );
    await _pumpTransactions(tester, db, transactionRepository: repo);
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.transactionsLoadError), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('transactions-search-field')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('transactions-filter-button')),
      findsOneWidget,
    );
    repo.fail = false;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.text(l10n.transactionsLoadError), findsNothing);
    expect(find.text(l10n.transactionsEmptyTitle), findsOneWidget);
  });

  testWidgets(
    'typed drill-down route filters by category/month, uncategorized, and all '
    'with removable chips',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addAccount(id: 'b', name: 'Kasse', sortOrder: 1);
      await fx.addCategory(id: 'c1', name: 'Lebensmittel');
      await fx.addTransaction(
        id: 'dec-food',
        accountId: 'a',
        categoryId: 'c1',
        amountCents: 2000,
        occurredAt: '2026-12-10T10:00',
        title: 'Bäckerei',
      );
      await fx.addTransaction(
        id: 'nov-food',
        accountId: 'a',
        categoryId: 'c1',
        amountCents: 1500,
        occurredAt: '2026-11-15T10:00',
        title: 'November Einkauf',
      );
      await fx.addTransaction(
        id: 'dec-uncat',
        accountId: 'a',
        amountCents: 500,
        occurredAt: '2026-12-12T10:00',
        title: 'Kaffee',
      );
      await fx.addTransaction(
        id: 'dec-transfer',
        type: TransactionType.transfer,
        accountId: 'a',
        targetAccountId: 'b',
        amountCents: 10000,
        occurredAt: '2026-12-18T10:00',
        title: 'Sparen',
      );

      final TransactionsRoute categoryRoute = TransactionsRoute.categoryMonth(
        categoryId: 'c1',
        month: DateTime(2026, 12),
      );
      expect(
        transactionDrilldownFilter(
          categoryId: categoryRoute.categoryId,
          month: categoryRoute.month,
        ),
        TransactionListFilter(
          period: TransactionPeriod.fullMonth(DateTime(2026, 12)),
          categoryId: 'c1',
        ),
      );
      final GoRouter router = await pumpRouterApp(
        tester,
        db,
        initialLocation: categoryRoute.location,
      );
      await tester.pumpAndSettle();
      final Finder periodChip = find.byKey(
        const ValueKey<String>('transactions-filter-chip-period'),
      );
      final Finder categoryChip = find.byKey(
        const ValueKey<String>('transactions-filter-chip-category'),
      );
      expect(
        find.descendant(of: periodChip, matching: find.text('Dezember 2026')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: categoryChip, matching: find.text('Lebensmittel')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-food')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-nov-food')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-uncat')),
        findsNothing,
      );

      await _tap(tester, categoryChip);
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-category')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-uncat')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-transfer')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-nov-food')),
        findsNothing,
      );

      router.go(
        TransactionsRoute.uncategorizedMonth(month: DateTime(2026, 12))
            .location,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(
            const ValueKey<String>('transactions-filter-chip-category'),
          ),
          matching: find.text('Ohne Kategorie'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-uncat')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-food')),
        findsNothing,
      );

      router.go(TransactionsRoute.all().location);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-period')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-category')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-dec-food')),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('transaction-row-nov-food')),
        300,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey<String>('transactions-list-scroll')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('transaction-row-nov-food')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    're-entering the all drill-down resets filters kept alive by the shell',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        id: 'e1',
        accountId: 'a',
        amountCents: 1000,
        occurredAt: '2026-12-10T10:00',
        title: 'Ausgabe',
      );
      await fx.addTransaction(
        id: 'i1',
        type: TransactionType.income,
        accountId: 'a',
        amountCents: 2000,
        occurredAt: '2026-12-11T10:00',
        title: 'Einnahme',
      );
      final GoRouter router = await pumpRouterApp(
        tester,
        db,
        initialLocation: '/transactions',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-type-expense')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-done')),
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-type')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-i1')),
        findsNothing,
      );

      router.go('/start');
      await tester.pumpAndSettle();
      router.go(TransactionsRoute.all().location);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-type')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-e1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-i1')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'invalid custom range is not applied by later dimension changes',
    (WidgetTester tester) async {
      await seedFilterFixture();
      await _pumpTransactions(tester, db);
      final AppLocalizations l10n = await _l10n();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-period-custom')),
      );
      await _pickDay(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-from')),
        30,
      );
      await _pickDay(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-to')),
        1,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-period-error')),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-type-expense')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-filter-done')),
      );
      expect(
        find.descendant(
          of: find.byKey(
            const ValueKey<String>('transactions-filter-chip-period'),
          ),
          matching: find.text('30.11.2026'),
        ),
        findsOneWidget,
      );
      expect(find.text(l10n.transactionsFilterFromAfterTo), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-type')),
        findsOneWidget,
      );
    },
  );

  testWidgets('stale filter responses are discarded via sequence token', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    final _FilterSequenceRepository repo = _FilterSequenceRepository(db);
    await _pumpTransactions(tester, db, transactionRepository: repo);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-filter-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-filter-type-expense')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-filter-type-income')),
    );
    repo.newFilter.complete(
      const TransactionPage(
        items: <Transaction>[
          Transaction(
            id: 'fresh',
            type: TransactionType.income,
            amountCents: 2000,
            occurredAt: '2026-12-18T11:00',
            accountId: 'a',
            title: 'Neu',
          ),
        ],
        hasMore: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('transaction-row-fresh')),
      findsOneWidget,
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-filter-done')),
    );
    repo.oldFilter.complete(
      const TransactionPage(
        items: <Transaction>[
          Transaction(
            id: 'stale',
            type: TransactionType.expense,
            amountCents: 1000,
            occurredAt: '2026-12-18T10:00',
            accountId: 'a',
            title: 'Alt',
          ),
        ],
        hasMore: false,
      ),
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

  testWidgets('load-more does not race with an in-flight filter reload', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    final _LoadMoreRaceRepository repo = _LoadMoreRaceRepository(db);
    await _pumpTransactions(tester, db, transactionRepository: repo);
    expect(
      find.byKey(const ValueKey<String>('transaction-row-initial')),
      findsOneWidget,
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-filter-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-filter-type-expense')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('transactions-filter-done')),
    );
    expect(repo.wrongCursorCalls, 0);
    await tester.tap(
      find.byKey(const ValueKey<String>('transactions-load-more-button')),
    );
    await tester.pump();
    expect(repo.wrongCursorCalls, 0);

    repo.filterReload.complete(
      const TransactionPage(
        items: <Transaction>[
          Transaction(
            id: 'fresh',
            type: TransactionType.expense,
            amountCents: 3000,
            occurredAt: '2026-12-18T12:00',
            accountId: 'a',
            title: 'Neu',
          ),
        ],
        hasMore: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(repo.wrongCursorCalls, 0);
    expect(
      find.byKey(const ValueKey<String>('transaction-row-fresh')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('transaction-row-initial')),
      findsNothing,
    );
  });

  testWidgets('detail drill-down helper retries a failed load inline', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    await fx.addTransaction(
      id: 'e1',
      accountId: 'a',
      amountCents: 1200,
      occurredAt: '2026-12-10T10:00',
      title: 'Große Ausgabe',
    );
    final _GetByIdFailRepository repo = _GetByIdFailRepository(db);
    await pumpTestApp(
      tester,
      Consumer(
        builder: (BuildContext context, WidgetRef ref, Widget? child) {
          return Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey<String>('open-detail'),
                onPressed: () => openTransactionDetailById(
                  context: context,
                  ref: ref,
                  transactionId: 'e1',
                  clock: _fixedNow,
                ),
                child: const Text('Öffnen'),
              ),
            ),
          );
        },
      ),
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
    await _tap(tester, find.byKey(const ValueKey<String>('open-detail')));
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.transactionsDetailLoadError), findsOneWidget);
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.text(l10n.transactionsDetailTitle), findsOneWidget);
    expect(find.text('Große Ausgabe'), findsWidgets);
  });

  testWidgets('detail drill-down helper shows a not-found state', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    final DriftTransactionRepository repo = DriftTransactionRepository(db);
    await pumpTestApp(
      tester,
      Consumer(
        builder: (BuildContext context, WidgetRef ref, Widget? child) {
          return Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey<String>('open-missing'),
                onPressed: () => openTransactionDetailById(
                  context: context,
                  ref: ref,
                  transactionId: 'missing',
                  clock: _fixedNow,
                ),
                child: const Text('Öffnen'),
              ),
            ),
          );
        },
      ),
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
    await _tap(tester, find.byKey(const ValueKey<String>('open-missing')));
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.notFoundTitle), findsOneWidget);
    expect(find.text(l10n.errorNotFound), findsOneWidget);
    await _tap(tester, find.text(l10n.actionClose));
    expect(find.text(l10n.notFoundTitle), findsNothing);
  });

  testWidgets('detail drill-down helper loads and opens a transaction by id', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    await fx.addTransaction(
      id: 'e1',
      accountId: 'a',
      amountCents: 1200,
      occurredAt: '2026-12-10T10:00',
      title: 'Große Ausgabe',
    );
    final DriftTransactionRepository repo = DriftTransactionRepository(db);
    await pumpTestApp(
      tester,
      Consumer(
        builder: (BuildContext context, WidgetRef ref, Widget? child) {
          return Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey<String>('open-detail'),
                onPressed: () => openTransactionDetailById(
                  context: context,
                  ref: ref,
                  transactionId: 'e1',
                  clock: _fixedNow,
                ),
                child: const Text('Öffnen'),
              ),
            ),
          );
        },
      ),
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
    await _tap(tester, find.byKey(const ValueKey<String>('open-detail')));
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.transactionsDetailTitle), findsOneWidget);
    expect(find.text('Große Ausgabe'), findsWidgets);
  });
}
