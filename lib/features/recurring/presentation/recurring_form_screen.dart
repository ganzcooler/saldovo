import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/domain/amount_input.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/ids/uuid_v7.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/time/wall_clock.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_inline_error.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/section_heading.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_presentation.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_presentation.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/recurring_rule.dart';
import '../domain/recurring_rule_validation.dart';
import 'recurring_sheets.dart';

DateTime _systemNow() => DateTime.now();

enum _IntervalPreset { monthly, custom, yearly }

/// Full-screen form to create or edit a recurring rule.
class RecurringFormScreen extends StatefulWidget {
  const RecurringFormScreen({
    super.key,
    this.initialRule,
    required this.accounts,
    required this.categories,
    required this.onSubmit,
    this.clock = _systemNow,
  });

  final RecurringRule? initialRule;
  final List<Account> accounts;
  final List<Category> categories;
  final Future<void> Function(RecurringRule rule) onSubmit;
  final DateTime Function() clock;

  @override
  State<RecurringFormScreen> createState() => _RecurringFormScreenState();
}

class _RecurringFormScreenState extends State<RecurringFormScreen> {
  late final TextEditingController _amountController;
  late final TextEditingController _titleController;
  late final TextEditingController _payeeController;
  late final TextEditingController _noteController;
  late final TextEditingController _dueDayController;
  late final TextEditingController _customIntervalController;

  final FocusNode _amountFocus = FocusNode(debugLabel: 'recurring-amount');
  final FocusNode _titleFocus = FocusNode(debugLabel: 'recurring-title');
  final FocusNode _accountFocus = FocusNode(debugLabel: 'recurring-account');
  final FocusNode _targetFocus = FocusNode(debugLabel: 'recurring-target');
  final FocusNode _categoryFocus = FocusNode(debugLabel: 'recurring-category');
  final FocusNode _payeeFocus = FocusNode(debugLabel: 'recurring-payee');
  final FocusNode _intervalFocus = FocusNode(debugLabel: 'recurring-interval');
  final FocusNode _startDateFocus = FocusNode(debugLabel: 'recurring-start');
  final FocusNode _anchorMonthFocus = FocusNode(
    debugLabel: 'recurring-anchor-month',
  );
  final FocusNode _dueDayFocus = FocusNode(debugLabel: 'recurring-due-day');
  final FocusNode _endDateFocus = FocusNode(debugLabel: 'recurring-end');

  late final String _draftId;
  late TransactionType _type;
  String? _accountId;
  String? _targetAccountId;
  String? _categoryId;
  late _IntervalPreset _intervalPreset;
  late int _anchorMonth;
  late DateTime _startDate;
  DateTime? _endDate;
  bool _dayTouched = false;
  bool _anchorMonthTouched = false;

  Map<RecurringField, RecurringError> _errors =
      <RecurringField, RecurringError>{};
  bool _saving = false;
  Object? _saveError;

  DateTime get _today => WallClock.dateOnly(widget.clock());

  bool get _creating => widget.initialRule == null;

