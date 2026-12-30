import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/router.dart';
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
import '../../transactions/domain/transaction.dart';
import '../../transactions/presentation/transaction_presentation.dart';
import '../data/recurring_repository_provider.dart';
import '../domain/recurring_status.dart';
import 'recurring_catchup_controller.dart';
import 'recurring_presentation.dart';
import 'recurring_queries.dart';
import 'recurring_sheets.dart';

enum _RecurringRowAction { edit, pause, resume, skip, delete }

String _actionErrorMessage(Object error, AppLocalizations l10n) {
  if (error is ValidationFailure &&
      (error.field == 'accountArchived' ||
          error.field == 'targetAccountArchived' ||
          error.field == 'categoryArchived')) {
    return l10n.recurringResumeArchivedError;
  }
  return appErrorMessage(error, l10n);
}

/// Management list for recurring rules with active, paused and ended
/// sections.
class RecurringRulesScreen extends ConsumerStatefulWidget {
  const RecurringRulesScreen({super.key, this.clock});

  final DateTime Function()? clock;

  @override
  ConsumerState<RecurringRulesScreen> createState() =>
      _RecurringRulesScreenState();
}

class _RecurringRulesScreenState extends ConsumerState<RecurringRulesScreen> {
  bool _busy = false;
  Object? _actionError;
  Future<void> Function()? _retryAction;

  DateTime _now() =>
      widget.clock?.call() ?? ref.read(recurringCatchUpClockProvider)();

  void _openCreate() {
    unawaited(const RecurringCreateRoute().push<void>(context));
  }

  void _openEdit(RecurringRuleItem item) {
    unawaited(RecurringEditRoute(ruleId: item.rule.id).push<void>(context));
  }

