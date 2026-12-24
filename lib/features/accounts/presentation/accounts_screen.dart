import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_icon_action.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../../../core/widgets/section_heading.dart';
import '../../../core/domain/name_key.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/router/router.dart';
import '../../recurring/data/recurring_repository_provider.dart';
import '../../recurring/domain/recurring_archive_impact.dart';
import '../../recurring/presentation/recurring_queries.dart';
import '../data/account_repository_provider.dart';
import '../domain/account.dart';
import 'account_presentation.dart';
import 'account_queries.dart';

DateTime _systemNow() => DateTime.now();

enum _AccountsRowAction { moveUp, moveDown, archive, restore }

/// Accounts management: assets, liabilities and archived accounts.
class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key, this.clock = _systemNow});

  final DateTime Function() clock;

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  Object? _actionError;
  Future<void> Function()? _retryAction;
  bool _busy = false;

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

  Future<void> _retry() async {
    final Future<void> Function()? retry = _retryAction;
    if (retry == null) {
      return;
    }
    await _runAction(retry);
  }

  Future<void> _reorder({
    required List<Account> group,
    required int oldIndex,
    required int newIndex,
  }) async {
    final List<Account> reordered = List<Account>.of(group);
    final Account moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);
    final List<String> orderedIds = reordered
        .map((Account account) => account.id)
        .toList(growable: false);
    final AccountType type = group.first.type;
    final bool ok = await _runAction(() async {
      await ref
          .read(accountRepositoryProvider)
          .reorderActive(type: type, orderedIds: orderedIds);
    });
    if (ok && mounted) {
      _announceMoved(newIndex + 1, reordered.length);
    }
  }

  Future<void> _moveBy({
    required Account account,
    required List<Account> group,
    required int delta,
  }) async {
    final int oldIndex = group.indexWhere(
      (Account item) => item.id == account.id,
    );
    final int newIndex = oldIndex + delta;
    if (oldIndex < 0 || newIndex < 0 || newIndex >= group.length) {
      return;
    }
    await _reorder(group: group, oldIndex: oldIndex, newIndex: newIndex);
  }

  void _announceMoved(int position, int total) {
    if (!mounted) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final String message = l10n.accountsMovedAnnouncement(position, total);
    if (MediaQuery.maybeSupportsAnnounceOf(context) ?? false) {
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          message,
          Directionality.of(context),
        ).catchError((Object _) {}),
      );
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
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

  Future<void> _handleRowAction(
    _AccountsRowAction action,
    Account account,
    List<Account> group,
    int balanceCents,
  ) async {
    switch (action) {
      case _AccountsRowAction.moveUp:
        await _moveBy(account: account, group: group, delta: -1);
      case _AccountsRowAction.moveDown:
        await _moveBy(account: account, group: group, delta: 1);
      case _AccountsRowAction.archive:
        await _archive(account, balanceCents);
      case _AccountsRowAction.restore:
        await _restore(account);
    }
  }

  void _openCreate() {
    unawaited(const AccountCreateRoute().push<void>(context));
  }

  void _openDetail(Account account) {
    unawaited(AccountDetailRoute(accountId: account.id).push<void>(context));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<List<Account>> accountsAsync = ref.watch(
      allAccountsProvider,
    );
    final AsyncValue<Map<String, int>> balancesAsync = ref.watch(
      accountBalancesProvider,
    );
    return AppScreenScaffold(
      title: l10n.accountsTitle,
      showBackButton: true,
      actions: <Widget>[
        AppIconAction(
          key: const ValueKey<String>('accounts-create-button'),
          icon: Icons.add,
          label: l10n.accountsCreate,
          onPressed: _openCreate,
        ),
      ],
      child: accountsAsync.when(
        loading: () => const _AccountsSkeleton(),
        error: (Object error, StackTrace stackTrace) => ScreenErrorState(
          title: l10n.accountsLoadError,
          description: l10n.errorUnexpected,
          onRetry: () {
            ref.invalidate(allAccountsProvider);
            ref.invalidate(accountBalancesProvider);
          },
        ),
        data: (List<Account> accounts) => balancesAsync.when(
          loading: () => const _AccountsSkeleton(),
          error: (Object error, StackTrace stackTrace) => ScreenErrorState(
            title: l10n.accountsLoadError,
            description: l10n.errorUnexpected,
            onRetry: () {
              ref.invalidate(allAccountsProvider);
              ref.invalidate(accountBalancesProvider);
            },
          ),
          data: (Map<String, int> balances) =>
              _buildContent(context, accounts, balances),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    List<Account> accounts,
    Map<String, int> balances,
  ) {
    final AppLocalizations l10n = context.l10n;
    final List<Account> active = accounts
        .where((Account account) => account.archivedAt == null)
        .toList(growable: false);
    final List<Account> assets = active
        .where((Account account) => account.type == AccountType.asset)
        .toList(growable: false);
    final List<Account> liabilities = active
        .where((Account account) => account.type == AccountType.liability)
        .toList(growable: false);
    final List<Account> archived =
        accounts
            .where((Account account) => account.archivedAt != null)
            .toList(growable: false)
          ..sort((Account a, Account b) => compareGermanNames(a.name, b.name));
    if (accounts.isEmpty) {
      return EmptyState.full(
        icon: Icons.account_balance_outlined,
        title: l10n.accountsEmptyTitle,
        description: l10n.accountsEmptyDescription,
        primaryActionLabel: l10n.accountsCreate,
        onPrimaryAction: _openCreate,
      );
    }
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
              onRetry: () => unawaited(_retry()),
            ),
          ),
        ),
      );
    }
    if (active.isEmpty && archived.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              SaldovoSpacing.md,
              SaldovoSpacing.md,
              SaldovoSpacing.md,
              0,
            ),
            child: EmptyState.hint(
              icon: Icons.account_balance_outlined,
              title: l10n.accountsOnlyArchivedTitle,
              description: l10n.accountsOnlyArchivedDescription,
            ),
          ),
        ),
      );
    }
    void addGroup(String title, List<Account> group) {
      if (group.isEmpty) {
        return;
      }
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            SaldovoSpacing.md,
            SaldovoSpacing.lg,
            SaldovoSpacing.md,
            SaldovoSpacing.xs,
          ),
          sliver: SliverToBoxAdapter(child: SectionHeading(title)),
        ),
      );
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: SaldovoSpacing.md),
          sliver: SliverReorderableList(
            itemCount: group.length,
            onReorderItem: (int oldIndex, int newIndex) {
              if (newIndex == oldIndex) {
                return;
              }
              unawaited(
                _reorder(group: group, oldIndex: oldIndex, newIndex: newIndex),
              );
            },
            itemBuilder: (BuildContext context, int index) {
              final Account account = group[index];
              return _AccountRow(
                key: ValueKey<String>('account-row-${account.id}'),
                account: account,
                balanceCents: balances[account.id] ?? 0,
                reorderIndex: index,
                reorderCount: group.length,
                archived: false,
                enabled: !_busy,
                onTap: () => _openDetail(account),
                onAction: (_AccountsRowAction action) => unawaited(
                  _handleRowAction(
                    action,
                    account,
                    group,
                    balances[account.id] ?? 0,
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    addGroup(l10n.accountsSectionAssets, assets);
    addGroup(l10n.accountsSectionLiabilities, liabilities);
    if (archived.isNotEmpty) {
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            SaldovoSpacing.md,
            SaldovoSpacing.lg,
            SaldovoSpacing.md,
            SaldovoSpacing.xs,
          ),
          sliver: SliverToBoxAdapter(
            child: SectionHeading(l10n.accountsSectionArchived),
          ),
        ),
      );
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: SaldovoSpacing.md),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((
              BuildContext context,
              int index,
            ) {
              final Account account = archived[index];
              return _AccountRow(
                key: ValueKey<String>('account-row-${account.id}'),
                account: account,
                balanceCents: balances[account.id] ?? 0,
                reorderIndex: null,
                reorderCount: 0,
                archived: true,
                enabled: !_busy,
                onTap: () => _openDetail(account),
                onAction: (_AccountsRowAction action) => unawaited(
                  _handleRowAction(
                    action,
                    account,
                    archived,
                    balances[account.id] ?? 0,
                  ),
                ),
              );
            }, childCount: archived.length),
          ),
        ),
      );
    }
    slivers.add(
      const SliverToBoxAdapter(child: SizedBox(height: SaldovoSpacing.xxl)),
    );
    return CustomScrollView(slivers: slivers);
  }
}

