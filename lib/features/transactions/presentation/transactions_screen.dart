import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/router.dart';
import '../../../core/router/shell_tab.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/time/app_clock.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_queries.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_queries.dart';
import '../domain/fts_query.dart';
import '../data/transaction_repository_provider.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import 'ledger_refresh.dart';
import 'transaction_actions.dart';
import 'transaction_filter_sheet.dart';
import 'transaction_list_header.dart';
import 'transaction_list_row.dart';
import 'transactions_controller.dart';
import 'transactions_revision.dart';

/// Transactions tab: account-statement ledger with running balances and
/// keyset pagination.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({
    super.key,
    this.clock,
    this.initialFilter,
    this.requestId,
  });

  /// Optional clock override for widget tests; defaults to [appClockProvider].
  final DateTime Function()? clock;
  final TransactionListFilter? initialFilter;

  /// Changes when a drill-down navigation re-enters the screen with a new
  /// typed target, even if the target filter itself is null ("Alle").
  final String? requestId;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  DateTime Function() get _clock => widget.clock ?? ref.read(appClockProvider);

  TransactionsController get _controller =>
      ref.read(transactionsControllerProvider.notifier);

  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  bool _focusAfterMutation = false;
  String? _focusAfterMutationId;
  Object? _actionError;
  Future<void> Function()? _retryAction;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _listFocusNode = FocusNode(debugLabel: 'transactions-list');
  final Map<String, FocusNode> _rowFocusNodes = <String, FocusNode>{};

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode(debugLabel: 'transactions-search');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(
        _controller.initialize(
          initialFilter: widget.initialFilter,
          now: _clock(),
        ),
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    _listFocusNode.dispose();
    for (final FocusNode node in _rowFocusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  FocusNode _rowFocusNode(String id) {
    return _rowFocusNodes.putIfAbsent(
      id,
      () => FocusNode(debugLabel: 'transaction-$id'),
    );
  }

  @override
  void didUpdateWidget(covariant TransactionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final TransactionListFilter oldFilter =
        oldWidget.initialFilter ?? const TransactionListFilter();
    final TransactionListFilter newFilter =
        widget.initialFilter ?? const TransactionListFilter();
    if (oldFilter != newFilter || oldWidget.requestId != widget.requestId) {
      _searchController.clear();
      _focusAfterMutation = false;
      _focusAfterMutationId = null;
      _scrollToTop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        unawaited(_controller.resetForFilterChange(newFilter, now: _clock()));
      });
    }
  }

  void _prepareDeleteFocus(String deletedId) {
    _focusAfterMutation = true;
    final List<Transaction> items = ref
        .read(transactionsControllerProvider)
        .items;
    final int index = items.indexWhere(
      (Transaction transaction) => transaction.id == deletedId,
    );
    _focusAfterMutationId = index < 0
        ? null
        : index + 1 < items.length
        ? items[index + 1].id
        : index > 0
        ? items[index - 1].id
        : null;
  }

  void _restorePendingFocus() {
    if (!_focusAfterMutation) {
      return;
    }
    _focusAfterMutation = false;
    final String? id = _focusAfterMutationId;
    _focusAfterMutationId = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final FocusNode? successor = id == null ? null : _rowFocusNodes[id];
      if (successor != null && successor.context != null) {
        successor.requestFocus();
      } else {
        _listFocusNode.requestFocus();
      }
    });
  }

  void _pruneFocusNodes(Iterable<Transaction> items) {
    final Set<String> seenIds = items
        .map((Transaction transaction) => transaction.id)
        .toSet();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final List<String> stale = _rowFocusNodes.keys
          .where((String id) => !seenIds.contains(id))
          .toList(growable: false);
      for (final String id in stale) {
        final FocusNode? node = _rowFocusNodes.remove(id);
        node?.dispose();
      }
    });
  }

  void _setFilter(TransactionListFilter next) {
    if (!mounted || next == ref.read(transactionsControllerProvider).filter) {
      return;
    }
    _scrollToTop();
    _controller.setFilter(next, now: _clock());
  }

  void _handleSearchChanged(String value) {
    _controller.searchChanged(value, now: _clock());
  }

  void _handleSearchSubmitted(String value) {
    unawaited(_controller.submitSearch(value, now: _clock()));
  }

  void _clearSearch() {
    final bool changed = ref
        .read(transactionsControllerProvider)
        .appliedSearch
        .isNotEmpty;
    _searchController.clear();
    if (changed) {
      _scrollToTop();
    }
    unawaited(_controller.clearSearch(now: _clock()));
  }

  Future<void> _resetSearchAndFilters() async {
    _searchController.clear();
    _scrollToTop();
    await _controller.resetSearchAndFilters(now: _clock());
  }

  Future<void> _openFilters() async {
    final AsyncValue<List<Account>> accountsAsync = ref.read(
      allAccountsProvider,
    );
    final AsyncValue<List<Category>> categoriesAsync = ref.read(
      allCategoriesProvider,
    );
    if (!accountsAsync.hasValue || !categoriesAsync.hasValue) {
      return;
    }
    await showTransactionFilterSheet(
      context: context,
      filter: ref.read(transactionsControllerProvider).filter,
      accounts: accountsAsync.requireValue,
      categories: categoriesAsync.requireValue,
      now: _clock(),
      onChanged: (TransactionListFilter next) {
        if (mounted) {
          _setFilter(next);
        }
      },
    );
  }

  String? _searchHintText(AppLocalizations l10n, String searchText) {
    final String trimmed = searchText.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (trimmed.length < 2) {
      return l10n.transactionsSearchTooShort;
    }
    if (buildFtsMatchQuery(trimmed) == null) {
      return l10n.transactionsSearchIgnored;
    }
    return null;
  }

  String _noResultsDescription(AppLocalizations l10n, TransactionsState state) {
    final String query = state.appliedSearch.trim();
    final bool searchActive = buildFtsMatchQuery(query) != null;
    final bool filtersActive = state.filter.hasActiveFilters;
    if (searchActive && filtersActive) {
      return l10n.transactionsNoResultsForQueryAndFilters(query);
    }
    if (searchActive) {
      return l10n.transactionsNoResultsForQuery(query);
    }
    return l10n.transactionsNoResultsDescription;
  }

  Future<void> _openCapture() async {
    await const CaptureRoute().push<void>(context);
  }

  Future<void> _openDetail(Transaction transaction) async {
    await openTransactionDetailFlow(
      context: context,
      ref: ref,
      transaction: transaction,
      clock: _clock,
      onDeleted: (String id) {
        if (!mounted) {
          return;
        }
        _prepareDeleteFocus(id);
        _controller.removeLocal(id);
      },
    );
  }

  Future<void> _deleteBySwipe(Transaction transaction) async {
    if (!mounted) {
      return;
    }
    _prepareDeleteFocus(transaction.id);
    setState(() {
      _actionError = null;
      _retryAction = null;
    });
    _controller.removeLocal(transaction.id);
    try {
      final TransactionRepository repository = ref.read(
        transactionRepositoryProvider,
      );
      await repository.softDelete(transaction.id, _clock().toUtc());
      if (!mounted) {
        return;
      }
      final ProviderContainer container = ProviderScope.containerOf(
        context,
        listen: false,
      );
      refreshLedgerAfterMutation(container);
      showTransactionDeletedSnackbar(
        context: context,
        repository: repository,
        transactionId: transaction.id,
      );
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _actionError = error;
        _retryAction = () => _deleteBySwipe(transaction);
      });
      unawaited(
        _controller.reload(
          showSkeleton: false,
          preserveLoaded: true,
          now: _clock(),
        ),
      );
    }
  }

  Future<void> _retryActionNow() async {
    final Future<void> Function()? retry = _retryAction;
    if (retry != null) {
      await retry();
    }
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is! ScrollUpdateNotification &&
        notification is! ScrollEndNotification) {
      return false;
    }
    if (notification.metrics.axis != Axis.vertical) {
      return false;
    }
    final TransactionsState state = ref.read(transactionsControllerProvider);
    if (notification.metrics.extentAfter <= 220 &&
        state.items.isNotEmpty &&
        state.hasMore &&
        !state.loadingMore &&
        !state.reloading &&
        !state.loadingInitial &&
        state.loadMoreError == null) {
      unawaited(_controller.loadMore(now: _clock()));
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final DateTime Function() clock =
        widget.clock ?? ref.watch(appClockProvider);
    final DateTime now = clock();
    final TransactionsState state = ref.watch(transactionsControllerProvider);
    ref.listen<TransactionsState>(transactionsControllerProvider, (
      TransactionsState? previous,
      TransactionsState next,
    ) {
      if (previous == null) {
        return;
      }
      if (previous.appliedSearch != next.appliedSearch) {
        _scrollToTop();
      }
      if (previous.reloading && !next.reloading && next.listError == null) {
        _restorePendingFocus();
        _pruneFocusNodes(next.items);
      }
    });
    ref.listen<int>(transactionsRevisionProvider, (int? previous, int next) {
      if (previous == null || previous == next) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        unawaited(
          _controller.reload(
            showSkeleton: false,
            preserveLoaded: true,
            now: _clock(),
          ),
        );
      });
    });
    final AsyncValue<List<Account>> accountsAsync = ref.watch(
      allAccountsProvider,
    );
    final AsyncValue<List<Category>> categoriesAsync = ref.watch(
      allCategoriesProvider,
    );
    final bool referenceError =
        accountsAsync.hasError || categoriesAsync.hasError;
    final bool referenceLoading =
        !accountsAsync.hasValue || !categoriesAsync.hasValue;
    final List<Account> accounts = accountsAsync.hasValue
        ? accountsAsync.requireValue
        : const <Account>[];
    final List<Category> categories = categoriesAsync.hasValue
        ? categoriesAsync.requireValue
        : const <Category>[];
    final Map<String, Account> accountsById = <String, Account>{
      for (final Account account in accounts) account.id: account,
    };
    final Map<String, Category> categoriesById = <String, Category>{
      for (final Category category in categories) category.id: category,
    };
    final bool activeSearch =
        buildFtsMatchQuery(state.appliedSearch.trim()) != null;
    final bool activeQuery = state.filter.hasActiveFilters || activeSearch;
    final bool hideHeader =
        state.listError == null &&
        !referenceError &&
        !state.loadingInitial &&
        !referenceLoading &&
        state.items.isEmpty &&
        !activeQuery &&
        state.searchText.isEmpty &&
        state.appliedSearch.isEmpty;
    Widget body;
    if (state.listError != null || referenceError) {
      body = ScreenErrorState(
        title: l10n.transactionsLoadError,
        description: l10n.errorUnexpected,
        onRetry: () {
          ref.invalidate(allAccountsProvider);
          ref.invalidate(allCategoriesProvider);
          unawaited(_controller.reload(showSkeleton: true, now: _clock()));
        },
      );
    } else if (state.loadingInitial || referenceLoading) {
      body = const DelayedSkeleton(child: _TransactionsSkeleton());
    } else if (state.items.isEmpty && activeQuery) {
      body = EmptyState.full(
        icon: Icons.search_off,
        title: l10n.transactionsNoResultsTitle,
        description: _noResultsDescription(l10n, state),
        primaryActionLabel: l10n.transactionsNoResultsReset,
        onPrimaryAction: () => unawaited(_resetSearchAndFilters()),
        secondaryActionLabel: l10n.transactionsNoResultsAdjust,
        onSecondaryAction: () => unawaited(_openFilters()),
      );
    } else if (state.items.isEmpty) {
      body = EmptyState.full(
        icon: Icons.receipt_long_outlined,
        title: l10n.transactionsEmptyTitle,
        description: l10n.transactionsEmptyDescription,
        primaryActionLabel: l10n.transactionsCreateFirst,
        onPrimaryAction: () => unawaited(_openCapture()),
      );
    } else {
      body = _buildList(
        context,
        l10n,
        accountsById,
        categoriesById,
        now,
        state,
      );
    }
    final Widget content = hideHeader
        ? body
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TransactionListHeader(
                searchController: _searchController,
                searchFocusNode: _searchFocusNode,
                searchText: state.searchText,
                searchPending: state.searchDebouncing || state.searchLoading,
                searchHint: _searchHintText(l10n, state.searchText),
                filter: state.filter,
                accountsById: accountsById,
                categoriesById: categoriesById,
                now: now,
                onSearchChanged: _handleSearchChanged,
                onSearchSubmitted: _handleSearchSubmitted,
                onSearchCleared: _clearSearch,
                onOpenFilters: () => unawaited(_openFilters()),
                onFilterChanged: _setFilter,
              ),
              Expanded(child: body),
            ],
          );
    return AppScreenScaffold(
      title: l10n.tabTransactions,
      shellTab: ShellTab.transactions,
      child: content,
    );
  }

  Widget _buildList(
    BuildContext context,
    AppLocalizations l10n,
    Map<String, Account> accountsById,
    Map<String, Category> categoriesById,
    DateTime now,
    TransactionsState state,
  ) {
    final String currentMonth =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}';
    final List<_ListEntry> entries = _buildEntries(
      now,
      currentMonth,
      accountsById,
      categoriesById,
      state,
    );
    final SaldovoColors colors = context.saldovoColors;
    return ColoredBox(
      color: colors.surface,
      child: Focus(
        focusNode: _listFocusNode,
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScrollNotification,
          child: CustomScrollView(
            key: const ValueKey<String>('transactions-list-scroll'),
            controller: _scrollController,
            slivers: <Widget>[
              if (_actionError != null)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    SaldovoSpacing.md,
                    SaldovoSpacing.sm,
                    SaldovoSpacing.md,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: ErrorBanner(
                      message: appErrorMessage(_actionError!, l10n),
                      onRetry: () => unawaited(_retryActionNow()),
                    ),
                  ),
                ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (BuildContext context, int index) =>
                      _buildEntry(context, l10n, entries[index], state),
                  childCount: entries.length,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<_ListEntry> _buildEntries(
    DateTime now,
    String currentMonth,
    Map<String, Account> accountsById,
    Map<String, Category> categoriesById,
    TransactionsState state,
  ) {
    final List<_ListEntry> entries = <_ListEntry>[];
    String? currentMonthKey;
    String? currentDayKey;
    bool hasDayGroupInMonth = false;
    for (final Transaction transaction in state.items) {
      final String occurredDate = transaction.occurredAt.length >= 10
          ? transaction.occurredAt.substring(0, 10)
          : transaction.occurredAt;
      final String monthKey = transaction.occurredAt.length >= 7
          ? transaction.occurredAt.substring(0, 7)
          : '';
      if (monthKey != currentMonthKey) {
        currentMonthKey = monthKey;
        currentDayKey = null;
        hasDayGroupInMonth = false;
        entries.add(
          _ListEntry.monthHeader(
            monthKey: monthKey,
            running: monthKey == currentMonth,
          ),
        );
      }
      if (occurredDate != currentDayKey) {
        if (hasDayGroupInMonth) {
          entries.add(const _ListEntry.dayDivider());
        }
        currentDayKey = occurredDate;
        hasDayGroupInMonth = true;
        entries.add(
          _ListEntry.dayHeader(
            dateKey: occurredDate,
            label: _dayLabel(occurredDate, now),
          ),
        );
      }
      entries.add(
        _ListEntry.row(
          transaction: transaction,
          accountsById: accountsById,
          categoriesById: categoriesById,
          balances:
              state.balancesByTransaction[transaction.id] ?? <String, int>{},
        ),
      );
    }
    entries.add(const _ListEntry.footer());
    entries.add(const _ListEntry.bottomSpacing());
    return entries;
  }

  String _dayLabel(String dateKey, DateTime now) {
    final DateTime? date = DateTime.tryParse(dateKey);
    final AppLocalizations l10n = context.l10n;
    if (date == null) {
      return dateKey;
    }
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime target = DateTime(date.year, date.month, date.day);
    final String base = AppFormats.dayMonth(target);
    if (target == today) {
      return '${l10n.captureDateToday} · $base';
    }
    final DateTime yesterday = today.subtract(const Duration(days: 1));
    if (target == yesterday) {
      return '${l10n.captureDateYesterday} · $base';
    }
    return AppFormats.weekdayDate(
      target,
      includeYear: target.year != today.year,
    );
  }

  Widget _buildEntry(
    BuildContext context,
    AppLocalizations l10n,
    _ListEntry entry,
    TransactionsState state,
  ) {
    switch (entry.kind) {
      case _ListEntryKind.monthHeader:
        return _MonthHeader(
          key: ValueKey<String>('transaction-month-${entry.monthKey}'),
          monthKey: entry.monthKey!,
          running: entry.running,
        );
      case _ListEntryKind.dayDivider:
        return const Padding(
          padding: EdgeInsets.symmetric(horizontal: SaldovoSpacing.md),
          child: _DashedDivider(),
        );
      case _ListEntryKind.dayHeader:
        return _DayHeader(
          key: ValueKey<String>('transaction-day-${entry.dateKey}'),
          label: entry.label!,
        );
      case _ListEntryKind.row:
        final Transaction transaction = entry.transaction!;
        final Widget row = Padding(
          padding: const EdgeInsets.symmetric(horizontal: SaldovoSpacing.md),
          child: TransactionListRow(
            key: ValueKey<String>('transaction-row-${transaction.id}'),
            transaction: transaction,
            accountsById: entry.accountsById!,
            categoriesById: entry.categoriesById!,
            balances: entry.balances!,
            accountFilterId: state.filter.accountId,
            focusNode: _rowFocusNode(transaction.id),
            onTap: () => unawaited(_openDetail(transaction)),
          ),
        );
        if (transaction.type == TransactionType.adjustment) {
          return row;
        }
        return _SwipeDeleteRow(
          key: ValueKey<String>('transaction-swipe-${transaction.id}'),
          deleteKey: ValueKey<String>(
            'transaction-swipe-delete-${transaction.id}',
          ),
          onDelete: () => unawaited(_deleteBySwipe(transaction)),
          child: row,
        );
      case _ListEntryKind.footer:
        return _buildFooter(context, l10n, state);
      case _ListEntryKind.bottomSpacing:
        return const SizedBox(height: SaldovoSpacing.xxl);
    }
  }

  Widget _buildFooter(
    BuildContext context,
    AppLocalizations l10n,
    TransactionsState state,
  ) {
    final SaldovoColors colors = context.saldovoColors;
    if (state.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          SaldovoSpacing.md,
          SaldovoSpacing.sm,
          SaldovoSpacing.md,
          0,
        ),
        child: ErrorBanner(
          key: const ValueKey<String>('transactions-load-more-error'),
          message: l10n.transactionsLoadMoreError,
          onRetry: () => unawaited(_controller.loadMore(now: _clock())),
        ),
      );
    }
    if (state.loadingMore) {
      return const SizedBox(
        height: 84,
        child: DelayedSkeleton(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              SaldovoSpacing.md,
              SaldovoSpacing.sm,
              SaldovoSpacing.md,
              0,
            ),
            child: Column(
              children: <Widget>[
                SkeletonBox(width: 140, height: 36),
                SizedBox(height: SaldovoSpacing.xs),
                SkeletonBox(width: 220, height: 10),
              ],
            ),
          ),
        ),
      );
    }
    if (state.hasMore) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          SaldovoSpacing.md,
          SaldovoSpacing.sm,
          SaldovoSpacing.md,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: FilledButton.tonal(
                key: const ValueKey<String>('transactions-load-more-button'),
                onPressed: () => unawaited(_controller.loadMore(now: _clock())),
                child: Text(l10n.transactionsLoadMore),
              ),
            ),
            const SizedBox(height: SaldovoSpacing.xs),
            Text(
              l10n.transactionsLoadedMoreAvailable(
                state.items.length,
                state.pagesLoaded,
              ),
              key: const ValueKey<String>('transactions-footer'),
              textAlign: TextAlign.center,
              style: SaldovoTypography.rowDetail.copyWith(
                color: colors.muted,
                fontFeatures: SaldovoTypography.tabularFigures,
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SaldovoSpacing.md,
        SaldovoSpacing.sm,
        SaldovoSpacing.md,
        0,
      ),
      child: Text(
        l10n.transactionsAllLoaded(state.items.length),
        key: const ValueKey<String>('transactions-footer'),
        textAlign: TextAlign.center,
        style: SaldovoTypography.rowDetail.copyWith(
          color: colors.muted,
          fontFeatures: SaldovoTypography.tabularFigures,
        ),
      ),
    );
  }
}

