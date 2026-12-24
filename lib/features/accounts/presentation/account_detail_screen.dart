import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../../../core/widgets/section_heading.dart';
import '../../transactions/data/transaction_repository_provider.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../../transactions/presentation/adjustment_editor_sheet.dart';
import '../../transactions/presentation/ledger_refresh.dart';
import '../../transactions/presentation/transaction_actions.dart';
import '../../transactions/presentation/transaction_presentation.dart';
import '../../transactions/presentation/transaction_visuals.dart';
import '../../transactions/presentation/transactions_revision.dart';
import '../../recurring/data/recurring_repository_provider.dart';
import '../../recurring/domain/recurring_archive_impact.dart';
import '../../recurring/presentation/recurring_queries.dart';
import '../data/account_repository_provider.dart';
import '../domain/account.dart';
import 'account_presentation.dart';
import 'account_queries.dart';
import 'reconciliation_sheet.dart';

DateTime _systemNow() => DateTime.now();

enum _DetailAction { edit, archive, restore }

/// Account detail with header, reconciliation and paginated bookings.
class AccountDetailScreen extends ConsumerStatefulWidget {
  const AccountDetailScreen({
    super.key,
    required this.accountId,
    this.clock = _systemNow,
  });

  final String accountId;
  final DateTime Function() clock;

  @override
  ConsumerState<AccountDetailScreen> createState() =>
      _AccountDetailScreenState();
}

class _AccountDetailScreenState extends ConsumerState<AccountDetailScreen> {
  Object? _actionError;
  Future<void> Function()? _retryAction;
  bool _busy = false;
  List<Transaction> _transactions = <Transaction>[];
  TransactionCursor? _cursor;
  bool _hasMore = false;
  bool _loadingInitial = true;
  bool _loadingMore = false;
  Object? _listError;
  Object? _loadMoreError;

  @override
  void initState() {
    super.initState();
    unawaited(_loadInitial());
  }