  @override
  void initState() {
    super.initState();
    final RecurringRule? initial = widget.initialRule;
    _draftId = initial?.id ?? generateUuidV7();
    final DateTime today = _today;
    _type = initial?.type == TransactionType.adjustment
        ? TransactionType.expense
        : (initial?.type ?? TransactionType.expense);
    _accountId = initial?.accountId;
    if (_accountId == null || _accountById(_accountId) == null) {
      _accountId = _firstActiveAccountId();
    }
    _targetAccountId = initial?.targetAccountId;
    if (_type == TransactionType.transfer &&
        (_targetAccountId == null || _targetAccountId == _accountId)) {
      _targetAccountId = _firstActiveOtherAccount(_accountId);
    }
    _categoryId = initial?.categoryId;

    final DateTime parsedStart = initial == null
        ? today
        : (DateTime.tryParse(initial.startDate) ?? today);
    _startDate = WallClock.dateOnly(parsedStart);
    _endDate = initial?.endDate == null
        ? null
        : DateTime.tryParse(initial!.endDate!);
    _anchorMonth = initial?.anchorMonth ?? _startDate.month;
    final int anchorDay = initial?.anchorDay ?? _startDate.day;
    _dayTouched = initial != null;
    _anchorMonthTouched = initial != null;

    final int interval = initial?.intervalMonths ?? 1;
    _intervalPreset = switch (interval) {
      1 => _IntervalPreset.monthly,
      12 => _IntervalPreset.yearly,
      _ => _IntervalPreset.custom,
    };

    _amountController = TextEditingController(
      text: initial == null ? '' : formatAmountInput(initial.amountCents),
    );
    _titleController = TextEditingController(text: initial?.title ?? '');
    _payeeController = TextEditingController(text: initial?.payee ?? '');
    _noteController = TextEditingController(text: initial?.note ?? '');
    _dueDayController = TextEditingController(text: '$anchorDay');
    _customIntervalController = TextEditingController(
      text: interval == 1 || interval == 12 ? '2' : '$interval',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _payeeController.dispose();
    _noteController.dispose();
    _dueDayController.dispose();
    _customIntervalController.dispose();
    _amountFocus.dispose();
    _titleFocus.dispose();
    _accountFocus.dispose();
    _targetFocus.dispose();
    _categoryFocus.dispose();
    _payeeFocus.dispose();
    _intervalFocus.dispose();
    _startDateFocus.dispose();
    _anchorMonthFocus.dispose();
    _dueDayFocus.dispose();
    _endDateFocus.dispose();
    super.dispose();
  }

  Account? _accountById(String? id) {
    if (id == null) {
      return null;
    }
    for (final Account account in widget.accounts) {
      if (account.id == id) {
        return account;
      }
    }
    return null;
  }

  Category? _categoryById(String? id) {
    if (id == null) {
      return null;
    }
    for (final Category category in widget.categories) {
      if (category.id == id) {
        return category;
      }
    }
    return null;
  }

  String? _firstActiveAccountId() {
    for (final Account account in widget.accounts) {
      if (account.archivedAt == null) {
        return account.id;
      }
    }
    return null;
  }

  String? _firstActiveOtherAccount(String? excludedId) {
    for (final Account account in widget.accounts) {
      if (account.archivedAt == null && account.id != excludedId) {
        return account.id;
      }
    }
    return null;
  }

  int get _intervalMonths {
    return switch (_intervalPreset) {
      _IntervalPreset.monthly => 1,
      _IntervalPreset.yearly => 12,
      _IntervalPreset.custom =>
        int.tryParse(_customIntervalController.text.trim()) ?? 0,
    };
  }

  bool get _isTransfer => _type == TransactionType.transfer;

  void _clearError(RecurringField field) {
    if (!_errors.containsKey(field)) {
      return;
    }
    setState(() {
      _errors = Map<RecurringField, RecurringError>.of(_errors)..remove(field);
    });
  }

  String _errorMessage(RecurringError error, AppLocalizations l10n) {
    return switch (error) {
      RecurringError.typeInvalid => l10n.errorValidation,
      RecurringError.amountInvalid => l10n.captureAmountRequired,
      RecurringError.titleRequired => l10n.captureTitleRequired,
      RecurringError.accountRequired => l10n.captureAccountRequired,
      RecurringError.accountArchived => l10n.captureAccountArchived,
      RecurringError.targetRequired => l10n.captureTargetRequired,
      RecurringError.targetArchived => l10n.captureTargetArchived,
      RecurringError.targetSameAsSource => l10n.captureTargetSameAsSource,
      RecurringError.targetNotAllowed => l10n.errorValidation,
      RecurringError.categoryInvalid => l10n.recurringCategoryInvalid,
      RecurringError.categoryArchived => l10n.captureCategoryArchived,
      RecurringError.categoryNotAllowed => l10n.errorValidation,
      RecurringError.payeeNotAllowed => l10n.errorValidation,
      RecurringError.intervalInvalid => l10n.recurringIntervalInvalid,
      RecurringError.startDateInvalid => l10n.recurringStartDateInvalid,
      RecurringError.startDatePast => l10n.recurringStartDateInvalid,
      RecurringError.anchorMonthInvalid => l10n.recurringAnchorMonthInvalid,
      RecurringError.anchorDayInvalid => l10n.recurringDueDayInvalid,
      RecurringError.endDateInvalid => l10n.recurringEndDateInvalid,
    };
  }

  Widget? _errorWidget(RecurringField field, AppLocalizations l10n) {
    final RecurringError? error = _errors[field];
    if (error == null) {
      return null;
    }
    return AppInlineError(message: _errorMessage(error, l10n));
  }

  void _focusFirstError(Map<RecurringField, RecurringError> errors) {
    for (final RecurringField field in RecurringField.values) {
      if (!errors.containsKey(field)) {
        continue;
      }
      final FocusNode? node = switch (field) {
        RecurringField.type => _amountFocus,
        RecurringField.amount => _amountFocus,
        RecurringField.title => _titleFocus,
        RecurringField.account => _accountFocus,
        RecurringField.targetAccount => _targetFocus,
        RecurringField.category => _categoryFocus,
        RecurringField.payee => _payeeFocus,
        RecurringField.interval =>
          _intervalPreset == _IntervalPreset.custom ? _intervalFocus : null,
        RecurringField.startDate => _startDateFocus,
        RecurringField.anchorMonth => _anchorMonthFocus,
        RecurringField.anchorDay => _dueDayFocus,
        RecurringField.endDate => _endDateFocus,
      };
      node?.requestFocus();
      return;
    }
  }

  void _applyType(TransactionType next) {
    if (next == _type) {
      return;
    }
    setState(() {
      final bool wasTransfer = _type == TransactionType.transfer;
      _type = next;
      _errors = <RecurringField, RecurringError>{};
      _saveError = null;
      if (next == TransactionType.transfer) {
        _categoryId = null;
        _payeeController.clear();
        if (_targetAccountId == null || _targetAccountId == _accountId) {
          _targetAccountId = _firstActiveOtherAccount(_accountId);
        }
      } else if (wasTransfer) {
        _targetAccountId = null;
      }
    });
  }

  Future<void> _pickAccount({required bool target}) async {
    final AppLocalizations l10n = context.l10n;
    final String title = target
        ? l10n.captureTargetSheetTitle
        : (_isTransfer
              ? l10n.captureSourceSheetTitle
              : l10n.captureAccountSheetTitle);
    final String emptyTitle = target
        ? l10n.captureTargetSheetTitle
        : l10n.recurringNoActiveAccountsTitle;
    final String emptyDescription = target
        ? l10n.captureOnlyOneAccountHint
        : l10n.recurringNoActiveAccountsDescription;
    final String? picked = await showRecurringAccountSheet(
      context: context,
      title: title,
      accounts: widget.accounts,
      selectedId: target ? _targetAccountId : _accountId,
      emptyTitle: emptyTitle,
      emptyDescription: emptyDescription,
      excludeAccountId: target ? _accountId : null,
      returnFocusTo: target ? _targetFocus : _accountFocus,
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() {
      if (target) {
        _targetAccountId = picked;
        _errors = Map<RecurringField, RecurringError>.of(_errors)
          ..remove(RecurringField.targetAccount);
      } else {
        _accountId = picked;
        _errors = Map<RecurringField, RecurringError>.of(_errors)
          ..remove(RecurringField.account);
        if (_isTransfer && _targetAccountId == _accountId) {
          _targetAccountId = _firstActiveOtherAccount(_accountId);
        }
      }
    });
  }

  Future<void> _pickCategory() async {
    final RecurringCategorySelection? selection =
        await showRecurringCategorySheet(
          context: context,
          categories: widget.categories,
          selectedId: _categoryId,
          returnFocusTo: _categoryFocus,
        );
    if (!mounted || selection == null) {
      return;
    }
    setState(() {
      _categoryId = selection.categoryId;
      _errors = Map<RecurringField, RecurringError>.of(_errors)
        ..remove(RecurringField.category);
    });
  }

  Future<void> _pickAnchorMonth() async {
    final int? picked = await showRecurringAnchorMonthSheet(
      context: context,
      selectedMonth: _anchorMonth,
      returnFocusTo: _anchorMonthFocus,
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() {
      _anchorMonth = picked;
      _anchorMonthTouched = true;
      _errors = Map<RecurringField, RecurringError>.of(_errors)
        ..remove(RecurringField.anchorMonth);
    });
  }

  Future<void> _pickStartDate() async {
    final DateTime today = _today;
    final DateTime initialDate = _startDate.isBefore(today)
        ? today
        : _startDate;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: DateTime(2100, 12, 31),
      helpText: context.l10n.recurringStartDateLabel,
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() {
      _startDate = WallClock.dateOnly(picked);
      if (!_dayTouched) {
        _dueDayController.text = '${_startDate.day}';
      }
      if (!_anchorMonthTouched) {
        _anchorMonth = _startDate.month;
      }
      _errors = Map<RecurringField, RecurringError>.of(_errors)
        ..remove(RecurringField.startDate);
    });
  }