enum _ListEntryKind {
  monthHeader,
  dayDivider,
  dayHeader,
  row,
  footer,
  bottomSpacing,
}

class _ListEntry {
  const _ListEntry._({
    required this.kind,
    this.monthKey,
    this.running = false,
    this.dateKey,
    this.label,
    this.transaction,
    this.accountsById,
    this.categoriesById,
    this.balances,
  });

  const _ListEntry.monthHeader({
    required String monthKey,
    required bool running,
  }) : this._(
         kind: _ListEntryKind.monthHeader,
         monthKey: monthKey,
         running: running,
       );

  const _ListEntry.dayDivider() : this._(kind: _ListEntryKind.dayDivider);

  const _ListEntry.dayHeader({required String dateKey, required String label})
    : this._(kind: _ListEntryKind.dayHeader, dateKey: dateKey, label: label);

  const _ListEntry.row({
    required Transaction transaction,
    required Map<String, Account> accountsById,
    required Map<String, Category> categoriesById,
    required Map<String, int> balances,
  }) : this._(
         kind: _ListEntryKind.row,
         transaction: transaction,
         accountsById: accountsById,
         categoriesById: categoriesById,
         balances: balances,
       );

  const _ListEntry.footer() : this._(kind: _ListEntryKind.footer);

  const _ListEntry.bottomSpacing() : this._(kind: _ListEntryKind.bottomSpacing);