  @override
  void didUpdateWidget(covariant AccountDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accountId != widget.accountId) {
      _transactions = <Transaction>[];
      _cursor = null;
      _hasMore = false;
      _listError = null;
      _loadMoreError = null;
      unawaited(_loadInitial());
    }
  }

  Future<void> _loadInitial({bool showSkeleton = true}) async {
    if (showSkeleton) {
      setState(() {
        _loadingInitial = true;
        _listError = null;
        _loadMoreError = null;
      });
    } else {
      setState(() {
        _listError = null;
        _loadMoreError = null;
      });
    }
    try {
      final TransactionPage page = await ref
          .read(transactionRepositoryProvider)
          .listPage(
            filter: TransactionListFilter(accountId: widget.accountId),
            limit: 50,
          );
      if (!mounted) {
        return;
      }
      setState(() {
        _transactions = page.items;
        _hasMore = page.hasMore;
        _cursor = page.nextCursor;
        _loadingInitial = false;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingInitial = false;
        _listError = error;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _cursor == null) {
      return;
    }
    setState(() {
      _loadingMore = true;
      _loadMoreError = null;
    });
    try {
      final TransactionPage page = await ref
          .read(transactionRepositoryProvider)
          .listPage(
            cursor: _cursor,
            filter: TransactionListFilter(accountId: widget.accountId),
            limit: 50,
          );
      if (!mounted) {
        return;
      }
      setState(() {
        _transactions = <Transaction>[..._transactions, ...page.items];
        _hasMore = page.hasMore;
        _cursor = page.nextCursor;
        _loadingMore = false;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingMore = false;
        _loadMoreError = error;
      });
    }
  }

  Future<bool> _runAction(Future<void> Function() operation) async {
    if (_busy) {
      return false;
    }
    setState(() {
      _busy = true;
      _actionError = null;
      _retryAction = null;
    });
    try {
      await operation();
      if (!mounted) {
        return false;
      }
      ref.invalidate(allAccountsProvider);
      ref.invalidate(recurringListDataProvider);
      setState(() => _busy = false);
      return true;
    } on Object catch (error) {
      if (!mounted) {
        return false;
      }
      setState(() {
        _busy = false;
        _actionError = error;
        _retryAction = operation;
      });
      return false;
    }
  }

  Future<void> _retryActionNow() async {
    final Future<void> Function()? retry = _retryAction;
    if (retry == null) {
      return;
    }
    await _runAction(retry);
  }

  Future<int> _affectedRecurringRules(String accountId) async {
    try {
      final rules = await ref.read(recurringRepositoryProvider).getAll();
      return countActiveRecurringRulesAffectedByAccountArchive(
        rules,
        accountId,
      );
    } on Object {
      return 0;
    }
  }

  Future<void> _archive(Account account, int balanceCents) async {
    final AppLocalizations l10n = context.l10n;
    final int affectedRules = await _affectedRecurringRules(account.id);
    if (!mounted) {
      return;
    }
    if (balanceCents != 0 || affectedRules > 0) {
      final TextStyle textStyle = SaldovoTypography.body.copyWith(
        color: context.saldovoColors.ink,
      );
      final bool? confirmed = await showAppDialog<bool>(
        context: context,
        title: l10n.accountsArchiveDialogTitle,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (balanceCents != 0) ...<Widget>[
              Text(l10n.accountsArchiveDialogWarning, style: textStyle),
              const SizedBox(height: SaldovoSpacing.xs),
            ],
            Text(
              l10n.recurringArchivePauseCount(affectedRules),
              style: textStyle,
            ),
          ],
        ),
        actions: <Widget>[
          Builder(
            builder: (BuildContext dialogContext) => TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.actionCancel),
            ),
          ),
          Builder(
            builder: (BuildContext dialogContext) => FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.actionArchive),
            ),
          ),
        ],
      );
      if (confirmed != true || !mounted) {
        return;
      }
    }
    await _runAction(() async {
      await ref
          .read(accountRepositoryProvider)
          .archive(id: account.id, archivedAt: widget.clock());
    });
  }

  Future<void> _restore(Account account) async {
    await _runAction(() async {
      await ref.read(accountRepositoryProvider).restore(id: account.id);
    });
  }

  Future<void> _openEdit(Account account) async {
    await AccountEditRoute(accountId: account.id).push<Account>(context);
    if (!mounted) {
      return;
    }
    ref.invalidate(allAccountsProvider);
    ref.invalidate(accountBalancesProvider);
  }

  Future<void> _reconcile(Account account) async {
    final AppLocalizations l10n = context.l10n;
    final outcome = await showReconciliationSheet(
      context: context,
      account: account,
      repository: ref.read(accountRepositoryProvider),
      clock: widget.clock,
    );
    if (!mounted || outcome == null) {
      return;
    }
    if (!outcome.hasDifference) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.reconcileNoDifference)));
      return;
    }
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    refreshLedgerAfterMutation(container);
    final Transaction? adjustment = outcome.adjustment;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.reconcileSuccess),
          action: adjustment == null
              ? null
              : SnackBarAction(
                  label: l10n.actionEdit,
                  onPressed: () =>
                      unawaited(_editAdjustment(account, adjustment)),
                ),
        ),
      );
  }

  Future<void> _editAdjustment(Account account, Transaction adjustment) async {
    if (account.archivedAt != null) {
      return;
    }
    final Transaction? updated = await showAdjustmentEditorSheet(
      context: context,
      adjustment: adjustment,
      account: account,
      repository: ref.read(transactionRepositoryProvider),
      clock: widget.clock,
    );
    if (!mounted || updated == null) {
      return;
    }
    refreshLedgerAfterMutation(
      ProviderScope.containerOf(context, listen: false),
    );
    showTransactionSavedSnackbar(context);
  }

  Future<void> _openTransactionDetail(Transaction transaction) async {
    await openTransactionDetailFlow(
      context: context,
      ref: ref,
      transaction: transaction,
      clock: widget.clock,
    );
  }

  Future<void> _openCapture(Account account) async {
    await CaptureRoute(accountId: account.id).push<void>(context);
    if (!mounted) {
      return;
    }
    await _loadInitial(showSkeleton: false);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    ref.listen<int>(transactionsRevisionProvider, (int? previous, int next) {
      if (previous == null || previous == next) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final ModalRoute<dynamic>? route = ModalRoute.of(context);
        if (route == null || route.isCurrent) {
          unawaited(_loadInitial(showSkeleton: false));
        }
      });
    });
    final AsyncValue<List<Account>> accountsAsync = ref.watch(
      allAccountsProvider,
    );
    final AsyncValue<Map<String, int>> balancesAsync = ref.watch(
      accountBalancesProvider,
    );
    Account? currentAccount;
    int currentBalance = 0;
    if (!accountsAsync.hasError &&
        accountsAsync.hasValue &&
        !balancesAsync.hasError &&
        balancesAsync.hasValue) {
      for (final Account account in accountsAsync.requireValue) {
        if (account.id == widget.accountId) {
          currentAccount = account;
          break;
        }
      }
      currentBalance = balancesAsync.requireValue[widget.accountId] ?? 0;
    }
    return AppScreenScaffold(
      title: l10n.accountDetailTitle,
      showBackButton: true,
      actions: currentAccount == null
          ? null
          : <Widget>[
              PopupMenuButton<_DetailAction>(
                key: const ValueKey<String>('account-detail-overflow'),
                tooltip: l10n.actionMoreActions,
                enabled: !_busy,
                icon: AppIcon(
                  Icons.more_vert,
                  color: context.saldovoColors.muted,
                ),
                onSelected: (_DetailAction action) {
                  switch (action) {
                    case _DetailAction.edit:
                      unawaited(_openEdit(currentAccount!));
                    case _DetailAction.archive:
                      unawaited(_archive(currentAccount!, currentBalance));
                    case _DetailAction.restore:
                      unawaited(_restore(currentAccount!));
                  }
                },
                itemBuilder: (BuildContext context) =>
                    <PopupMenuEntry<_DetailAction>>[
                      PopupMenuItem<_DetailAction>(
                        key: const ValueKey<String>('account-detail-edit'),
                        value: _DetailAction.edit,
                        child: Text(l10n.actionEdit),
                      ),
                      if (currentAccount!.archivedAt == null)
                        PopupMenuItem<_DetailAction>(
                          key: const ValueKey<String>('account-detail-archive'),
                          value: _DetailAction.archive,
                          child: Text(l10n.actionArchive),
                        )
                      else
                        PopupMenuItem<_DetailAction>(
                          key: const ValueKey<String>('account-detail-restore'),
                          value: _DetailAction.restore,
                          child: Text(l10n.actionRestore),
                        ),
                    ],
              ),
            ],
      child: _buildBody(context, accountsAsync, balancesAsync),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AsyncValue<List<Account>> accountsAsync,
    AsyncValue<Map<String, int>> balancesAsync,
  ) {
    final AppLocalizations l10n = context.l10n;
    if (accountsAsync.hasError || balancesAsync.hasError) {
      return ScreenErrorState(
        title: l10n.accountDetailLoadError,
        description: l10n.errorUnexpected,
        onRetry: () {
          ref.invalidate(allAccountsProvider);
          ref.invalidate(accountBalancesProvider);
        },
      );
    }
    if (!accountsAsync.hasValue || !balancesAsync.hasValue) {
      return const _DetailSkeleton();
    }
    final List<Account> accounts = accountsAsync.requireValue;
    final Map<String, int> balances = balancesAsync.requireValue;
    Account? account;
    for (final Account candidate in accounts) {
      if (candidate.id == widget.accountId) {
        account = candidate;
        break;
      }
    }
    if (account == null) {
      return EmptyState.full(
        icon: Icons.search_off,
        title: l10n.notFoundTitle,
        description: l10n.accountDetailNotFoundDescription,
      );
    }
    final int balance = balances[account.id] ?? 0;
    final bool archived = account.archivedAt != null;
    final List<Widget> slivers = <Widget>[];
    if (_busy) {
      slivers.add(
        const SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2)),
      );
    }
    if (_actionError != null) {
      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              SaldovoSpacing.md,
              SaldovoSpacing.sm,
              SaldovoSpacing.md,
              0,
            ),
            child: ErrorBanner(
              message: appErrorMessage(_actionError!, l10n),
              onRetry: () => unawaited(_retryActionNow()),
            ),
          ),
        ),
      );
    }
    slivers.add(
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SaldovoSpacing.md,
            SaldovoSpacing.md,
            SaldovoSpacing.md,
            0,
          ),
          child: _AccountHeader(
            account: account,
            balanceCents: balance,
            archived: archived,
          ),
        ),
      ),
    );
    if (!archived) {
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            SaldovoSpacing.md,
            SaldovoSpacing.md,
            SaldovoSpacing.md,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: FilledButton(
              key: const ValueKey<String>('account-reconcile-button'),
              onPressed: _busy ? null : () => unawaited(_reconcile(account!)),
              child: Text(l10n.accountDetailReconcile),
            ),
          ),
        ),
      );
    }
    slivers.add(
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          SaldovoSpacing.md,
          SaldovoSpacing.lg,
          SaldovoSpacing.md,
          SaldovoSpacing.xs,
        ),
        sliver: SliverToBoxAdapter(
          child: SectionHeading(l10n.accountDetailTransactions),
        ),
      ),
    );
    if (_loadingInitial && _transactions.isEmpty) {
      slivers.add(
        const SliverToBoxAdapter(
          child: DelayedSkeleton(
            child: Column(children: <Widget>[SkeletonRow(), SkeletonRow()]),
          ),
        ),
      );
    } else if (_listError != null) {
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: SaldovoSpacing.md,
            vertical: SaldovoSpacing.xs,
          ),
          sliver: SliverToBoxAdapter(
            child: ErrorBanner(
              message: l10n.accountDetailTransactionsLoadError,
              onRetry: () => unawaited(_loadInitial()),
            ),
          ),
        ),
      );
    } else if (_transactions.isEmpty) {
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: SaldovoSpacing.md),
          sliver: SliverToBoxAdapter(
            child: archived
                ? EmptyState.hint(
                    icon: Icons.receipt_long_outlined,
                    title: l10n.accountDetailNoBookingsTitle,
                    description:
                        l10n.accountDetailArchivedNoBookingsDescription,
                  )
                : EmptyState.compact(
                    icon: Icons.receipt_long_outlined,
                    title: l10n.accountDetailNoBookingsTitle,
                    description: l10n.accountDetailNoBookingsDescription,
                    primaryActionLabel: l10n.accountDetailCreateBooking,
                    onPrimaryAction: () => unawaited(_openCapture(account!)),
                  ),
          ),
        ),
      );
    } else {
      String? currentMonth;
      for (final Transaction transaction in _transactions) {
        final String month = transaction.occurredAt.length >= 7
            ? transaction.occurredAt.substring(0, 7)
            : '';
        if (month != currentMonth) {
          currentMonth = month;
          final DateTime? monthDate = DateTime.tryParse('$month-01');
          slivers.add(
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                SaldovoSpacing.md,
                SaldovoSpacing.md,
                SaldovoSpacing.md,
                SaldovoSpacing.xs,
              ),
              sliver: SliverToBoxAdapter(
                child: Semantics(
                  header: true,
                  child: Text(
                    monthDate == null ? month : AppFormats.monthYear(monthDate),
                    style: SaldovoTypography.rowTitle.copyWith(
                      color: context.saldovoColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        final bool isAdjustment =
            transaction.type == TransactionType.adjustment;
        slivers.add(
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: SaldovoSpacing.md),
            sliver: SliverToBoxAdapter(
              child: _AccountTransactionRow(
                key: ValueKey<String>('account-tx-${transaction.id}'),
                transaction: transaction,
                accountId: account.id,
                onTap: isAdjustment
                    ? (archived
                          ? null
                          : () => unawaited(
                              _editAdjustment(account!, transaction),
                            ))
                    : () => unawaited(_openTransactionDetail(transaction)),
              ),
            ),
          ),
        );
      }
      if (_loadMoreError != null) {
        slivers.add(
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              SaldovoSpacing.md,
              SaldovoSpacing.sm,
              SaldovoSpacing.md,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: ErrorBanner(
                message: l10n.accountDetailLoadMoreError,
                onRetry: () => unawaited(_loadMore()),
              ),
            ),
          ),
        );
      } else if (_hasMore) {
        slivers.add(
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              SaldovoSpacing.md,
              SaldovoSpacing.sm,
              SaldovoSpacing.md,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: FilledButton.tonal(
                  key: const ValueKey<String>('account-load-more-button'),
                  onPressed: _loadingMore ? null : () => unawaited(_loadMore()),
                  child: _loadingMore
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.accountDetailLoadMore),
                ),
              ),
            ),
          ),
        );
      } else {
        slivers.add(
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              SaldovoSpacing.md,
              SaldovoSpacing.sm,
              SaldovoSpacing.md,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: Text(
                l10n.accountDetailAllLoaded(_transactions.length),
                textAlign: TextAlign.center,
                style: SaldovoTypography.rowDetail.copyWith(
                  color: context.saldovoColors.muted,
                ),
              ),
            ),
          ),
        );
      }
    }
    slivers.add(
      const SliverToBoxAdapter(child: SizedBox(height: SaldovoSpacing.xxl)),
    );
    return CustomScrollView(slivers: slivers);
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return const DelayedSkeleton(
      child: Column(
        children: <Widget>[
          SizedBox(height: SaldovoSpacing.md),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: SaldovoSpacing.md),
            child: SkeletonBox(
              width: double.infinity,
              height: 120,
              borderRadius: BorderRadius.all(
                Radius.circular(SaldovoRadii.card),
              ),
            ),
          ),
          SizedBox(height: SaldovoSpacing.sm),
          SkeletonRow(),
          SkeletonRow(),
        ],
      ),
    );
  }
}

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({
    required this.account,
    required this.balanceCents,
    required this.archived,
  });

  final Account account;
  final int balanceCents;
  final bool archived;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String typeLabel = account.type.label(l10n);
    final String amount = AppFormats.currencyCents(balanceCents);
    final String semanticsLabel = <String>[
      account.name,
      typeLabel,
      if (account.iban case final String iban)
        '${l10n.accountIbanDisplayLabel} $iban',
      AppFormats.semanticCurrencyCents(balanceCents),
      if (archived) l10n.accountsArchivedBadge,
    ].join(', ');
    return Semantics(
      container: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(SaldovoRadii.card),
          border: Border.all(color: colors.line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(SaldovoSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: SaldovoSizes.settingsIconContainer,
                    height: SaldovoSizes.settingsIconContainer,
                    decoration: BoxDecoration(
                      color: colors.primarySoft,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: AppIcon(
                      account.icon.iconData,
                      size: SaldovoSizes.iconSmall,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: SaldovoSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          account.name,
                          style: SaldovoTypography.title.copyWith(
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(height: SaldovoSpacing.xxs),
                        Wrap(
                          spacing: SaldovoSpacing.xs,
                          runSpacing: SaldovoSpacing.xxs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              typeLabel,
                              style: SaldovoTypography.rowDetail.copyWith(
                                color: colors.muted,
                              ),
                            ),
                            if (archived) const ArchivedBadge(),
                          ],
                        ),
                        if (account.iban case final String iban) ...<Widget>[
                          const SizedBox(height: SaldovoSpacing.xxs),
                          Text(
                            '${l10n.accountIbanDisplayLabel}: $iban',
                            style: SaldovoTypography.rowDetail.copyWith(
                              color: colors.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SaldovoSpacing.lg),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  amount,
                  style: SaldovoTypography.hero.copyWith(
                    fontSize: 32,
                    letterSpacing: -0.8,
                    color: colors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountTransactionRow extends StatelessWidget {
  const _AccountTransactionRow({
    super.key,
    required this.transaction,
    required this.accountId,
    required this.onTap,
  });

  final Transaction transaction;
  final String accountId;
  final VoidCallback? onTap;

  int get _displayAmountCents {
    return switch (transaction.type) {
      TransactionType.expense => -transaction.amountCents,
      TransactionType.income => transaction.amountCents,
      TransactionType.adjustment => transaction.amountCents,
      TransactionType.transfer =>
        transaction.accountId == accountId
            ? -transaction.amountCents
            : transaction.amountCents,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final bool isAdjustment = transaction.type == TransactionType.adjustment;
    final int amountCents = _displayAmountCents;
    final String amount = AppFormats.currencyCents(amountCents);
    final DateTime? occurred = DateTime.tryParse(transaction.occurredAt);
    final String dateText = occurred == null
        ? transaction.occurredAt
        : AppFormats.date(occurred);
    final String? typeLabel = isAdjustment
        ? null
        : transactionTypeLabel(transaction.type, l10n);
    final bool isRecurring = transaction.recurringRuleId != null;
    final String semanticsLabel = <String>[
      transaction.title,
      ?typeLabel,
      dateText,
      AppFormats.semanticCurrencyCents(amountCents),
      if (isAdjustment) l10n.adjustmentBadge,
      if (isRecurring) l10n.recurringTransactionBadge,
    ].join(', ');
    final Color amountColor = transaction.type == TransactionType.income
        ? colors.positive
        : transaction.type == TransactionType.expense
        ? colors.negative
        : colors.ink;
    return AppTappable(
      semanticsLabel: semanticsLabel,
      excludeSemantics: true,
      borderRadius: BorderRadius.zero,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SaldovoSpacing.sm),
        child: Row(
          children: <Widget>[
            Container(
              width: SaldovoSizes.settingsIconContainer,
              height: SaldovoSizes.settingsIconContainer,
              decoration: BoxDecoration(
                color: isAdjustment ? colors.accentSoft : colors.surface2,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: AppIcon(
                isAdjustment
                    ? Icons.balance_outlined
                    : transaction.type == TransactionType.income
                    ? Icons.south_west
                    : transaction.type == TransactionType.transfer
                    ? Icons.swap_horiz
                    : Icons.north_east,
                size: SaldovoSizes.iconSmall,
                color: isAdjustment ? colors.accentText : colors.muted,
              ),
            ),
            const SizedBox(width: SaldovoSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    transaction.title,
                    style: SaldovoTypography.rowTitle.copyWith(
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: SaldovoSpacing.xxs),
                  Wrap(
                    spacing: SaldovoSpacing.xs,
                    runSpacing: SaldovoSpacing.xxs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        dateText,
                        style: SaldovoTypography.rowDetail.copyWith(
                          color: colors.muted,
                        ),
                      ),
                      if (isAdjustment) const TransactionBadge.adjustment(),
                      if (isRecurring) const TransactionBadge.recurring(),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: SaldovoSpacing.xs),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  amount,
                  style: SaldovoTypography.amount.copyWith(color: amountColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
