import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/domain/name_key.dart';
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
import '../../../core/widgets/app_modal.dart';
import '../../recurring/data/recurring_repository_provider.dart';
import '../../recurring/domain/recurring_archive_impact.dart';
import '../../recurring/presentation/recurring_queries.dart';
import '../data/category_repository_provider.dart';
import '../domain/category.dart';
import 'category_presentation.dart';
import 'category_queries.dart';

DateTime _systemNow() => DateTime.now();

enum _CategoriesRowAction { archive, restore }

/// Category management: active and archived categories, alphabetical by
/// German name. There is no delete and no drag-and-drop.
class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key, this.clock = _systemNow});

  final DateTime Function() clock;

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  Object? _actionError;
  Future<void> Function()? _retryAction;
  bool _busy = false;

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
      container.invalidate(allCategoriesProvider);
      container.invalidate(activeCategoriesProvider);
      container.invalidate(recurringListDataProvider);
      if (!mounted) {
        return true;
      }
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

  Future<int> _affectedRecurringRules(String categoryId) async {
    try {
      final rules = await ref.read(recurringRepositoryProvider).getAll();
      return countActiveRecurringRulesAffectedByCategoryArchive(
        rules,
        categoryId,
      );
    } on Object {
      return 0;
    }
  }

  Future<void> _archive(Category category) async {
    final AppLocalizations l10n = context.l10n;
    final int affectedRules = await _affectedRecurringRules(category.id);
    if (!mounted) {
      return;
    }
    final TextStyle textStyle = SaldovoTypography.body.copyWith(
      color: context.saldovoColors.ink,
    );
    final bool? confirmed = await showAppDialog<bool>(
      context: context,
      title: l10n.categoriesArchiveDialogTitle,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(l10n.categoriesArchiveDialogBody, style: textStyle),
          const SizedBox(height: SaldovoSpacing.xs),
          Text(
            l10n.recurringArchivePauseCount(affectedRules),
            style: textStyle,
          ),
        ],
      ),
      actions: <Widget>[
        Builder(
          builder: (BuildContext dialogContext) => TextButton(
            key: const ValueKey<String>('category-archive-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.actionCancel),
          ),
        ),
        Builder(
          builder: (BuildContext dialogContext) => FilledButton(
            key: const ValueKey<String>('category-archive-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.actionArchive),
          ),
        ),
      ],
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await _runAction(() async {
      await ref
          .read(categoryRepositoryProvider)
          .archive(id: category.id, archivedAt: widget.clock());
    });
  }

  Future<void> _restore(Category category) async {
    await _runAction(() async {
      await ref.read(categoryRepositoryProvider).restore(id: category.id);
    });
  }

  void _handleRowAction(_CategoriesRowAction action, Category category) {
    switch (action) {
      case _CategoriesRowAction.archive:
        unawaited(_archive(category));
      case _CategoriesRowAction.restore:
        unawaited(_restore(category));
    }
  }

  void _openCreate() {
    unawaited(const CategoryCreateRoute().push<void>(context));
  }

  void _openEdit(Category category) {
    unawaited(CategoryEditRoute(categoryId: category.id).push<void>(context));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<List<Category>> categoriesAsync = ref.watch(
      allCategoriesProvider,
    );
    return AppScreenScaffold(
      title: l10n.categoriesTitle,
      showBackButton: true,
      actions: <Widget>[
        AppIconAction(
          key: const ValueKey<String>('categories-create-button'),
          icon: Icons.add,
          label: l10n.categoriesCreate,
          onPressed: _openCreate,
        ),
      ],
      child: categoriesAsync.when(
        loading: () => const _CategoriesSkeleton(),
        error: (Object error, StackTrace stackTrace) => ScreenErrorState(
          title: l10n.categoriesLoadError,
          description: l10n.errorUnexpected,
          onRetry: () {
            ref.invalidate(allCategoriesProvider);
            ref.invalidate(activeCategoriesProvider);
          },
        ),
        data: (List<Category> categories) => _buildContent(context, categories),
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<Category> categories) {
    final AppLocalizations l10n = context.l10n;
    final List<Category> active =
        categories
            .where((Category category) => category.archivedAt == null)
            .toList(growable: false)
          ..sort(
            (Category a, Category b) => compareGermanNames(a.name, b.name),
          );
    final List<Category> archived =
        categories
            .where((Category category) => category.archivedAt != null)
            .toList(growable: false)
          ..sort(
            (Category a, Category b) => compareGermanNames(a.name, b.name),
          );

    if (categories.isEmpty) {
      return EmptyState.full(
        icon: Icons.sell_outlined,
        title: l10n.categoriesEmptyTitle,
        description: l10n.categoriesEmptyDescription,
        primaryActionLabel: l10n.categoriesCreate,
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
              icon: Icons.sell_outlined,
              title: l10n.categoriesOnlyArchivedTitle,
              description: l10n.categoriesOnlyArchivedDescription,
            ),
          ),
        ),
      );
    }
    void addSection(
      String title,
      List<Category> group, {
      required bool archived,
    }) {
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
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((
              BuildContext context,
              int index,
            ) {
              final Category category = group[index];
              return _CategoryRow(
                key: ValueKey<String>('category-row-${category.id}'),
                category: category,
                archived: archived,
                enabled: !_busy,
                onTap: () => _openEdit(category),
                onAction: (_CategoriesRowAction action) =>
                    _handleRowAction(action, category),
              );
            }, childCount: group.length),
          ),
        ),
      );
    }

    addSection(l10n.categoriesSectionActive, active, archived: false);
    addSection(l10n.categoriesSectionArchived, archived, archived: true);
    slivers.add(
      const SliverToBoxAdapter(child: SizedBox(height: SaldovoSpacing.xxl)),
    );
    return CustomScrollView(slivers: slivers);
  }
}