  final _ListEntryKind kind;
  final String? monthKey;
  final bool running;
  final String? dateKey;
  final String? label;
  final Transaction? transaction;
  final Map<String, Account>? accountsById;
  final Map<String, Category>? categoriesById;
  final Map<String, int>? balances;
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    super.key,
    required this.monthKey,
    required this.running,
  });

  final String monthKey;
  final bool running;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final DateTime? date = DateTime.tryParse('$monthKey-01');
    final String label = date == null ? monthKey : AppFormats.monthYear(date);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SaldovoSpacing.md,
        SaldovoSpacing.md,
        SaldovoSpacing.md,
        SaldovoSpacing.xs,
      ),
      child: Semantics(
        header: true,
        child: Wrap(
          spacing: SaldovoSpacing.xs,
          runSpacing: SaldovoSpacing.xxs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              label,
              style: SaldovoTypography.title.copyWith(color: colors.ink),
            ),
            if (running)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: SaldovoSpacing.xs,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: colors.primarySoft,
                  borderRadius: BorderRadius.circular(SaldovoRadii.pill),
                ),
                child: Text(
                  l10n.transactionsRunningMonthBadge,
                  style: SaldovoTypography.label.copyWith(
                    color: colors.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SaldovoSpacing.md,
        SaldovoSpacing.sm,
        SaldovoSpacing.md,
        SaldovoSpacing.xxs,
      ),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: SaldovoTypography.label.copyWith(
            fontSize: 11,
            letterSpacing: 0.5,
            color: colors.muted,
          ),
        ),
      ),
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    final Color color = context.saldovoColors.line;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final int count = (width / 8).floor();
        if (count <= 0) {
          return const SizedBox(height: 1);
        }
        return ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              for (int i = 0; i < count; i++)
                Container(width: 4, height: 1, color: color),
            ],
          ),
        );
      },
    );
  }
}

