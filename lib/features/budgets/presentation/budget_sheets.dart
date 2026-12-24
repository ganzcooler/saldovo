import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/domain/amount_input.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_inline_error.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/section_heading.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_presentation.dart';
import '../domain/budget_overview.dart';
import '../domain/budget_repository.dart';

DateTime _systemNow() => DateTime.now();

enum BudgetSheetOutcome { saved, manageCategories }

Future<BudgetSheetOutcome?> showAddBudgetSheet({
  required BuildContext context,
  required List<Category> activeCategories,
  required List<Category> availableCategories,
  required BudgetRepository repository,
  DateTime Function() clock = _systemNow,
  FocusNode? returnFocusTo,
}) {
  return showAppSheet<BudgetSheetOutcome>(
    context: context,
    title: context.l10n.budgetsAddSheetTitle,
    returnFocusTo: returnFocusTo,
    child: _AddBudgetSheet(
      activeCategories: activeCategories,
      availableCategories: availableCategories,
      repository: repository,
      clock: clock,
    ),
  );
}

Future<BudgetSheetOutcome?> showEditBudgetSheet({
  required BuildContext context,
  required BudgetOverview overview,
  required BudgetRepository repository,
  DateTime Function() clock = _systemNow,
  FocusNode? returnFocusTo,
}) {
  return showAppSheet<BudgetSheetOutcome>(
    context: context,
    title: context.l10n.budgetsEditSheetTitle,
    returnFocusTo: returnFocusTo,
    child: _EditBudgetSheet(
      overview: overview,
      repository: repository,
      clock: clock,
    ),
  );
}

class _AddBudgetSheet extends StatefulWidget {
  const _AddBudgetSheet({
    required this.activeCategories,
    required this.availableCategories,
    required this.repository,
    required this.clock,
  });

  final List<Category> activeCategories;
  final List<Category> availableCategories;
  final BudgetRepository repository;
  final DateTime Function() clock;

  @override
  State<_AddBudgetSheet> createState() => _AddBudgetSheetState();
}

class _AddBudgetSheetState extends State<_AddBudgetSheet> {
  final TextEditingController _amountController = TextEditingController();
  final FocusNode _amountFocus = FocusNode();
  String? _selectedCategoryId;
  bool _categoryInvalid = false;
  bool _amountInvalid = false;
  bool _saving = false;
  Object? _saveError;