  Future<bool> _runAction(Future<void> Function() operation) async {
    if (_busy) {
      return false;
    }
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    setState(() {
      _busy = true;
      _actionError = null;
      _retryAction = null;
    });
    try {
      await operation();
      container.invalidate(recurringListDataProvider);
      if (!mounted) {
        return false;
      }
      setState(() => _busy = false);
      return true;
    } on Exception catch (error) {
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

  Future<void> _pause(RecurringRuleItem item) async {
    await _runAction(() async {
      await ref.read(recurringRepositoryProvider).pause(id: item.rule.id);
    });
  }

  Future<void> _resume(RecurringRuleItem item) async {
    await _runAction(() async {
      final DateTime now = _now();
      final repository = ref.read(recurringRepositoryProvider);
      final catchUp = ref.read(recurringCatchUpControllerProvider.notifier);
      await repository.resume(id: item.rule.id, now: now);
      await catchUp.catchUp(now: now);
    });
  }

  Future<void> _retryCatchUp() async {
    await ref
        .read(recurringCatchUpControllerProvider.notifier)
        .catchUp(now: _now());
  }

  Future<void> _skip(RecurringRuleItem item) async {
    final DateTime? due = DateTime.tryParse(item.rule.nextDueDate);
    final bool confirmed = await confirmRecurringSkip(
      context: context,
      date: due ?? _now(),
    );
    if (!confirmed || !mounted) {
      return;
    }
    await _runAction(() async {
      await ref
          .read(recurringRepositoryProvider)
          .skipNextOccurrence(id: item.rule.id);
    });
  }

  Future<void> _delete(RecurringRuleItem item) async {
    final bool confirmed = await confirmRecurringDelete(context: context);
    if (!confirmed || !mounted) {
      return;
    }
    await _runAction(() async {
      await ref
          .read(recurringRepositoryProvider)
          .softDelete(id: item.rule.id, deletedAt: _now().toUtc());
    });
  }

  void _handleAction(_RecurringRowAction action, RecurringRuleItem item) {
    switch (action) {
      case _RecurringRowAction.edit:
        _openEdit(item);
      case _RecurringRowAction.pause:
        unawaited(_pause(item));
      case _RecurringRowAction.resume:
        unawaited(_resume(item));
      case _RecurringRowAction.skip:
        unawaited(_skip(item));
      case _RecurringRowAction.delete:
        unawaited(_delete(item));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<RecurringListData> data = ref.watch(
      recurringListDataProvider,
    );
    final RecurringCatchUpState catchUpState = ref.watch(
      recurringCatchUpControllerProvider,
    );
    return AppScreenScaffold(
      title: l10n.recurringTitle,
      showBackButton: true,
      actions: <Widget>[
        AppIconAction(
          key: const ValueKey<String>('recurring-create-button'),
          icon: Icons.add,
          label: l10n.recurringCreate,
          onPressed: _openCreate,
        ),
      ],
      child: data.when(
        loading: () => const _RecurringListSkeleton(),
        error: (Object error, StackTrace stackTrace) => ScreenErrorState(
          title: l10n.recurringLoadError,
          description: l10n.errorUnexpected,
          onRetry: () => ref.invalidate(recurringListDataProvider),
        ),
        data: (RecurringListData data) =>
            _buildContent(context, data, catchUpState.failed),
      ),
    );
  }

  Widget _catchUpBanner(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SaldovoSpacing.md,
        SaldovoSpacing.sm,
        SaldovoSpacing.md,
        0,
      ),
      child: ErrorBanner(
        key: const ValueKey<String>('recurring-catchup-error'),
        message: l10n.recurringCatchUpError,
        onRetry: () => unawaited(_retryCatchUp()),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    RecurringListData data,
    bool catchUpFailed,
  ) {
    final AppLocalizations l10n = context.l10n;
    if (data.isEmpty) {
      final Widget empty = EmptyState.full(
        icon: Icons.repeat,
        title: l10n.recurringEmptyTitle,
        description: l10n.recurringEmptyDescription,
        primaryActionLabel: l10n.recurringCreate,
        onPrimaryAction: _openCreate,
      );
      if (!catchUpFailed) {
        return empty;
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _catchUpBanner(l10n),
          Expanded(child: empty),
        ],
      );
    }
    final List<Widget> slivers = <Widget>[];
    if (_busy) {
      slivers.add(
        const SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2)),
      );
    }
    if (catchUpFailed) {
      slivers.add(SliverToBoxAdapter(child: _catchUpBanner(l10n)));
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
              message: _actionErrorMessage(_actionError!, l10n),
              onRetry: () => unawaited(_retry()),
            ),
          ),
        ),
      );
    }
    void addSection(String title, List<RecurringRuleItem> items) {
      if (items.isEmpty) {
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
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((
              BuildContext context,
              int index,
            ) {
              final RecurringRuleItem item = items[index];
              return _RecurringRuleRow(
                key: ValueKey<String>('recurring-row-${item.rule.id}'),
                item: item,
                enabled: !_busy,
                onTap: () => _openEdit(item),
                onAction: (_RecurringRowAction action) =>
                    _handleAction(action, item),
              );
            }, childCount: items.length),
          ),
        ),
      );
    }

    addSection(l10n.recurringSectionActive, data.active);
    addSection(l10n.recurringSectionPaused, data.paused);
    addSection(l10n.recurringSectionEnded, data.ended);
    slivers.add(
      const SliverToBoxAdapter(child: SizedBox(height: SaldovoSpacing.xxl)),
    );
    return CustomScrollView(slivers: slivers);
  }
}

class _RecurringListSkeleton extends StatelessWidget {
  const _RecurringListSkeleton();

  @override
  Widget build(BuildContext context) {
    return const DelayedSkeleton(
      child: Column(
        children: <Widget>[
          SizedBox(height: SaldovoSpacing.md),
          SkeletonRow(),
          SkeletonRow(),
          SkeletonRow(),
        ],
      ),
    );
  }
}

class _RecurringRuleRow extends StatelessWidget {
  const _RecurringRuleRow({
    super.key,
    required this.item,
    required this.enabled,
    required this.onTap,
    required this.onAction,
  });