class _CategoriesSkeleton extends StatelessWidget {
  const _CategoriesSkeleton();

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

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    super.key,
    required this.category,
    required this.archived,
    required this.enabled,
    required this.onTap,
    required this.onAction,
  });

  final Category category;
  final bool archived;
  final bool enabled;
  final VoidCallback onTap;
  final ValueChanged<_CategoriesRowAction> onAction;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String semanticsLabel = <String>[
      category.name,
      if (archived) l10n.categoriesArchivedBadge,
    ].join(', ');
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
                child: Row(
                  children: <Widget>[
                    CategoryAvatar(icon: category.icon, color: category.color),
                    const SizedBox(width: SaldovoSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            category.name,
                            style: SaldovoTypography.rowTitle.copyWith(
                              color: colors.ink,
                            ),
                          ),
                          if (archived) ...<Widget>[
                            const SizedBox(height: SaldovoSpacing.xxs),
                            const CategoryArchivedBadge(),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          PopupMenuButton<_CategoriesRowAction>(
            key: ValueKey<String>('category-overflow-${category.id}'),
            tooltip: l10n.actionMoreActions,
            enabled: enabled,
            icon: AppIcon(Icons.more_vert, color: colors.muted),
            onSelected: onAction,
            itemBuilder: (BuildContext context) =>
                <PopupMenuEntry<_CategoriesRowAction>>[
                  if (!archived)
                    PopupMenuItem<_CategoriesRowAction>(
                      key: ValueKey<String>('category-archive-${category.id}'),
                      value: _CategoriesRowAction.archive,
                      child: Text(l10n.actionArchive),
                    ),
                  if (archived)
                    PopupMenuItem<_CategoriesRowAction>(
                      key: ValueKey<String>('category-restore-${category.id}'),
                      value: _CategoriesRowAction.restore,
                      child: Text(l10n.actionRestore),
                    ),
                ],
          ),
        ],
      ),
    );
  }
}