  Future<void> _pickEndDate() async {
    final DateTime initialDate =
        _endDate != null && !_endDate!.isBefore(_startDate)
        ? _endDate!
        : _startDate;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: _startDate,
      lastDate: DateTime(2100, 12, 31),
      helpText: context.l10n.recurringEndDateLabel,
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() {
      _endDate = WallClock.dateOnly(picked);
      _errors = Map<RecurringField, RecurringError>.of(_errors)
        ..remove(RecurringField.endDate);
    });
  }

  void _clearEndDate() {
    setState(() {
      _endDate = null;
      _errors = Map<RecurringField, RecurringError>.of(_errors)
        ..remove(RecurringField.endDate);
    });
  }

  ({RecurringField field, RecurringError error})? _mapValidationFailure(
    String? field,
  ) {
    final RecurringField? mappedField;
    final RecurringError? mappedError;
    switch (field) {
      case 'type':
        mappedField = RecurringField.type;
        mappedError = RecurringError.typeInvalid;
      case 'amount':
        mappedField = RecurringField.amount;
        mappedError = RecurringError.amountInvalid;
      case 'title':
        mappedField = RecurringField.title;
        mappedError = RecurringError.titleRequired;
      case 'account':
        mappedField = RecurringField.account;
        mappedError = RecurringError.accountRequired;
      case 'accountArchived':
        mappedField = RecurringField.account;
        mappedError = RecurringError.accountArchived;
      case 'targetAccount':
        mappedField = RecurringField.targetAccount;
        mappedError = RecurringError.targetRequired;
      case 'targetAccountArchived':
        mappedField = RecurringField.targetAccount;
        mappedError = RecurringError.targetArchived;
      case 'targetSameAsSource':
        mappedField = RecurringField.targetAccount;
        mappedError = RecurringError.targetSameAsSource;
      case 'targetNotAllowed':
        mappedField = RecurringField.targetAccount;
        mappedError = RecurringError.targetNotAllowed;
      case 'category':
        mappedField = RecurringField.category;
        mappedError = RecurringError.categoryInvalid;
      case 'categoryArchived':
        mappedField = RecurringField.category;
        mappedError = RecurringError.categoryArchived;
      case 'categoryNotAllowed':
        mappedField = RecurringField.category;
        mappedError = RecurringError.categoryNotAllowed;
      case 'payee':
        mappedField = RecurringField.payee;
        mappedError = RecurringError.payeeNotAllowed;
      case 'intervalMonths':
        mappedField = RecurringField.interval;
        mappedError = RecurringError.intervalInvalid;
      case 'startDate':
        mappedField = RecurringField.startDate;
        mappedError = RecurringError.startDateInvalid;
      case 'anchorMonth':
        mappedField = RecurringField.anchorMonth;
        mappedError = RecurringError.anchorMonthInvalid;
      case 'anchorDay':
        mappedField = RecurringField.anchorDay;
        mappedError = RecurringError.anchorDayInvalid;
      case 'endDate':
        mappedField = RecurringField.endDate;
        mappedError = RecurringError.endDateInvalid;
      default:
        return null;
    }
    return (field: mappedField, error: mappedError);
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final DateTime now = widget.clock();
    final String startDateString = WallClock.formatDate(_startDate);
    final int? parsedAmount = parseAmountToCents(_amountController.text);
    final int interval = _intervalMonths;
    final int anchorMonth = interval > 1 ? _anchorMonth : _startDate.month;
    final int? parsedDay = int.tryParse(_dueDayController.text.trim());
    final Account? account = _accountById(_accountId);
    final Account? target = _accountById(_targetAccountId);
    final Category? category = _categoryById(_categoryId);
    final String? payee = _isTransfer
        ? null
        : _trimmedOrNull(_payeeController.text);
    final String? note = _trimmedOrNull(_noteController.text);
    final RecurringRule draft = RecurringRule(
      id: _draftId,
      type: _type,
      amountCents: parsedAmount ?? 0,
      accountId: _accountId ?? '',
      targetAccountId: _isTransfer ? _targetAccountId : null,
      categoryId: _isTransfer ? null : _categoryId,
      title: _titleController.text,
      payee: payee,
      note: note,
      intervalMonths: interval,
      startDate: startDateString,
      anchorMonth: anchorMonth,
      anchorDay: parsedDay ?? 0,
      endDate: _endDate == null ? null : WallClock.formatDate(_endDate!),
      nextDueDate: widget.initialRule?.nextDueDate ?? startDateString,
      lastHandledDate: widget.initialRule?.lastHandledDate,
      paused: widget.initialRule?.paused ?? false,
      deletedAt: widget.initialRule?.deletedAt,
    );
    final Map<RecurringField, RecurringError> errors = validateRecurringRule(
      rule: draft,
      now: now,
      creating: _creating,
      accountExists: account != null,
      targetAccountExists: target != null || _targetAccountId == null,
      categoryExists: category != null || _categoryId == null,
      accountArchived: account?.archivedAt != null,
      targetAccountArchived: target?.archivedAt != null,
      categoryArchived: category?.archivedAt != null,
    );
    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _saveError = null;
      });
      _focusFirstError(errors);
      return;
    }
    final RecurringRule rule = draft.copyWith(
      amountCents: parsedAmount!,
      title: draft.title.trim(),
    );
    setState(() {
      _saving = true;
      _saveError = null;
      _errors = <RecurringField, RecurringError>{};
    });
    try {
      await widget.onSubmit(rule);
      if (mounted) {
        setState(() => _saving = false);
      }
    } on ValidationFailure catch (failure) {
      if (!mounted) {
        return;
      }
      final ({RecurringField field, RecurringError error})? mapped =
          _mapValidationFailure(failure.field);
      if (mapped == null) {
        setState(() {
          _saving = false;
          _saveError = failure;
        });
        return;
      }
      final Map<RecurringField, RecurringError> failureErrors =
          <RecurringField, RecurringError>{mapped.field: mapped.error};
      setState(() {
        _saving = false;
        _errors = failureErrors;
      });
      _focusFirstError(failureErrors);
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

  static String? _trimmedOrNull(String value) {
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Account? account = _accountById(_accountId);
    final Account? target = _accountById(_targetAccountId);
    final Category? category = _categoryById(_categoryId);
    return AppScreenScaffold(
      title: _creating ? l10n.recurringCreateTitle : l10n.recurringEditTitle,
      showBackButton: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          SaldovoSpacing.md,
          SaldovoSpacing.xs,
          SaldovoSpacing.md,
          SaldovoSpacing.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (_saveError != null) ...<Widget>[
              ErrorBanner(
                message: appErrorMessage(_saveError!, l10n),
                onRetry: () => unawaited(_save()),
              ),
              const SizedBox(height: SaldovoSpacing.md),
            ],
            SectionHeading(l10n.recurringTypeLabel),
            const SizedBox(height: SaldovoSpacing.xs),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<TransactionType>(
                key: const ValueKey<String>('recurring-type-selector'),
                segments: <ButtonSegment<TransactionType>>[
                  ButtonSegment<TransactionType>(
                    value: TransactionType.expense,
                    label: Text(l10n.transactionTypeExpense),
                  ),
                  ButtonSegment<TransactionType>(
                    value: TransactionType.income,
                    label: Text(l10n.transactionTypeIncome),
                  ),
                  ButtonSegment<TransactionType>(
                    value: TransactionType.transfer,
                    label: Text(l10n.transactionTypeTransfer),
                  ),
                ],
                selected: <TransactionType>{_type},
                onSelectionChanged: (Set<TransactionType> selection) {
                  if (selection.isEmpty) {
                    return;
                  }
                  _applyType(selection.first);
                },
              ),
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            TextField(
              key: const ValueKey<String>('recurring-amount-field'),
              controller: _amountController,
              focusNode: _amountFocus,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.next,
              style: SaldovoTypography.amountLarge.copyWith(
                color: context.saldovoColors.ink,
              ),
              decoration: InputDecoration(
                labelText: l10n.captureAmountLabel,
                prefixText: '${AppFormats.euroSymbol} ',
                error: _errorWidget(RecurringField.amount, l10n),
              ),
              onChanged: (_) => _clearError(RecurringField.amount),
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            TextField(
              key: const ValueKey<String>('recurring-title-field'),
              controller: _titleController,
              focusNode: _titleFocus,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.captureTitleLabel,
                hintText: l10n.captureTitleHint,
                error: _errorWidget(RecurringField.title, l10n),
              ),
              onChanged: (_) => _clearError(RecurringField.title),
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            if (_isTransfer) ...<Widget>[
              _RecurringPickerField(
                key: const ValueKey<String>('recurring-account-row'),
                focusNode: _accountFocus,
                label: l10n.captureSourceLabel,
                value: account?.name ?? l10n.captureAccountRequired,
                placeholder: account == null,
                archivedBadge: account?.archivedAt != null
                    ? const ArchivedBadge()
                    : null,
                error: _errorWidget(RecurringField.account, l10n),
                onTap: () => unawaited(_pickAccount(target: false)),
              ),
              const SizedBox(height: SaldovoSpacing.md),
              _RecurringPickerField(
                key: const ValueKey<String>('recurring-target-row'),
                focusNode: _targetFocus,
                label: l10n.captureTargetLabel,
                value: target?.name ?? l10n.captureTargetPlaceholder,
                placeholder: target == null,
                archivedBadge: target?.archivedAt != null
                    ? const ArchivedBadge()
                    : null,
                error: _errorWidget(RecurringField.targetAccount, l10n),
                onTap: () => unawaited(_pickAccount(target: true)),
              ),
            ] else ...<Widget>[
              _RecurringPickerField(
                key: const ValueKey<String>('recurring-account-row'),
                focusNode: _accountFocus,
                label: l10n.captureAccountLabel,
                value: account?.name ?? l10n.captureAccountRequired,
                placeholder: account == null,
                leading: account == null
                    ? null
                    : AppIcon(
                        account.icon.iconData,
                        size: SaldovoSizes.iconSmall,
                        color: context.saldovoColors.primary,
                      ),
                archivedBadge: account?.archivedAt != null
                    ? const ArchivedBadge()
                    : null,
                error: _errorWidget(RecurringField.account, l10n),
                onTap: () => unawaited(_pickAccount(target: false)),
              ),
              const SizedBox(height: SaldovoSpacing.md),
              _RecurringPickerField(
                key: const ValueKey<String>('recurring-category-row'),
                focusNode: _categoryFocus,
                label: l10n.captureCategoryLabel,
                value: category?.name ?? l10n.captureWithoutCategory,
                placeholder: category == null,
                leading: category == null
                    ? null
                    : CategoryAvatar(
                        icon: category.icon,
                        color: category.color,
                      ),
                archivedBadge: category?.archivedAt != null
                    ? const CategoryArchivedBadge()
                    : null,
                error: _errorWidget(RecurringField.category, l10n),
                onTap: () => unawaited(_pickCategory()),
              ),
              const SizedBox(height: SaldovoSpacing.md),
              TextField(
                key: const ValueKey<String>('recurring-payee-field'),
                controller: _payeeController,
                focusNode: _payeeFocus,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.capturePayeeLabel,
                  error: _errorWidget(RecurringField.payee, l10n),
                ),
                onChanged: (_) => _clearError(RecurringField.payee),
              ),
            ],
            const SizedBox(height: SaldovoSpacing.md),
            TextField(
              key: const ValueKey<String>('recurring-note-field'),
              controller: _noteController,
              maxLines: 2,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(labelText: l10n.captureNoteLabel),
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            SectionHeading(l10n.recurringScheduleHeading),
            const SizedBox(height: SaldovoSpacing.sm),
            _FieldLabel(l10n.recurringIntervalLabel),
            const SizedBox(height: SaldovoSpacing.xs),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<_IntervalPreset>(
                key: const ValueKey<String>('recurring-interval-selector'),
                segments: <ButtonSegment<_IntervalPreset>>[
                  ButtonSegment<_IntervalPreset>(
                    value: _IntervalPreset.monthly,
                    label: Text(l10n.recurringIntervalMonthly),
                  ),
                  ButtonSegment<_IntervalPreset>(
                    value: _IntervalPreset.custom,
                    label: Text(l10n.recurringIntervalCustomOption),
                  ),
                  ButtonSegment<_IntervalPreset>(
                    value: _IntervalPreset.yearly,
                    label: Text(l10n.recurringIntervalYearly),
                  ),
                ],
                selected: <_IntervalPreset>{_intervalPreset},
                onSelectionChanged: (Set<_IntervalPreset> selection) {
                  if (selection.isEmpty) {
                    return;
                  }
                  setState(() {
                    _intervalPreset = selection.first;
                    if (_intervalPreset == _IntervalPreset.monthly) {
                      _anchorMonth = _startDate.month;
                    } else if (!_anchorMonthTouched) {
                      _anchorMonth = _startDate.month;
                    }
                    _errors = Map<RecurringField, RecurringError>.of(_errors)
                      ..remove(RecurringField.interval);
                  });
                },
              ),
            ),
            if (_intervalPreset == _IntervalPreset.custom) ...<Widget>[
              const SizedBox(height: SaldovoSpacing.sm),
              TextField(
                key: const ValueKey<String>('recurring-custom-interval-field'),
                controller: _customIntervalController,
                focusNode: _intervalFocus,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.recurringCustomIntervalLabel,
                ),
                onChanged: (_) => setState(() {
                  _errors = Map<RecurringField, RecurringError>.of(_errors)
                    ..remove(RecurringField.interval);
                }),
              ),
            ],
            if (_errors[RecurringField.interval] != null)
              Padding(
                padding: const EdgeInsets.only(top: SaldovoSpacing.xxs),
                child: _errorWidget(RecurringField.interval, l10n)!,
              ),
            const SizedBox(height: SaldovoSpacing.md),
            if (_intervalMonths > 1) ...<Widget>[
              _RecurringPickerField(
                key: const ValueKey<String>('recurring-anchor-month-row'),
                focusNode: _anchorMonthFocus,
                label: l10n.recurringAnchorMonthLabel,
                value: AppFormats.monthName(DateTime(2000, _anchorMonth, 1)),
                error: _errorWidget(RecurringField.anchorMonth, l10n),
                onTap: () => unawaited(_pickAnchorMonth()),
              ),
              const SizedBox(height: SaldovoSpacing.md),
            ],
            TextField(
              key: const ValueKey<String>('recurring-due-day-field'),
              controller: _dueDayController,
              focusNode: _dueDayFocus,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.recurringDueDayLabel,
                helperText: l10n.recurringDueDayHint,
                error: _errorWidget(RecurringField.anchorDay, l10n),
              ),
              onChanged: (_) {
                _dayTouched = true;
                _clearError(RecurringField.anchorDay);
              },
            ),
            const SizedBox(height: SaldovoSpacing.md),
            if (_creating)
              _RecurringPickerField(
                key: const ValueKey<String>('recurring-start-date-row'),
                focusNode: _startDateFocus,
                label: l10n.recurringStartDateLabel,
                value: AppFormats.date(_startDate),
                error: _errorWidget(RecurringField.startDate, l10n),
                onTap: () => unawaited(_pickStartDate()),
              )
            else
              _RecurringPickerField(
                key: const ValueKey<String>('recurring-start-date-readonly'),
                focusNode: _startDateFocus,
                label: l10n.recurringStartDateLabel,
                value: AppFormats.date(_startDate),
                helperText: l10n.recurringStartDateFixedHint,
                trailingIcon: Icons.lock_outline,
                error: _errorWidget(RecurringField.startDate, l10n),
              ),
            const SizedBox(height: SaldovoSpacing.md),
            _RecurringPickerField(
              key: const ValueKey<String>('recurring-end-date-row'),
              focusNode: _endDateFocus,
              label: l10n.recurringEndDateLabel,
              value: _endDate == null
                  ? l10n.recurringNoEndDate
                  : AppFormats.date(_endDate!),
              placeholder: _endDate == null,
              error: _errorWidget(RecurringField.endDate, l10n),
              onTap: () => unawaited(_pickEndDate()),
            ),
            if (_endDate != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const ValueKey<String>('recurring-end-date-clear'),
                  onPressed: _clearEndDate,
                  child: Text(l10n.recurringClearEndDate),
                ),
              ),
            const SizedBox(height: SaldovoSpacing.xl),
            FilledButton(
              key: const ValueKey<String>('recurring-save-button'),
              onPressed: _saving ? null : () => unawaited(_save()),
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
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: SaldovoTypography.rowDetail.copyWith(
        color: context.saldovoColors.muted,
      ),
    );
  }
}