class _AccountsSkeleton extends StatelessWidget {
  const _AccountsSkeleton();

  @override
  Widget build(BuildContext context) {
    return const DelayedSkeleton(
      child: Column(
        children: <Widget>[
          SizedBox(height: SaldovoSpacing.md),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: SaldovoSpacing.md),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SkeletonBox(width: 120, height: 14),
            ),
          ),
          SizedBox(height: SaldovoSpacing.md),
          SkeletonRow(),
          SkeletonRow(),
          SkeletonRow(),
        ],
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    super.key,
    required this.account,
    required this.balanceCents,
    required this.reorderIndex,
    required this.reorderCount,
    required this.archived,
    required this.enabled,
    required this.onTap,
    required this.onAction,
  });

  final Account account;
  final int balanceCents;
  final int? reorderIndex;
  final int reorderCount;
  final bool archived;
  final bool enabled;
  final VoidCallback onTap;
  final ValueChanged<_AccountsRowAction> onAction;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String typeLabel = account.type.label(l10n);
    final String balance = AppFormats.currencyCents(balanceCents);
    final String semanticsLabel = <String>[
      account.name,
      typeLabel,
      AppFormats.semanticCurrencyCents(balanceCents),
      if (archived) l10n.accountsArchivedBadge,
    ].join(', ');
    final bool canMove = reorderIndex != null;
    final int index = reorderIndex ?? 0;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: AppTappable(
              semanticsLabel: semanticsLabel,
              excludeSemantics: true,
              borderRadius: BorderRadius.zero,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SaldovoSpacing.sm,
                  vertical: SaldovoSpacing.xs,
                ),
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final bool stacked =
                        MediaQuery.textScalerOf(context).scale(1) > 1.3 ||
                        constraints.maxWidth < 260;
                    final Widget icon = Container(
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
                    );
                    final Widget nameBlock = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          account.name,
                          style: SaldovoTypography.rowTitle.copyWith(
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(height: SaldovoSpacing.xxs),
                        Text(
                          typeLabel,
                          style: SaldovoTypography.rowDetail.copyWith(
                            color: colors.muted,
                          ),
                        ),
                      ],
                    );
                    if (!stacked) {
                      return Row(
                        children: <Widget>[
                          icon,
                          const SizedBox(width: SaldovoSpacing.sm),
                          Expanded(child: nameBlock),
                          const SizedBox(width: SaldovoSpacing.xs),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                balance,
                                style: SaldovoTypography.amount.copyWith(
                                  color: colors.ink,
                                ),
                              ),
                              if (archived) ...<Widget>[
                                const SizedBox(height: SaldovoSpacing.xxs),
                                const ArchivedBadge(),
                              ],
                            ],
                          ),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        icon,
                        const SizedBox(width: SaldovoSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              nameBlock,
                              const SizedBox(height: SaldovoSpacing.xs),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  balance,
                                  style: SaldovoTypography.amount.copyWith(
                                    color: colors.ink,
                                  ),
                                ),
                              ),
                              if (archived) ...<Widget>[
                                const SizedBox(height: SaldovoSpacing.xxs),
                                const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: ArchivedBadge(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          if (canMove)
            ReorderableDragStartListener(
              index: index,
              enabled: enabled,
              child: Semantics(
                label: l10n.accountsDragHandle,
                button: true,
                excludeSemantics: true,
                child: SizedBox(
                  width: SaldovoSizes.minTouchTarget,
                  height: SaldovoSizes.minTouchTarget,
                  child: AppIcon(
                    Icons.drag_handle,
                    size: SaldovoSizes.iconSmall,
                    color: colors.muted,
                  ),
                ),
              ),
            ),
          PopupMenuButton<_AccountsRowAction>(
            key: ValueKey<String>('account-overflow-${account.id}'),
            tooltip: l10n.actionMoreActions,
            enabled: enabled,
            icon: AppIcon(Icons.more_vert, color: colors.muted),
            onSelected: onAction,
            itemBuilder: (BuildContext context) =>
                <PopupMenuEntry<_AccountsRowAction>>[
                  if (canMove) ...<PopupMenuEntry<_AccountsRowAction>>[
                    PopupMenuItem<_AccountsRowAction>(
                      key: ValueKey<String>('account-move-up-${account.id}'),
                      value: _AccountsRowAction.moveUp,
                      enabled: index > 0,
                      child: Text(l10n.accountsMoveUp),
                    ),
                    PopupMenuItem<_AccountsRowAction>(
                      key: ValueKey<String>('account-move-down-${account.id}'),
                      value: _AccountsRowAction.moveDown,
                      enabled: index < reorderCount - 1,
                      child: Text(l10n.accountsMoveDown),
                    ),
                  ],
                  if (!archived)
                    PopupMenuItem<_AccountsRowAction>(
                      key: ValueKey<String>('account-archive-${account.id}'),
                      value: _AccountsRowAction.archive,
                      child: Text(l10n.actionArchive),
                    ),
                  if (archived)
                    PopupMenuItem<_AccountsRowAction>(
                      key: ValueKey<String>('account-restore-${account.id}'),
                      value: _AccountsRowAction.restore,
                      child: Text(l10n.actionRestore),
                    ),
                ],
          ),
        ],
      ),
    );
  }
}
