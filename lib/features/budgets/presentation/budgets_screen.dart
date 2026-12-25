import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/time/wall_clock.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_icon_action.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../../categories/presentation/category_presentation.dart';
import '../../settings/presentation/more_entry.dart';
import '../data/budget_repository_provider.dart';
import '../domain/budget_overview.dart';
import '../domain/budget_repository.dart';
import 'budget_queries.dart';
import 'budget_revision.dart';
import 'budget_sheets.dart';

DateTime _systemNow() => DateTime.now();

/// Local clock for budget management; overridable in tests/E2E journeys.
final Provider<DateTime Function()> budgetsClockProvider =
    Provider<DateTime Function()>((Ref ref) => _systemNow);

enum _BudgetRowAction { delete }

/// Budget management for the running month with no month selector.
class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key, this.clock});

  /// Optional clock override; defaults to [budgetsClockProvider].
  final DateTime Function()? clock;

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  bool _busy = false;
  Object? _deleteError;
  Future<void> Function()? _retryDelete;

  DateTime _now() {
    final DateTime Function()? override = widget.clock;
    return override != null ? override() : ref.read(budgetsClockProvider)();
  }

  String get _month => WallClock.formatMonth(_now());

  void _refreshBudgetData(ProviderContainer container, String month) {
    container.invalidate(budgetManagementDataProvider(month));
    container.read(budgetsRevisionProvider.notifier).bump();
  }

  Future<void> _openAdd() async {
    final String month = _month;
    final BudgetManagementData? data = ref
        .read(budgetManagementDataProvider(month))
        .value;
    if (data == null) {
      return;
    }
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final BudgetSheetOutcome? outcome = await showAddBudgetSheet(
      context: context,
      activeCategories: data.activeCategories,
      availableCategories: data.availableCategories,
      repository: ref.read(budgetRepositoryProvider),
      clock: _now,
    );
    if (outcome == BudgetSheetOutcome.saved) {
      _refreshBudgetData(container, month);
    }
    if (!mounted) {
      return;
    }
    if (outcome == BudgetSheetOutcome.manageCategories) {
      await MoreEntryRoute(entryId: MoreEntry.categories.name)
          .push<void>(context);
    }
  }

  Future<void> _openEdit(BudgetOverview overview) async {
    final String month = _month;
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final BudgetSheetOutcome? outcome = await showEditBudgetSheet(
      context: context,
      overview: overview,
      repository: ref.read(budgetRepositoryProvider),
      clock: _now,
    );
    if (outcome == BudgetSheetOutcome.saved) {
      _refreshBudgetData(container, month);
    }
  }

  Future<void> _delete(BudgetOverview overview) {
    final BudgetRepository repository = ref.read(budgetRepositoryProvider);
    return _runDelete(() async {
      await repository.softDeleteVersions(
        categoryId: overview.categoryId,
        deletedAt: _now().toUtc(),
      );
    });
  }

  Future<void> _runDelete(Future<void> Function() operation) async {
    if (_busy) {
      return;
    }
    final String month = _month;
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    setState(() {
      _busy = true;
      _deleteError = null;
      _retryDelete = null;
    });
    try {
      await operation();
      _refreshBudgetData(container, month);
      if (!mounted) {
        return;
      }
      setState(() => _busy = false);
      _announceDeleted();
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _deleteError = error;
        _retryDelete = operation;
      });
    }
  }

  void _retryDeleteAction() {
    final Future<void> Function()? retry = _retryDelete;
    if (retry == null) {
      return;
    }
    unawaited(_runDelete(retry));
  }

  void _announceDeleted() {
    if (!mounted) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final String message = l10n.budgetsDeletedMessage;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Semantics(
            container: true,
            liveRegion: true,
            label: message,
            excludeSemantics: true,
            child: Text(message),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String month = _month;
    final AsyncValue<BudgetManagementData> data = ref.watch(
      budgetManagementDataProvider(month),
    );
    return AppScreenScaffold(
      title: l10n.budgetsTitle,
      showBackButton: true,
      actions: <Widget>[
        AppIconAction(
          key: const ValueKey<String>('budgets-add-button'),
          icon: Icons.add,
          label: l10n.budgetsAdd,
          onPressed: () => unawaited(_openAdd()),
        ),
      ],
      child: data.when(
        loading: () => const _BudgetsSkeleton(),
        error: (Object error, StackTrace stackTrace) => ScreenErrorState(
          title: l10n.budgetsLoadError,
          description: l10n.errorUnexpected,
          onRetry: () => ref.invalidate(budgetManagementDataProvider(month)),
        ),
        data: (BudgetManagementData data) => _buildContent(context, data),
      ),
    );
  }

  Widget _buildContent(BuildContext context, BudgetManagementData data) {
    final AppLocalizations l10n = context.l10n;
    if (data.overviews.isEmpty) {
      return EmptyState.full(
        icon: Icons.savings_outlined,
        title: l10n.budgetsEmptyTitle,
        description: l10n.budgetsEmptyDescription,
        primaryActionLabel: l10n.budgetsAdd,
        onPrimaryAction: () => unawaited(_openAdd()),
      );
    }
    final List<Widget> slivers = <Widget>[];
    if (_busy) {
      slivers.add(
        const SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2)),
      );
    }
    if (_deleteError != null) {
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
              message: l10n.budgetsDeleteError,
              onRetry: _retryDeleteAction,
            ),
          ),
        ),
      );
    }
    slivers
      ..add(
        SliverPadding(
          padding: const EdgeInsets.only(top: SaldovoSpacing.sm),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((
              BuildContext context,
              int index,
            ) {
              final BudgetOverview overview = data.overviews[index];
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SaldovoSpacing.md,
                ),
                child: _BudgetRow(
                  key: ValueKey<String>('budget-row-${overview.categoryId}'),
                  overview: overview,
                  enabled: !_busy,
                  onTap: () => unawaited(_openEdit(overview)),
                  onAction: (_BudgetRowAction action) {
                    switch (action) {
                      case _BudgetRowAction.delete:
                        unawaited(_delete(overview));
                    }
                  },
                ),
              );
            }, childCount: data.overviews.length),
          ),
        ),
      )
      ..add(
        const SliverToBoxAdapter(child: SizedBox(height: SaldovoSpacing.xxl)),
      );
    return CustomScrollView(slivers: slivers);
  }
}