class _RecurringPickerField extends StatelessWidget {
  const _RecurringPickerField({
    super.key,
    required this.focusNode,
    required this.label,
    required this.value,
    this.placeholder = false,
    this.leading,
    this.archivedBadge,
    this.helperText,
    this.trailingIcon = Icons.expand_more,
    this.error,
    this.onTap,
  });

  final FocusNode focusNode;
  final String label;
  final String value;
  final bool placeholder;
  final Widget? leading;
  final Widget? archivedBadge;
  final String? helperText;
  final IconData trailingIcon;
  final Widget? error;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final String semanticsLabel = <String>[
      label,
      value,
      ?helperText,
      if (error != null) context.l10n.errorValidation,
    ].join(', ');
    final Widget content = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: SaldovoSpacing.md,
        vertical: SaldovoSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: onTap == null ? colors.surface2 : colors.surface,
        borderRadius: BorderRadius.circular(SaldovoRadii.field),
        border: Border.all(
          color: error != null ? colors.negative : colors.muted,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (leading != null) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(top: SaldovoSpacing.xxs),
              child: leading!,
            ),
            const SizedBox(width: SaldovoSpacing.sm),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  label,
                  style: SaldovoTypography.rowDetail.copyWith(
                    color: colors.muted,
                  ),
                ),
                const SizedBox(height: SaldovoSpacing.xxs),
                Wrap(
                  spacing: SaldovoSpacing.xs,
                  runSpacing: SaldovoSpacing.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      value,
                      style: SaldovoTypography.rowTitle.copyWith(
                        color: placeholder ? colors.muted : colors.ink,
                      ),
                    ),
                    ?archivedBadge,
                  ],
                ),
                if (helperText != null) ...<Widget>[
                  const SizedBox(height: SaldovoSpacing.xxs),
                  Text(
                    helperText!,
                    style: SaldovoTypography.rowDetail.copyWith(
                      color: colors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: SaldovoSpacing.xs),
          Padding(
            padding: const EdgeInsets.only(top: SaldovoSpacing.xxs),
            child: AppIcon(
              trailingIcon,
              size: SaldovoSizes.iconSmall,
              color: onTap == null ? colors.faint : colors.muted,
            ),
          ),
        ],
      ),
    );
    final Widget field = onTap == null
        ? Semantics(
            container: true,
            label: semanticsLabel,
            excludeSemantics: true,
            child: content,
          )
        : AppTappable(
            focusNode: focusNode,
            semanticsLabel: semanticsLabel,
            excludeSemantics: true,
            borderRadius: BorderRadius.circular(SaldovoRadii.field),
            onTap: onTap,
            child: content,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        field,
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: SaldovoSpacing.xxs),
            child: error,
          ),
      ],
    );
  }
}
