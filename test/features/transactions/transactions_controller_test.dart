import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/data/transaction_repository_provider.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';
import 'package:saldovo/features/transactions/presentation/transactions_controller.dart';

import '../../helpers/database_fixture.dart';

DateTime _fixedNow() => DateTime(2026, 12, 18, 12);

class _FailOnceRepository extends DriftTransactionRepository {
  _FailOnceRepository(super.db);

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

class _ErrorRepository extends DriftTransactionRepository {
  _ErrorRepository(super.db);

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) {
    return Future<TransactionPage>.error(StateError('programming error'));
  }
}

class _LoadMoreErrorRepository extends DriftTransactionRepository {
  _LoadMoreErrorRepository(super.db);

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) {
    if (cursor != null) {
      return Future<TransactionPage>.error(StateError('programming error'));
    }
    return super.listPage(
      cursor: cursor,
      limit: limit,
      filter: filter,
      search: search,
    );
  }
}

class _DelayedPageRepository extends DriftTransactionRepository {
  _DelayedPageRepository(super.db);

  final Completer<TransactionPage> page = Completer<TransactionPage>();
  int listPageCalls = 0;
  int balanceCalls = 0;

  @override
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  }) {
    listPageCalls++;
    return page.future;
  }

  @override
  Future<List<RunningBalance>> runningBalancesForPage(
    List<String> transactionIds, {
    String? accountFilter,
  }) {
    balanceCalls++;
    return Future<List<RunningBalance>>.value(const <RunningBalance>[]);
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

  ProviderContainer createContainer(TransactionRepository repo) {
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        transactionRepositoryProvider.overrideWithValue(repo),
      ],
    );
    container.listen(transactionsControllerProvider, (_, _) {});
    addTearDown(container.dispose);
    return container;
  }

  test('initialize loads page 1 and loadMore appends remaining rows', () async {
    await fx.addAccount(id: 'a', name: 'Giro');
    for (int i = 0; i < 60; i++) {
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
    final ProviderContainer container = createContainer(
      DriftTransactionRepository(db),
    );
    final TransactionsController controller = container.read(
      transactionsControllerProvider.notifier,
    );

    await controller.initialize(now: _fixedNow());

    TransactionsState state = container.read(transactionsControllerProvider);
    expect(state.items, hasLength(50));
    expect(state.hasMore, isTrue);
    expect(state.pagesLoaded, 1);
    expect(state.loadingInitial, isFalse);
    expect(state.balancesByTransaction, isNotEmpty);
    expect(state.balancesByTransaction.keys, contains(state.items.first.id));

    await controller.loadMore(now: _fixedNow());

    state = container.read(transactionsControllerProvider);
    expect(state.items, hasLength(60));
    expect(state.hasMore, isFalse);
    expect(state.pagesLoaded, 2);
  });

  test('submitSearch filters, clearSearch restores and filter changes update '
      'filter', () async {
    await fx.addAccount(id: 'a', name: 'Giro');
    await fx.addTransaction(
      id: 'food',
      accountId: 'a',
      amountCents: 1500,
      occurredAt: '2026-12-10T10:00',
      title: 'Wocheneinkauf',
    );
    await fx.addTransaction(
      id: 'salary',
      type: TransactionType.income,
      accountId: 'a',
      amountCents: 5000,
      occurredAt: '2026-12-18T09:00',
      title: 'Gehalt',
    );
    await fx.addTransaction(
      id: 'coffee',
      accountId: 'a',
      amountCents: 500,
      occurredAt: '2026-12-17T10:00',
      title: 'Kaffee',
    );
    final ProviderContainer container = createContainer(
      DriftTransactionRepository(db),
    );
    final TransactionsController controller = container.read(
      transactionsControllerProvider.notifier,
    );

    await controller.initialize(now: _fixedNow());
    expect(container.read(transactionsControllerProvider).items, hasLength(3));

    await controller.submitSearch('Wocheneinkauf', now: _fixedNow());

    TransactionsState state = container.read(transactionsControllerProvider);
    expect(
      state.items.map((Transaction transaction) => transaction.id),
      <String>['food'],
    );
    expect(state.searchText, 'Wocheneinkauf');
    expect(state.appliedSearch, 'Wocheneinkauf');
    expect(state.searchDebouncing, isFalse);
    expect(state.searchLoading, isFalse);

    await controller.clearSearch(now: _fixedNow());

    state = container.read(transactionsControllerProvider);
    expect(state.appliedSearch, '');
    expect(state.searchText, '');
    expect(state.items, hasLength(3));

    controller.setFilter(
      const TransactionListFilter(type: TransactionType.expense),
      now: _fixedNow(),
    );
    await Future<void>.delayed(Duration.zero);

    state = container.read(transactionsControllerProvider);
    expect(state.filter.type, TransactionType.expense);
    expect(state.appliedSearch, '');
    expect(
      state.items.map((Transaction transaction) => transaction.id),
      <String>['coffee', 'food'],
    );

    await controller.submitSearch('Kaffee', now: _fixedNow());
    expect(
      container.read(transactionsControllerProvider).appliedSearch,
      'Kaffee',
    );

    await controller.resetForFilterChange(
      const TransactionListFilter(type: TransactionType.income),
      now: _fixedNow(),
    );

    state = container.read(transactionsControllerProvider);
    expect(state.filter.type, TransactionType.income);
    expect(state.searchText, '');
    expect(state.appliedSearch, '');
    expect(state.searchDebouncing, isFalse);
    expect(state.searchLoading, isFalse);
    expect(
      state.items.map((Transaction transaction) => transaction.id),
      <String>['salary'],
    );
  });

  test('list failure stores listError and reload clears it', () async {
    await fx.addAccount(id: 'a', name: 'Giro');
    await fx.addTransaction(
      id: 'tx',
      accountId: 'a',
      amountCents: 1000,
      occurredAt: '2026-12-18T10:00',
      title: 'Buchung',
    );
    final _FailOnceRepository repo = _FailOnceRepository(db);
    final ProviderContainer container = createContainer(repo);
    final TransactionsController controller = container.read(
      transactionsControllerProvider.notifier,
    );

    await controller.initialize(now: _fixedNow());

    TransactionsState state = container.read(transactionsControllerProvider);
    expect(state.listError, isA<StorageFailure>());
    expect(state.loadingInitial, isFalse);
    expect(state.reloading, isFalse);

    repo.fail = false;
    await controller.reload(now: _fixedNow());

    state = container.read(transactionsControllerProvider);
    expect(state.listError, isNull);
    expect(state.items, hasLength(1));
    expect(state.loadingInitial, isFalse);
  });

  test('programming errors propagate instead of becoming listError', () async {
    final ProviderContainer container = createContainer(_ErrorRepository(db));
    final TransactionsController controller = container.read(
      transactionsControllerProvider.notifier,
    );

    await expectLater(
      controller.initialize(now: _fixedNow()),
      throwsA(isA<StateError>()),
    );

    TransactionsState state = container.read(transactionsControllerProvider);
    expect(state.listError, isNull);
    expect(state.loadingInitial, isFalse);
    expect(state.loadingMore, isFalse);
    expect(state.reloading, isFalse);
    expect(state.searchLoading, isFalse);

    await expectLater(
      controller.submitSearch('query', now: _fixedNow()),
      throwsA(isA<StateError>()),
    );
    state = container.read(transactionsControllerProvider);
    expect(state.searchLoading, isFalse);
    expect(state.loadingInitial, isFalse);
    expect(state.reloading, isFalse);
  });

  test(
    'loadMore programming error propagates and clears loadingMore',
    () async {
      await fx.addAccount(id: 'a', name: 'Giro');
      for (int i = 0; i < 60; i++) {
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
      final ProviderContainer container = createContainer(
        _LoadMoreErrorRepository(db),
      );
      final TransactionsController controller = container.read(
        transactionsControllerProvider.notifier,
      );
      await controller.initialize(now: _fixedNow());
      expect(container.read(transactionsControllerProvider).hasMore, isTrue);

      await expectLater(
        controller.loadMore(now: _fixedNow()),
        throwsA(isA<StateError>()),
      );

      final TransactionsState state = container.read(
        transactionsControllerProvider,
      );
      expect(state.loadingMore, isFalse);
      expect(state.loadMoreError, isNull);
      expect(state.reloading, isFalse);
    },
  );

  test('disposing the container while a page is pending completes without '
      'mutating state', () async {
    final _DelayedPageRepository repo = _DelayedPageRepository(db);
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        transactionRepositoryProvider.overrideWithValue(repo),
      ],
    );
    final List<TransactionsState> states = <TransactionsState>[];
    container.listen(transactionsControllerProvider, (
      _,
      TransactionsState next,
    ) {
      states.add(next);
    });
    final TransactionsController controller = container.read(
      transactionsControllerProvider.notifier,
    );

    final Future<void> pending = controller.initialize(now: _fixedNow());
    await Future<void>.delayed(Duration.zero);
    expect(repo.listPageCalls, 1);
    final int statesBeforeDispose = states.length;

    container.dispose();
    repo.page.complete(
      const TransactionPage(items: <Transaction>[], hasMore: false),
    );
    await expectLater(pending, completes);

    expect(states, hasLength(statesBeforeDispose));
    expect(repo.balanceCalls, 0);
  });
}
