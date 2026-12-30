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

mixin _BudgetAmountSheet<T extends StatefulWidget> on State<T> {
  late final TextEditingController _amountController;
  final FocusNode _amountFocus = FocusNode(debugLabel: 'budget-amount');
  bool _amountInvalid = false;
  bool _saving = false;
  Object? _saveError;

  String? get _categoryId;

  FocusNode? get _categoryErrorFocus => null;

  void _setCategoryInvalid(bool invalid);

  BudgetRepository get _repository;

  DateTime Function() get _clock;

  void _initAmount(String text) {
    _amountController = TextEditingController(text: text);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  Widget _buildErrorBanner(BuildContext context) {
    final Object? error = _saveError;
    if (error == null) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ErrorBanner(
          message: appErrorMessage(error, context.l10n),
          onRetry: () => unawaited(_submit()),
        ),
        const SizedBox(height: SaldovoSpacing.md),
      ],
    );
  }

  Widget _buildAmountField(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return TextField(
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
    );
  }

  Widget _buildSaveButton(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return FilledButton(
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
    );
  }

  Future<void> _submit() async {
    if (_saving) {
      return;
    }
    final String? categoryId = _categoryId;
    final int? parsed = parseAmountToCents(_amountController.text);
    final bool categoryInvalid = categoryId == null;
    final bool amountInvalid = parsed == null || parsed <= 0;
    if (categoryInvalid || amountInvalid) {
      setState(() {
        _setCategoryInvalid(categoryInvalid);
        _amountInvalid = amountInvalid;
      });
      if (categoryInvalid) {
        _categoryErrorFocus?.requestFocus();
      } else if (amountInvalid) {
        _amountFocus.requestFocus();
      }
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
      _setCategoryInvalid(false);
      _amountInvalid = false;
    });
    try {
      await _repository.setCurrentAmount(
        categoryId: categoryId,
        amountCents: parsed,
        now: _clock(),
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
    } on Exception catch (error) {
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

class _AddBudgetSheetState extends State<_AddBudgetSheet>
    with _BudgetAmountSheet<_AddBudgetSheet> {
  final FocusNode _firstCategoryFocus = FocusNode(
    debugLabel: 'budget-category-first',
  );
  String? _selectedCategoryId;
  bool _categoryInvalid = false;

  @override
  String? get _categoryId => _selectedCategoryId;

  @override
  FocusNode? get _categoryErrorFocus => _firstCategoryFocus;

  @override
  void _setCategoryInvalid(bool invalid) {
    _categoryInvalid = invalid;
  }

  @override
  BudgetRepository get _repository => widget.repository;

  @override
  DateTime Function() get _clock => widget.clock;

  @override
  void initState() {
    super.initState();
    _initAmount('');
  }

  @override
  void dispose() {
    _firstCategoryFocus.dispose();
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
        _buildErrorBanner(context),
        SectionHeading(l10n.budgetsCategoryLabel),
        const SizedBox(height: SaldovoSpacing.xs),
        for (int index = 0; index < widget.availableCategories.length; index++)
          _CategoryChoice(
            key: ValueKey<String>(
              'budget-add-category-${widget.availableCategories[index].id}',
            ),
            category: widget.availableCategories[index],
            focusNode: index == 0 ? _firstCategoryFocus : null,
            selected:
                _selectedCategoryId == widget.availableCategories[index].id,
            onTap: () {
              setState(() {
                _selectedCategoryId = widget.availableCategories[index].id;
                _categoryInvalid = false;
              });
            },
          ),
        if (_categoryInvalid) ...<Widget>[
          const SizedBox(height: SaldovoSpacing.xxs),
          AppInlineError(message: l10n.budgetsCategoryRequired),
        ],
        const SizedBox(height: SaldovoSpacing.lg),
        _buildAmountField(context),
        const SizedBox(height: SaldovoSpacing.xl),
        _buildSaveButton(context),
      ],
    );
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

class _EditBudgetSheetState extends State<_EditBudgetSheet>
    with _BudgetAmountSheet<_EditBudgetSheet> {
  @override
  String? get _categoryId => widget.overview.categoryId;

  @override
  void _setCategoryInvalid(bool invalid) {}

  @override
  BudgetRepository get _repository => widget.repository;

  @override
  DateTime Function() get _clock => widget.clock;

  @override
  void initState() {
    super.initState();
    _initAmount(formatAmountInput(widget.overview.budgetCents));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _buildErrorBanner(context),
        SectionHeading(l10n.budgetsCategoryLabel),
        const SizedBox(height: SaldovoSpacing.xs),
        _FixedCategoryRow(overview: widget.overview),
        const SizedBox(height: SaldovoSpacing.lg),
        _buildAmountField(context),
        const SizedBox(height: SaldovoSpacing.xl),
        _buildSaveButton(context),
      ],
    );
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
    this.focusNode,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return AppTappable(
      semanticsLabel: category.name,
      selected: selected,
      excludeSemantics: true,
      focusNode: focusNode,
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
            CategoryAvatar(icon: category.icon, color: category.color),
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
            CategoryAvatar(
              icon: overview.categoryIcon,
              color: overview.categoryColor,
            ),
            const SizedBox(width: SaldovoSpacing.sm),
            Expanded(
              child: CategoryNameWithBadge(
                name: overview.categoryName,
                archived: overview.categoryArchived,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