class _SwipeDeleteRow extends StatefulWidget {
  const _SwipeDeleteRow({
    super.key,
    required this.child,
    required this.deleteKey,
    required this.onDelete,
  });

  final Widget child;
  final Key deleteKey;
  final VoidCallback onDelete;

  @override
  State<_SwipeDeleteRow> createState() => _SwipeDeleteRowState();
}

class _SwipeDeleteRowState extends State<_SwipeDeleteRow> {
  static const double _deleteWidth = 88;

  double _offset = 0;
  bool _dragging = false;

  void _handleDragUpdate(DragUpdateDetails details) {
    setState(() {
      double next = _offset + details.delta.dx;
      if (next > 0) {
        next = 0;
      }
      if (next < -_deleteWidth) {
        next = -_deleteWidth;
      }
      _offset = next;
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    final double velocity = details.primaryVelocity ?? 0;
    final bool open =
        velocity < -300 || (velocity <= 300 && _offset < -_deleteWidth / 2);
    setState(() {
      _dragging = false;
      _offset = open ? -_deleteWidth : 0;
    });
  }

  void _handleDragCancel() {
    setState(() {
      _dragging = false;
      _offset = _offset < -_deleteWidth / 2 ? -_deleteWidth : 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final bool reduced = AppMotion.reduced(context);
    final Color deleteForeground =
        ThemeData.estimateBrightnessForColor(colors.negative) == Brightness.dark
        ? Colors.white
        : colors.bg;
    return ClipRect(
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: _deleteWidth,
                child: ExcludeSemantics(
                  excluding: _offset >= -0.5,
                  child: AppTappable(
                    key: widget.deleteKey,
                    semanticsLabel: l10n.actionDelete,
                    excludeSemantics: true,
                    borderRadius: BorderRadius.zero,
                    onTap: widget.onDelete,
                    child: ColoredBox(
                      color: colors.negative,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SaldovoSpacing.xs,
                          ),
                          child: Text(
                            l10n.actionDelete,
                            textAlign: TextAlign.center,
                            style: SaldovoTypography.label.copyWith(
                              color: deleteForeground,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: (_) => setState(() => _dragging = true),
            onHorizontalDragUpdate: _handleDragUpdate,
            onHorizontalDragEnd: _handleDragEnd,
            onHorizontalDragCancel: _handleDragCancel,
            child: AnimatedContainer(
              duration: _dragging || reduced
                  ? Duration.zero
                  : AppDurations.short,
              transform: Matrix4.translationValues(_offset, 0, 0),
              color: colors.surface,
              child: widget.child,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionsSkeleton extends StatelessWidget {
  const _TransactionsSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(
            SaldovoSpacing.md,
            SaldovoSpacing.md,
            SaldovoSpacing.md,
            SaldovoSpacing.xs,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SkeletonBox(width: 150, height: 18),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            SaldovoSpacing.md,
            SaldovoSpacing.sm,
            SaldovoSpacing.md,
            SaldovoSpacing.xxs,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SkeletonBox(width: 120, height: 10),
          ),
        ),
        SkeletonRow(),
        SkeletonRow(),
        SkeletonRow(),
        SkeletonRow(),
        SkeletonRow(),
      ],
    );
  }
}
