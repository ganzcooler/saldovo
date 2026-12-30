import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/transaction_repository_provider.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';

part 'transactions_controller.freezed.dart';
part 'transactions_controller.g.dart';

@freezed
abstract class TransactionsState with _$TransactionsState {
  const factory TransactionsState({
    @Default(TransactionListFilter()) TransactionListFilter filter,
    @Default('') String searchText,
    @Default('') String appliedSearch,
    @Default(false) bool searchDebouncing,
    @Default(false) bool searchLoading,
    @Default(<Transaction>[]) List<Transaction> items,
    @Default(<String, Map<String, int>>{})
    Map<String, Map<String, int>> balancesByTransaction,
    TransactionCursor? cursor,
    @Default(false) bool hasMore,
    @Default(0) int pagesLoaded,
    @Default(true) bool loadingInitial,
    @Default(false) bool loadingMore,
    @Default(false) bool reloading,
    Object? listError,
    Object? loadMoreError,
  }) = _TransactionsState;
}

@Riverpod(keepAlive: false)
class TransactionsController extends _$TransactionsController {
  static const int pageSize = 50;
  static const Duration searchDebounce = Duration(milliseconds: 250);

  int _generation = 0;
  Set<String> _seenIds = <String>{};
  Timer? _searchTimer;

  @override
  TransactionsState build() {
    ref.onDispose(() {
      _searchTimer?.cancel();
      _searchTimer = null;
    });
    return const TransactionsState();
  }

  Future<void> initialize({
    TransactionListFilter? initialFilter,
    required DateTime now,
  }) {
    if (!ref.mounted) {
      return Future<void>.value();
    }
    state = state.copyWith(
      filter: initialFilter ?? const TransactionListFilter(),
    );
    return reload(showSkeleton: true, now: now);
  }

  Future<void> reload({
    required DateTime now,
    bool showSkeleton = false,
    bool preserveLoaded = false,
  }) async {
    if (!ref.mounted) {
      return;
    }
    final int generation = ++_generation;
    final int targetPages = preserveLoaded
        ? (state.pagesLoaded > 0 ? state.pagesLoaded : 1)
        : 1;
    state = state.copyWith(
      loadingInitial: showSkeleton ? true : state.loadingInitial,
      listError: null,
      loadMoreError: null,
      loadingMore: false,
      reloading: true,
    );
    try {
      final TransactionRepository repository = ref.read(
        transactionRepositoryProvider,
      );
      final TransactionListFilter queryFilter = state.filter.resolve(now);
      final String? querySearch = state.appliedSearch.isEmpty
          ? null
          : state.appliedSearch;
      final List<Transaction> collected = <Transaction>[];
      TransactionCursor? cursor;
      bool hasMore = false;
      int pages = 0;
      while (pages < targetPages) {
        final TransactionPage page = await repository.listPage(
          cursor: cursor,
          filter: queryFilter,
          search: querySearch,
          limit: pageSize,
        );
        if (!ref.mounted || generation != _generation) {
          return;
        }
        if (page.items.isEmpty) {
          hasMore = page.hasMore;
          cursor = page.nextCursor;
          break;
        }
        collected.addAll(page.items);
        pages++;
        hasMore = page.hasMore;
        cursor = page.nextCursor;
        if (!hasMore || cursor == null) {
          break;
        }
      }
      if (!ref.mounted || generation != _generation) {
        return;
      }
      final List<String> ids = collected
          .map((Transaction transaction) => transaction.id)
          .toList(growable: false);
      final List<RunningBalance> balances = await repository
          .runningBalancesForPage(ids, accountFilter: queryFilter.accountId);
      if (!ref.mounted || generation != _generation) {
        return;
      }
      _seenIds = ids.toSet();
      state = state.copyWith(
        items: collected,
        balancesByTransaction: _balancesMap(balances),
        hasMore: hasMore,
        cursor: cursor,
        pagesLoaded: pages,
        loadingInitial: false,
        loadingMore: false,
        reloading: false,
        loadMoreError: null,
        searchLoading: false,
      );
    } on Exception catch (error) {
      if (!ref.mounted || generation != _generation) {
        return;
      }
      state = state.copyWith(
        loadingInitial: false,
        loadingMore: false,
        reloading: false,
        listError: error,
        searchLoading: false,
      );
    } finally {
      if (ref.mounted &&
          generation == _generation &&
          (state.loadingInitial ||
              state.loadingMore ||
              state.reloading ||
              state.searchLoading)) {
        state = state.copyWith(
          loadingInitial: false,
          loadingMore: false,
          reloading: false,
          searchLoading: false,
        );
      }
    }
  }