  @override
  void dispose() {
    _amountController.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    if (widget.activeCategories.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _SheetHint(
            icon: Icons.sell_outlined,
            message: l10n.budgetsNoActiveCategories,
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const ValueKey<String>('budgets-manage-categories'),
              onPressed: () =>
                  Navigator.of(context)
                      .pop(BudgetSheetOutcome.manageCategories),
              child: Text(l10n.budgetsManageCategories),
            ),
          ),
        ],
      );
    }
    if (widget.availableCategories.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _SheetHint(
            icon: Icons.check_circle_outline,
            message: l10n.budgetsNoFreeCategories,
          ),
          const SizedBox(height: SaldovoSpacing.md),
          TextField(
            key: const ValueKey<String>('budget-amount-field'),
            enabled: false,
            decoration: InputDecoration(labelText: l10n.budgetsAmountLabel),
          ),
          const SizedBox(height: SaldovoSpacing.lg),
          OutlinedButton(
            key: const ValueKey<String>('budgets-add-close'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.actionClose),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (_saveError != null) ...<Widget>[
          ErrorBanner(
            message: appErrorMessage(_saveError!, l10n),
            onRetry: () => unawaited(_submit()),
          ),
          const SizedBox(height: SaldovoSpacing.md),
        ],
        SectionHeading(l10n.budgetsCategoryLabel),
        const SizedBox(height: SaldovoSpacing.xs),
        for (final Category category in widget.availableCategories)
          _CategoryChoice(
            key: ValueKey<String>('budget-add-category-${category.id}'),
            category: category,
            selected: _selectedCategoryId == category.id,
            onTap: () {
              setState(() {
                _selectedCategoryId = category.id;
                _categoryInvalid = false;
              });
            },
          ),
        if (_categoryInvalid) ...<Widget>[
          const SizedBox(height: SaldovoSpacing.xxs),
          AppInlineError(message: l10n.budgetsCategoryRequired),
        ],
        const SizedBox(height: SaldovoSpacing.lg),
        TextField(
          key: const ValueKey<String>('budget-amount-field'),
          controller: _amountController,
          focusNode: _amountFocus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: l10n.budgetsAmountLabel,
            error: _amountInvalid
                ? AppInlineError(message: l10n.budgetsAmountInvalid)
                : null,
          ),
          onChanged: (_) {
            if (_amountInvalid) {
              setState(() => _amountInvalid = false);
            }
          },
          onSubmitted: (_) => unawaited(_submit()),
        ),
        const SizedBox(height: SaldovoSpacing.xl),
        FilledButton(
          key: const ValueKey<String>('budget-save-button'),
          onPressed: _saving ? null : () => unawaited(_submit()),
          child: _saving
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: SaldovoSpacing.xs),
                    Text(l10n.actionSave),
                  ],
                )
              : Text(l10n.actionSave),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (_saving) {
      return;
    }
    final String? categoryId = _selectedCategoryId;
    final int? parsed = parseAmountToCents(_amountController.text);
    final bool categoryInvalid = categoryId == null;
    final bool amountInvalid = parsed == null || parsed <= 0;
    if (categoryInvalid || amountInvalid) {
      setState(() {
        _categoryInvalid = categoryInvalid;
        _amountInvalid = amountInvalid;
      });
      if (amountInvalid) {
        _amountFocus.requestFocus();
      }
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
      _categoryInvalid = false;
      _amountInvalid = false;
    });
    try {
      await widget.repository.setCurrentAmount(
        categoryId: categoryId,
        amountCents: parsed,
        now: widget.clock(),
      );
      if (mounted) {
        Navigator.of(context).pop(BudgetSheetOutcome.saved);
      }
    } on ValidationFailure catch (failure) {
      if (!mounted) {
        return;
      }
      if (failure.field == 'amountCents') {
        setState(() {
          _saving = false;
          _amountInvalid = true;
        });
        _amountFocus.requestFocus();
        return;
      }
      setState(() {
        _saving = false;
        _saveError = failure;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _saveError = error;
      });
    }
  }
}

class _EditBudgetSheet extends StatefulWidget {
  const _EditBudgetSheet({
    required this.overview,
    required this.repository,
    required this.clock,
  });

  final BudgetOverview overview;
  final BudgetRepository repository;
  final DateTime Function() clock;

  @override
  State<_EditBudgetSheet> createState() => _EditBudgetSheetState();
}