class _BudgetsSkeleton extends StatelessWidget {
  const _BudgetsSkeleton();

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

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({
    super.key,
    required this.overview,
    required this.enabled,
    required this.onTap,
    required this.onAction,
  });

  final BudgetOverview overview;
  final bool enabled;
  final VoidCallback onTap;
  final ValueChanged<_BudgetRowAction> onAction;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final bool over = overview.isOverBudget;
    final Color statusColor = over ? colors.accentText : colors.primary;
    final Color barColor = over ? colors.accent : colors.primary;
    final String budgetText = AppFormats.currencyCents(overview.budgetCents);
    final String actualText = AppFormats.currencyCents(
      overview.consumptionCents,
    );
    final String remainingText = AppFormats.currencyCents(
      overview.remainingCents,
    );
    final String percentText = AppFormats.percentInt(overview.percent);
    final String progressValueText = AppFormats.percentInt(
      (overview.barFraction * 100).round(),
    );
    final String semanticsLabel = <String>[
      overview.categoryName,
      if (overview.categoryArchived) l10n.categoriesArchivedBadge,
      '${l10n.budgetsBudgetLabel} '
          '${AppFormats.semanticCurrencyCents(overview.budgetCents)}',
      '${l10n.budgetsActualLabel} '
          '${AppFormats.semanticCurrencyCents(overview.consumptionCents)}',
      '${l10n.budgetsRemainingLabel} '
          '${AppFormats.semanticCurrencyCents(overview.remainingCents)}',
      '${l10n.budgetsPercentLabel} '
          '${percentText.replaceAll('\u00A0', ' ')}',
    ].join(', ');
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
              borderRadius: BorderRadius.zero,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: SaldovoSpacing.sm,
                  horizontal: SaldovoSpacing.xs,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ExcludeSemantics(
                      child: CategoryAvatar(
                        icon: overview.categoryIcon,
                        color: overview.categoryColor,
                      ),
                    ),
                    const SizedBox(width: SaldovoSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          ExcludeSemantics(
                            child: CategoryNameWithBadge(
                              name: overview.categoryName,
                              archived: overview.categoryArchived,
                            ),
                          ),
                          const SizedBox(height: SaldovoSpacing.xs),
                          Semantics(
                            key: ValueKey<String>(
                              'budget-progress-${overview.categoryId}',
                            ),
                            container: true,
                            role: SemanticsRole.progressBar,
                            label: l10n.budgetsProgressLabel,
                            value: progressValueText,
                            minValue: '0',
                            maxValue: '100',
                            child: ExcludeSemantics(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  SaldovoSizes.progressRadius,
                                ),
                                child: LinearProgressIndicator(
                                  key: ValueKey<String>(
                                    'budget-bar-${overview.categoryId}',
                                  ),
                                  value: overview.barFraction,
                                  minHeight: SaldovoSizes.progressHeight,
                                  backgroundColor: colors.surface2,
                                  color: barColor,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: SaldovoSpacing.xs),
                          ExcludeSemantics(
                            child: Wrap(
                              spacing: SaldovoSpacing.md,
                              runSpacing: SaldovoSpacing.xs,
                              children: <Widget>[
                                _Metric(
                                  label: l10n.budgetsBudgetLabel,
                                  value: budgetText,
                                ),
                                _Metric(
                                  label: l10n.budgetsActualLabel,
                                  value: actualText,
                                ),
                                _Metric(
                                  label: l10n.budgetsRemainingLabel,
                                  value: remainingText,
                                  valueColor: statusColor,
                                ),
                                _Metric(
                                  label: l10n.budgetsPercentLabel,
                                  value: percentText,
                                  valueColor: statusColor,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          PopupMenuButton<_BudgetRowAction>(
            key: ValueKey<String>('budget-overflow-${overview.categoryId}'),
            tooltip: l10n.actionMoreActions,
            enabled: enabled,
            icon: AppIcon(Icons.more_vert, color: colors.muted),
            onSelected: onAction,
            itemBuilder: (BuildContext context) =>
                <PopupMenuEntry<_BudgetRowAction>>[
                  PopupMenuItem<_BudgetRowAction>(
                    key: ValueKey<String>(
                      'budget-delete-${overview.categoryId}',
                    ),
                    value: _BudgetRowAction.delete,
                    child: Text(l10n.actionDelete),
                  ),
                ],
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: SaldovoTypography.amountSmall.copyWith(
              color: valueColor ?? colors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