  Future<void> loadMore({required DateTime now}) async {
    if (!ref.mounted) {
      return;
    }
    if (state.loadingMore ||
        state.reloading ||
        !state.hasMore ||
        state.cursor == null ||
        state.loadingInitial) {
      return;
    }
    final int generation = _generation;
    state = state.copyWith(loadingMore: true, loadMoreError: null);
    try {
      final TransactionRepository repository = ref.read(
        transactionRepositoryProvider,
      );
      final TransactionListFilter queryFilter = state.filter.resolve(now);
      final TransactionPage page = await repository.listPage(
        cursor: state.cursor,
        filter: queryFilter,
        search: state.appliedSearch.isEmpty ? null : state.appliedSearch,
        limit: pageSize,
      );
      if (!ref.mounted || generation != _generation) {
        return;
      }
      final List<String> ids = page.items
          .map((Transaction transaction) => transaction.id)
          .toList(growable: false);
      final List<RunningBalance> balances = await repository
          .runningBalancesForPage(ids, accountFilter: queryFilter.accountId);
      if (!ref.mounted || generation != _generation) {
        return;
      }
      final List<Transaction> fresh = <Transaction>[
        for (final Transaction transaction in page.items)
          if (!_seenIds.contains(transaction.id)) transaction,
      ];
      _seenIds.addAll(fresh.map((Transaction transaction) => transaction.id));
      state = state.copyWith(
        items: <Transaction>[...state.items, ...fresh],
        balancesByTransaction: _mergeBalances(
          state.balancesByTransaction,
          balances,
        ),
        hasMore: page.hasMore,
        cursor: page.nextCursor,
        pagesLoaded: state.pagesLoaded + (page.items.isNotEmpty ? 1 : 0),
        loadingMore: false,
        loadMoreError: null,
      );
    } on Exception catch (error) {
      if (!ref.mounted || generation != _generation) {
        return;
      }
      state = state.copyWith(loadingMore: false, loadMoreError: error);
    } finally {
      if (ref.mounted && generation == _generation && state.loadingMore) {
        state = state.copyWith(loadingMore: false);
      }
    }
  }

  void setFilter(TransactionListFilter next, {required DateTime now}) {
    if (!ref.mounted || next == state.filter) {
      return;
    }
    state = state.copyWith(filter: next, listError: null, loadMoreError: null);
    unawaited(reload(showSkeleton: false, now: now));
  }

  void searchChanged(String value, {required DateTime now}) {
    if (!ref.mounted) {
      return;
    }
    _cancelSearchDebounce();
    state = state.copyWith(
      searchText: value,
      searchDebouncing: value.trim().isNotEmpty,
    );
    _searchTimer = Timer(
      searchDebounce,
      () => unawaited(_applySearchNow(value, now)),
    );
  }

  Future<void> submitSearch(String value, {required DateTime now}) async {
    if (!ref.mounted) {
      return;
    }
    _cancelSearchDebounce();
    state = state.copyWith(searchText: value, searchDebouncing: false);
    await _applySearchNow(value, now);
  }

  Future<void> clearSearch({required DateTime now}) async {
    if (!ref.mounted) {
      return;
    }
    _cancelSearchDebounce();
    final bool changed = state.appliedSearch.isNotEmpty;
    state = state.copyWith(
      searchText: '',
      appliedSearch: '',
      searchDebouncing: false,
      searchLoading: false,
    );
    if (changed) {
      await reload(showSkeleton: false, now: now);
    }
  }

  Future<void> resetSearchAndFilters({required DateTime now}) async {
    if (!ref.mounted) {
      return;
    }
    _cancelSearchDebounce();
    state = state.copyWith(
      searchText: '',
      appliedSearch: '',
      searchDebouncing: false,
      searchLoading: false,
      filter: const TransactionListFilter(),
      listError: null,
      loadMoreError: null,
    );
    await reload(showSkeleton: false, now: now);
  }

  Future<void> resetForFilterChange(
    TransactionListFilter next, {
    required DateTime now,
  }) async {
    if (!ref.mounted) {
      return;
    }
    _cancelSearchDebounce();
    state = state.copyWith(
      searchText: '',
      appliedSearch: '',
      searchDebouncing: false,
      searchLoading: false,
      filter: next,
      listError: null,
      loadMoreError: null,
    );
    await reload(showSkeleton: false, now: now);
  }

  void removeLocal(String transactionId) {
    if (!ref.mounted) {
      return;
    }
    _seenIds.remove(transactionId);
    final Map<String, Map<String, int>> balances =
        Map<String, Map<String, int>>.of(state.balancesByTransaction)
          ..remove(transactionId);
    state = state.copyWith(
      items: state.items
          .where((Transaction item) => item.id != transactionId)
          .toList(growable: false),
      balancesByTransaction: balances,
    );
  }

  Future<void> _applySearchNow(String value, DateTime now) async {
    _cancelSearchDebounce();
    if (!ref.mounted) {
      return;
    }
    final bool changed = value != state.appliedSearch;
    if (!changed) {
      state = state.copyWith(searchDebouncing: false);
      return;
    }
    state = state.copyWith(
      appliedSearch: value,
      searchDebouncing: false,
      searchLoading: true,
    );
    await reload(showSkeleton: false, now: now);
  }

  void _cancelSearchDebounce() {
    _searchTimer?.cancel();
    _searchTimer = null;
  }

  static Map<String, Map<String, int>> _balancesMap(
    List<RunningBalance> balances,
  ) {
    final Map<String, Map<String, int>> byTransaction =
        <String, Map<String, int>>{};
    for (final RunningBalance balance in balances) {
      final Map<String, int> accountBalances =
          byTransaction[balance.transactionId] ?? <String, int>{};
      accountBalances[balance.accountId] = balance.balanceCents;
      byTransaction[balance.transactionId] = accountBalances;
    }
    return byTransaction;
  }

  static Map<String, Map<String, int>> _mergeBalances(
    Map<String, Map<String, int>> existing,
    List<RunningBalance> balances,
  ) {
    final Map<String, Map<String, int>> merged = <String, Map<String, int>>{
      for (final MapEntry<String, Map<String, int>> entry in existing.entries)
        entry.key: Map<String, int>.of(entry.value),
    };
    for (final RunningBalance balance in balances) {
      final Map<String, int> accountBalances =
          merged[balance.transactionId] ?? <String, int>{};
      accountBalances[balance.accountId] = balance.balanceCents;
      merged[balance.transactionId] = accountBalances;
    }
    return merged;
  }
}