  final RecurringRuleItem item;
  final bool enabled;
  final VoidCallback onTap;
  final ValueChanged<_RecurringRowAction> onAction;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final rule = item.rule;
    final bool isTransfer = rule.type == TransactionType.transfer;
    final String accountText = recurringAccountLabel(
      rule,
      accountName: item.account?.name,
      targetAccountName: item.targetAccount?.name,
    );
    final String? categoryName = item.category?.name;
    final String subtitle = !isTransfer && categoryName != null
        ? '$accountText · $categoryName'
        : accountText;
    final String planText = recurringPlanSummary(rule, l10n);
    final String nextDueText = recurringNextDueLabel(rule, l10n);
    final String statusText = recurringStatusLabel(
      item.status,
      item.pauseReason,
      l10n,
    );
    final String semanticsLabel = <String>[
      transactionTypeLabel(rule.type, l10n),
      rule.title,
      statusText,
      subtitle,
      recurringSemanticAmount(rule),
      planText,
      nextDueText,
    ].join(', ');
    final Color iconBackground = switch (rule.type) {
      TransactionType.expense => colors.negativeSoft,
      TransactionType.income => colors.primarySoft,
      TransactionType.transfer => colors.surface2,
      TransactionType.adjustment => colors.accentSoft,
    };
    final Color iconColor = switch (rule.type) {
      TransactionType.expense => colors.negative,
      TransactionType.income => colors.primary,
      TransactionType.transfer => colors.muted,
      TransactionType.adjustment => colors.accentText,
    };
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: AppTappable(
              semanticsLabel: semanticsLabel,
              excludeSemantics: true,
              borderRadius: BorderRadius.zero,
              onTap: enabled ? onTap : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: SaldovoSpacing.sm,
                  horizontal: SaldovoSpacing.xs,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: SaldovoSizes.settingsIconContainer,
                      height: SaldovoSizes.settingsIconContainer,
                      decoration: BoxDecoration(
                        color: iconBackground,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: AppIcon(
                        recurringTypeIcon(rule.type),
                        size: SaldovoSizes.iconSmall,
                        color: iconColor,
                      ),
                    ),
                    const SizedBox(width: SaldovoSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Wrap(
                            spacing: SaldovoSpacing.xs,
                            runSpacing: SaldovoSpacing.xxs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                rule.title,
                                style: SaldovoTypography.rowTitle.copyWith(
                                  color: colors.ink,
                                ),
                              ),
                              RecurringStatusBadge(
                                status: item.status,
                                pauseReason: item.pauseReason,
                              ),
                            ],
                          ),
                          const SizedBox(height: SaldovoSpacing.xxs),
                          Text(
                            subtitle,
                            style: SaldovoTypography.rowDetail.copyWith(
                              color: colors.muted,
                            ),
                          ),
                          const SizedBox(height: SaldovoSpacing.xxs),
                          Text(
                            planText,
                            style: SaldovoTypography.rowDetail.copyWith(
                              color: colors.muted,
                            ),
                          ),
                          const SizedBox(height: SaldovoSpacing.xxs),
                          Text(
                            nextDueText,
                            style: SaldovoTypography.rowDetail.copyWith(
                              color: colors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: SaldovoSpacing.xs),
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(top: SaldovoSpacing.xs),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topRight,
                          child: Text(
                            recurringAmountText(rule),
                            style: SaldovoTypography.amount.copyWith(
                              color: recurringAmountColor(rule.type, colors),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          PopupMenuButton<_RecurringRowAction>(
            key: ValueKey<String>('recurring-overflow-${rule.id}'),
            tooltip: l10n.actionMoreActions,
            enabled: enabled,
            icon: AppIcon(Icons.more_vert, color: colors.muted),
            onSelected: onAction,
            itemBuilder: (BuildContext context) =>
                <PopupMenuEntry<_RecurringRowAction>>[
                  PopupMenuItem<_RecurringRowAction>(
                    key: ValueKey<String>('recurring-edit-${rule.id}'),
                    value: _RecurringRowAction.edit,
                    child: Text(l10n.actionEdit),
                  ),
                  if (item.status == RecurringRuleStatus.active)
                    PopupMenuItem<_RecurringRowAction>(
                      key: ValueKey<String>('recurring-pause-${rule.id}'),
                      value: _RecurringRowAction.pause,
                      child: Text(l10n.recurringActionPause),
                    ),
                  if (item.status == RecurringRuleStatus.paused)
                    PopupMenuItem<_RecurringRowAction>(
                      key: ValueKey<String>('recurring-resume-${rule.id}'),
                      value: _RecurringRowAction.resume,
                      child: Text(l10n.recurringActionResume),
                    ),
                  if (item.status == RecurringRuleStatus.active)
                    PopupMenuItem<_RecurringRowAction>(
                      key: ValueKey<String>('recurring-skip-${rule.id}'),
                      value: _RecurringRowAction.skip,
                      child: Text(l10n.recurringActionSkip),
                    ),
                  PopupMenuItem<_RecurringRowAction>(
                    key: ValueKey<String>('recurring-delete-${rule.id}'),
                    value: _RecurringRowAction.delete,
                    child: Text(l10n.actionDelete),
                  ),
                ],
          ),
        ],
      ),
    );
  }
}