class _EditBudgetSheetState extends State<_EditBudgetSheet> {
  late final TextEditingController _amountController;
  final FocusNode _amountFocus = FocusNode();
  bool _amountInvalid = false;
  bool _saving = false;
  Object? _saveError;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: formatAmountInput(widget.overview.budgetCents),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (_saveError != null) ...<Widget>[
          ErrorBanner(
            message: appErrorMessage(_saveError!, l10n),
            onRetry: () => unawaited(_submit()),
          ),
          const SizedBox(height: SaldovoSpacing.md),
        ],
        SectionHeading(l10n.budgetsCategoryLabel),
        const SizedBox(height: SaldovoSpacing.xs),
        _FixedCategoryRow(overview: widget.overview),
        const SizedBox(height: SaldovoSpacing.lg),
        TextField(
          key: const ValueKey<String>('budget-amount-field'),
          controller: _amountController,
          focusNode: _amountFocus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: l10n.budgetsAmountLabel,
            error: _amountInvalid
                ? AppInlineError(message: l10n.budgetsAmountInvalid)
                : null,
          ),
          onChanged: (_) {
            if (_amountInvalid) {
              setState(() => _amountInvalid = false);
            }
          },
          onSubmitted: (_) => unawaited(_submit()),
        ),
        const SizedBox(height: SaldovoSpacing.xl),
        FilledButton(
          key: const ValueKey<String>('budget-save-button'),
          onPressed: _saving ? null : () => unawaited(_submit()),
          child: _saving
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: SaldovoSpacing.xs),
                    Text(l10n.actionSave),
                  ],
                )
              : Text(l10n.actionSave),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (_saving) {
      return;
    }
    final int? parsed = parseAmountToCents(_amountController.text);
    if (parsed == null || parsed <= 0) {
      setState(() => _amountInvalid = true);
      _amountFocus.requestFocus();
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
      _amountInvalid = false;
    });
    try {
      await widget.repository.setCurrentAmount(
        categoryId: widget.overview.categoryId,
        amountCents: parsed,
        now: widget.clock(),
      );
      if (mounted) {
        Navigator.of(context).pop(BudgetSheetOutcome.saved);
      }
    } on ValidationFailure catch (failure) {
      if (!mounted) {
        return;
      }
      if (failure.field == 'amountCents') {
        setState(() {
          _saving = false;
          _amountInvalid = true;
        });
        _amountFocus.requestFocus();
        return;
      }
      setState(() {
        _saving = false;
        _saveError = failure;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _saveError = error;
      });
    }
  }
}

class _SheetHint extends StatelessWidget {
  const _SheetHint({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: AppIcon(icon, size: 20, color: colors.muted),
        ),
        const SizedBox(width: SaldovoSpacing.xs),
        Expanded(
          child: Text(
            message,
            style: SaldovoTypography.body.copyWith(color: colors.ink),
          ),
        ),
      ],
    );
  }
}

class _CategoryChoice extends StatelessWidget {
  const _CategoryChoice({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return AppTappable(
      semanticsLabel: category.name,
      selected: selected,
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: SaldovoSizes.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: SaldovoSpacing.xs,
          vertical: SaldovoSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
          border: Border.all(
            color: selected ? colors.primary : colors.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: SaldovoSizes.settingsIconContainer,
              height: SaldovoSizes.settingsIconContainer,
              decoration: BoxDecoration(
                color: categoryColorValue(category.color),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: AppIcon(
                categoryIconData(category.icon),
                size: SaldovoSizes.iconSmall,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: SaldovoSpacing.sm),
            Expanded(
              child: Text(
                category.name,
                style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
              ),
            ),
            if (selected)
              AppIcon(
                Icons.check_circle,
                size: SaldovoSizes.iconSmall,
                color: colors.primary,
              ),
          ],
        ),
      ),
    );
  }
}

class _FixedCategoryRow extends StatelessWidget {
  const _FixedCategoryRow({required this.overview});

  final BudgetOverview overview;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String label = <String>[
      overview.categoryName,
      if (overview.categoryArchived) l10n.categoriesArchivedBadge,
    ].join(', ');
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: SaldovoSpacing.xs,
          vertical: SaldovoSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.surface2,
          borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: SaldovoSizes.settingsIconContainer,
              height: SaldovoSizes.settingsIconContainer,
              decoration: BoxDecoration(
                color: categoryColorValue(overview.categoryColor),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: AppIcon(
                categoryIconData(overview.categoryIcon),
                size: SaldovoSizes.iconSmall,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: SaldovoSpacing.sm),
            Expanded(
              child: Wrap(
                spacing: SaldovoSpacing.xs,
                runSpacing: SaldovoSpacing.xxs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    overview.categoryName,
                    style: SaldovoTypography.rowTitle.copyWith(
                      color: colors.ink,
                    ),
                  ),
                  if (overview.categoryArchived) const CategoryArchivedBadge(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
