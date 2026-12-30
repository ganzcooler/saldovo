import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/domain/amount_input.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/time/wall_clock.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/error_banner.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_presentation.dart';
import '../../accounts/presentation/account_queries.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_presentation.dart';
import '../../categories/presentation/category_queries.dart';
import '../domain/capture_rules.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import 'adjustment_editor_sheet.dart';
import 'capture_sheets.dart';
import 'transaction_presentation.dart';
import 'transaction_visuals.dart';

DateTime _systemNow() => DateTime.now();

sealed class TransactionDetailOutcome {
  const TransactionDetailOutcome();
}

final class TransactionDetailEdited extends TransactionDetailOutcome {
  const TransactionDetailEdited(this.transaction);

  final Transaction transaction;
}

final class TransactionDetailDeleted extends TransactionDetailOutcome {
  const TransactionDetailDeleted(this.id);

  final String id;
}

Future<TransactionDetailOutcome?> showTransactionDetailSheet({
  required BuildContext context,
  required Transaction transaction,
  required TransactionRepository repository,
  DateTime Function() clock = _systemNow,
}) {
  return showAppSheet<TransactionDetailOutcome>(
    context: context,
    title: context.l10n.transactionsDetailTitle,
    child: _TransactionDetailSheet(
      transaction: transaction,
      repository: repository,
      clock: clock,
    ),
  );
}

class _TransactionDetailSheet extends ConsumerStatefulWidget {
  const _TransactionDetailSheet({
    required this.transaction,
    required this.repository,
    required this.clock,
  });

  final Transaction transaction;
  final TransactionRepository repository;
  final DateTime Function() clock;

  @override
  ConsumerState<_TransactionDetailSheet> createState() =>
      _TransactionDetailSheetState();
}

class _TransactionDetailSheetState
    extends ConsumerState<_TransactionDetailSheet> {
  late Transaction _transaction;
  bool _editing = false;
  bool _loadingBalances = true;
  Object? _balanceError;
  Map<String, int> _balances = <String, int>{};
  Object? _actionError;
  bool _saving = false;
  bool _deleting = false;

  final FocusNode _amountFocus = FocusNode();
  final FocusNode _titleFocus = FocusNode();
  final FocusNode _categoryFocus = FocusNode();
  final FocusNode _accountFocus = FocusNode();
  final FocusNode _targetFocus = FocusNode();
  final FocusNode _dateFocus = FocusNode();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _payeeController;
  late final TextEditingController _noteController;
  String? _categoryId;
  String? _categoryError;
  String? _accountId;
  String? _targetAccountId;
  late DateTime _selectedDate;
  Map<CaptureField, CaptureError> _errors = <CaptureField, CaptureError>{};

  @override
  void initState() {
    super.initState();
    _transaction = widget.transaction;
    _titleController = TextEditingController(text: _transaction.title);
    _amountController = TextEditingController(
      text: formatAmountInput(_transaction.amountCents),
    );
    _payeeController = TextEditingController(text: _transaction.payee ?? '');
    _noteController = TextEditingController(text: _transaction.note ?? '');
    _resetEditState();
    unawaited(_loadBalances());
  }

  @override
  void dispose() {
    _amountFocus.dispose();
    _titleFocus.dispose();
    _categoryFocus.dispose();
    _accountFocus.dispose();
    _targetFocus.dispose();
    _dateFocus.dispose();
    _titleController.dispose();
    _amountController.dispose();
    _payeeController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _resetEditState() {
    final DateTime now = widget.clock();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final String existingDate = _transaction.occurredAt.length >= 10
        ? _transaction.occurredAt.substring(0, 10)
        : WallClock.formatDate(today);
    _selectedDate = DateTime.tryParse(existingDate) ?? today;
    _categoryId = _transaction.categoryId;
    _accountId = _transaction.accountId;
    _targetAccountId = _transaction.targetAccountId;
    _titleController.text = _transaction.title;
    _amountController.text = formatAmountInput(_transaction.amountCents);
    _payeeController.text = _transaction.payee ?? '';
    _noteController.text = _transaction.note ?? '';
    _errors = <CaptureField, CaptureError>{};
    _categoryError = null;
  }

  Future<void> _loadBalances() async {
    if (mounted) {
      setState(() {
        _loadingBalances = true;
        _balanceError = null;
      });
    }
    try {
      final List<RunningBalance> balances = await widget.repository
          .runningBalancesForPage(<String>[_transaction.id]);
      if (!mounted) {
        return;
      }
      setState(() {
        _balances = <String, int>{
          for (final RunningBalance balance in balances)
            balance.accountId: balance.balanceCents,
        };
        _loadingBalances = false;
      });
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingBalances = false;
        _balanceError = error;
      });
    }
  }

  String? _errorText(CaptureField field, AppLocalizations l10n) {
    final CaptureError? error = _errors[field];
    return error == null ? null : _captureErrorMessage(error, l10n);
  }

  String _captureErrorMessage(CaptureError error, AppLocalizations l10n) {
    return switch (error) {
      CaptureError.amountInvalid => l10n.captureAmountRequired,
      CaptureError.titleRequired => l10n.captureTitleRequired,
      CaptureError.accountRequired => l10n.captureAccountRequired,
      CaptureError.accountArchived => l10n.captureAccountArchived,
      CaptureError.targetRequired => l10n.captureTargetRequired,
      CaptureError.targetArchived => l10n.captureTargetArchived,
      CaptureError.targetSameAsSource => l10n.captureTargetSameAsSource,
      CaptureError.dateFuture => l10n.captureDateFuture,
    };
  }

  void _focusFirstError(Map<CaptureField, CaptureError> errors) {
    for (final CaptureField field in CaptureField.values) {
      if (!errors.containsKey(field)) {
        continue;
      }
      switch (field) {
        case CaptureField.amount:
          _amountFocus.requestFocus();
        case CaptureField.title:
          _titleFocus.requestFocus();
        case CaptureField.account:
          _accountFocus.requestFocus();
        case CaptureField.targetAccount:
          _targetFocus.requestFocus();
        case CaptureField.date:
          _dateFocus.requestFocus();
      }
      return;
    }
  }

  void _clearError(CaptureField field) {
    if (!_errors.containsKey(field)) {
      return;
    }
    setState(() {
      _errors = Map<CaptureField, CaptureError>.of(_errors)..remove(field);
    });
  }

  Future<void> _startEditAdjustment(Account? account) async {
    if (account == null || account.archivedAt != null) {
      return;
    }
    final Transaction? updated = await showAdjustmentEditorSheet(
      context: context,
      adjustment: _transaction,
      account: account,
      repository: widget.repository,
      clock: widget.clock,
    );
    if (!mounted || updated == null) {
      return;
    }
    Navigator.of(context).pop(TransactionDetailEdited(updated));
  }

  Future<void> _delete() async {
    if (_deleting) {
      return;
    }
    setState(() {
      _deleting = true;
      _actionError = null;
    });
    try {
      await widget.repository.softDelete(
        _transaction.id,
        widget.clock().toUtc(),
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(TransactionDetailDeleted(_transaction.id));
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _deleting = false;
        _actionError = error;
      });
    }
  }

  Future<void> _pickDate() async {
    final String? picked = await showCaptureDateSheet(
      context: context,
      selectedDate: WallClock.formatDate(_selectedDate),
      now: widget.clock(),
      returnFocusTo: _dateFocus,
    );
    if (!mounted || picked == null) {
      return;
    }
    final DateTime? parsed = DateTime.tryParse(picked);
    if (parsed == null) {
      return;
    }
    setState(() {
      _selectedDate = DateTime(parsed.year, parsed.month, parsed.day);
      _errors = Map<CaptureField, CaptureError>.of(_errors)
        ..remove(CaptureField.date);
    });
  }

  Future<void> _pickCategory(List<Category> categories) async {
    final List<Category> available = editableCategories(
      categories,
      currentCategoryId: _categoryId,
    );
    final CategorySelection? selection = await showCaptureCategorySheet(
      context: context,
      categories: available,
      selectedId: _categoryId,
      returnFocusTo: _categoryFocus,
    );
    if (!mounted || selection == null) {
      return;
    }
    setState(() {
      _categoryId = selection.categoryId;
      _categoryError = null;
    });
  }

  Future<void> _pickAccount(
    List<Account> accounts,
    Map<String, int> balances, {
    required bool target,
  }) async {
    final AppLocalizations l10n = context.l10n;
    final String? current = target ? _targetAccountId : _accountId;
    final List<Account> available = editableAccounts(
      accounts,
      currentAccountId: current,
    );
    final String title = target
        ? l10n.transactionsDetailTargetAccount
        : (_transaction.type == TransactionType.transfer
              ? l10n.transactionsDetailSourceAccount
              : l10n.captureAccountSheetTitle);
    final AccountSheetResult? result = await showCaptureAccountSheet(
      context: context,
      title: title,
      accounts: available,
      balances: balances,
      selectedId: current,
      target: target,
      sourceAccountId: _accountId,
      allowCreateAccount: false,
      returnFocusTo: target ? _targetFocus : _accountFocus,
    );
    if (!mounted || result == null || result.createNew) {
      return;
    }
    final String? pickedId = result.accountId;
    if (pickedId == null) {
      return;
    }
    setState(() {
      if (target) {
        _targetAccountId = pickedId;
        _errors = Map<CaptureField, CaptureError>.of(_errors)
          ..remove(CaptureField.targetAccount);
      } else {
        _accountId = pickedId;
        _errors = Map<CaptureField, CaptureError>.of(_errors)
          ..remove(CaptureField.account);
      }
    });
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final DateTime now = widget.clock();
    final String date = WallClock.formatDate(_selectedDate);
    final bool isTransfer = _transaction.type == TransactionType.transfer;
    final Map<CaptureField, CaptureError> errors = validateCaptureDraft(
      amountText: _amountController.text,
      title: _titleController.text,
      type: _transaction.type,
      accountId: _accountId,
      targetAccountId: isTransfer ? _targetAccountId : null,
      date: date,
      now: now,
    );
    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _actionError = null;
      });
      _focusFirstError(errors);
      return;
    }
    final int cents = parseAmountToCents(_amountController.text)!;
    final String occurredAt = captureOccurredAt(
      date: date,
      now: now,
      existingOccurredAt: _transaction.occurredAt,
    );
    final String? payee = isTransfer
        ? null
        : _trimmedOrNull(_payeeController.text);
    final String? note = _trimmedOrNull(_noteController.text);
    final Transaction updated = _transaction.copyWith(
      title: _titleController.text.trim(),
      amountCents: cents,
      occurredAt: occurredAt,
      accountId: _accountId!,
      targetAccountId: isTransfer ? _targetAccountId : null,
      categoryId: isTransfer ? null : _categoryId,
      payee: payee,
      note: note,
    );
    setState(() {
      _saving = true;
      _actionError = null;
      _errors = <CaptureField, CaptureError>{};
    });
    try {
      await widget.repository.update(updated, now: now);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(TransactionDetailEdited(updated));
    } on ValidationFailure catch (failure) {
      if (!mounted) {
        return;
      }
      if (failure.field == 'categoryArchived') {
        setState(() {
          _saving = false;
          _categoryError = context.l10n.captureCategoryArchived;
        });
        _categoryFocus.requestFocus();
        return;
      }
      final ({CaptureField field, CaptureError error})? mapped =
          switch (failure.field) {
            'amount' => (
              field: CaptureField.amount,
              error: CaptureError.amountInvalid,
            ),
            'title' => (
              field: CaptureField.title,
              error: CaptureError.titleRequired,
            ),
            'accountArchived' => (
              field: CaptureField.account,
              error: CaptureError.accountArchived,
            ),
            'targetAccountArchived' => (
              field: CaptureField.targetAccount,
              error: CaptureError.targetArchived,
            ),
            'targetAccount' => (
              field: CaptureField.targetAccount,
              error: CaptureError.targetRequired,
            ),
            'occurredAt' => (
              field: CaptureField.date,
              error: CaptureError.dateFuture,
            ),
            _ => null,
          };
      if (mapped == null) {
        setState(() {
          _saving = false;
          _actionError = failure;
        });
        return;
      }
      setState(() {
        _saving = false;
        _errors = <CaptureField, CaptureError>{mapped.field: mapped.error};
      });
      _focusFirstError(<CaptureField, CaptureError>{
        mapped.field: mapped.error,
      });
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _actionError = error;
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
    final AsyncValue<List<Account>> accountsAsync = ref.watch(
      allAccountsProvider,
    );
    final AsyncValue<List<Category>> categoriesAsync = ref.watch(
      allCategoriesProvider,
    );
    final AsyncValue<Map<String, int>> balancesAsync = ref.watch(
      accountBalancesProvider,
    );
    if (accountsAsync.hasError || categoriesAsync.hasError) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            l10n.errorUnexpected,
            style: SaldovoTypography.body.copyWith(
              color: context.saldovoColors.ink,
            ),
          ),
          const SizedBox(height: SaldovoSpacing.sm),
          OutlinedButton(
            onPressed: () {
              ref.invalidate(allAccountsProvider);
              ref.invalidate(allCategoriesProvider);
            },
            child: Text(l10n.actionRetry),
          ),
        ],
      );
    }
    if (!accountsAsync.hasValue || !categoriesAsync.hasValue) {
      return const DelayedSkeleton(
        child: Column(
          children: <Widget>[
            SizedBox(height: SaldovoSpacing.sm),
            SkeletonRow(showLeading: false, showTrailing: false),
            SkeletonRow(showLeading: false, showTrailing: false),
          ],
        ),
      );
    }
    final List<Account> accounts = accountsAsync.requireValue;
    final List<Category> categories = categoriesAsync.requireValue;
    final Map<String, Account> accountsById = <String, Account>{
      for (final Account account in accounts) account.id: account,
    };
    final Map<String, Category> categoriesById = <String, Category>{
      for (final Category category in categories) category.id: category,
    };
    final Map<String, int> accountBalances = balancesAsync.hasValue
        ? balancesAsync.requireValue
        : const <String, int>{};
    return _editing
        ? _buildEdit(
            context,
            l10n,
            accounts,
            accountsById,
            categories,
            categoriesById,
            accountBalances,
          )
        : _buildDetail(context, l10n, accountsById, categoriesById);
  }

  Widget _buildDetail(
    BuildContext context,
    AppLocalizations l10n,
    Map<String, Account> accountsById,
    Map<String, Category> categoriesById,
  ) {
    final SaldovoColors colors = context.saldovoColors;
    final Transaction transaction = _transaction;
    final bool isTransfer = transaction.type == TransactionType.transfer;
    final bool isAdjustment = transaction.type == TransactionType.adjustment;
    final bool isRecurring = transaction.recurringRuleId != null;
    final Account? account = accountsById[transaction.accountId];
    final Account? target = transaction.targetAccountId == null
        ? null
        : accountsById[transaction.targetAccountId];
    final Category? category = transaction.categoryId == null
        ? null
        : categoriesById[transaction.categoryId];
    final bool accountArchived = account?.archivedAt != null;
    final bool targetArchived = target?.archivedAt != null;
    final bool categoryArchived = category?.archivedAt != null;
    final bool anyArchived = transactionHasArchivedReference(
      transaction,
      accountsById: accountsById,
      categoriesById: categoriesById,
    );
    final DateTime? occurred = DateTime.tryParse(
      transaction.occurredAt.length >= 10
          ? transaction.occurredAt.substring(0, 10)
          : transaction.occurredAt,
    );
    final Widget icon = TransactionIcon(
      transaction: transaction,
      category: category,
      size: SaldovoSizes.detailIcon,
    );
    final Color amountColor = transactionAmountColor(transaction, colors);

    final List<Widget> body = <Widget>[
      _DetailRow(
        label: l10n.captureDateLabel,
        value: occurred == null
            ? transaction.occurredAt
            : AppFormats.date(occurred),
      ),
    ];
    if (transaction.type == TransactionType.expense ||
        transaction.type == TransactionType.income) {
      body
        ..add(
          _DetailRow(
            key: const ValueKey<String>('transaction-detail-category'),
            label: l10n.captureCategoryLabel,
            value: category?.name ?? l10n.captureWithoutCategory,
            archived: categoryArchived,
          ),
        )
        ..add(
          _DetailRow(
            key: const ValueKey<String>('transaction-detail-account'),
            label: l10n.captureAccountLabel,
            value: account?.name ?? '—',
            archived: accountArchived,
          ),
        );
    } else if (isTransfer) {
      body
        ..add(
          _DetailRow(
            key: const ValueKey<String>('transaction-detail-source-account'),
            label: l10n.transactionsDetailSourceAccount,
            value: account?.name ?? '—',
            archived: accountArchived,
          ),
        )
        ..add(
          _DetailRow(
            key: const ValueKey<String>('transaction-detail-target-account'),
            label: l10n.transactionsDetailTargetAccount,
            value: target?.name ?? '—',
            archived: targetArchived,
          ),
        );
    } else {
      body.add(
        _DetailRow(
          key: const ValueKey<String>('transaction-detail-account'),
          label: l10n.captureAccountLabel,
          value: account?.name ?? '—',
          archived: accountArchived,
        ),
      );
    }

    List<Widget> balanceWidgets() {
      if (_loadingBalances) {
        return const <Widget>[
          Padding(
            padding: EdgeInsets.symmetric(vertical: SaldovoSpacing.xs),
            child: SkeletonBox(width: 150, height: 14),
          ),
        ];
      }
      if (_balanceError != null) {
        return <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: SaldovoSpacing.xs),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.transactionsBalanceLoadError,
                    style: SaldovoTypography.rowDetail.copyWith(
                      color: colors.muted,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => unawaited(_loadBalances()),
                  child: Text(l10n.actionRetry),
                ),
              ],
            ),
          ),
        ];
      }
      if (isTransfer) {
        final int? sourceBalance = _balances[transaction.accountId];
        final int? targetBalance = transaction.targetAccountId == null
            ? null
            : _balances[transaction.targetAccountId];
        return <Widget>[
          if (sourceBalance != null)
            _DetailRow(
              key: const ValueKey<String>('transaction-detail-source-balance'),
              label: l10n.transactionsBalanceSourceAfter,
              value: AppFormats.currencyCents(sourceBalance),
              semanticValue: AppFormats.semanticCurrencyCents(sourceBalance),
            ),
          if (targetBalance != null)
            _DetailRow(
              key: const ValueKey<String>('transaction-detail-target-balance'),
              label: l10n.transactionsBalanceTargetAfter,
              value: AppFormats.currencyCents(targetBalance),
              semanticValue: AppFormats.semanticCurrencyCents(targetBalance),
            ),
        ];
      }
      final int? balance = _balances[transaction.accountId];
      return <Widget>[
        if (balance != null)
          _DetailRow(
            key: const ValueKey<String>('transaction-detail-balance'),
            label: l10n.transactionsBalanceAfter,
            value: AppFormats.currencyCents(balance),
            semanticValue: AppFormats.semanticCurrencyCents(balance),
          ),
      ];
    }

    body.addAll(balanceWidgets());
    if (!isTransfer && !isAdjustment && transaction.payee != null) {
      body.add(
        _DetailRow(
          key: const ValueKey<String>('transaction-detail-payee'),
          label: l10n.transactionsDetailPayee,
          value: transaction.payee!,
        ),
      );
    }
    if (transaction.note != null) {
      body.add(
        _DetailRow(
          key: const ValueKey<String>('transaction-detail-note'),
          label: l10n.captureNoteLabel,
          value: transaction.note!,
        ),
      );
    }

    final String? note = isAdjustment
        ? (accountArchived
              ? '${l10n.transactionsAdjustmentLockedNote} ${l10n.transactionsAdjustmentNote}'
              : l10n.transactionsAdjustmentNote)
        : (anyArchived ? l10n.transactionsArchivedNote : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            icon,
            const SizedBox(width: SaldovoSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    transactionTypeLabel(transaction.type, l10n).toUpperCase(),
                    style: SaldovoTypography.section.copyWith(
                      color: colors.muted,
                    ),
                  ),
                  const SizedBox(height: SaldovoSpacing.xxs),
                  Text(
                    transaction.title,
                    key: const ValueKey<String>('transaction-detail-title'),
                    style: SaldovoTypography.title.copyWith(color: colors.ink),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: SaldovoSpacing.md),
        Semantics(
          container: true,
          label: transactionSemanticAmount(transaction),
          excludeSemantics: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              transactionAmountText(transaction),
              key: const ValueKey<String>('transaction-detail-amount'),
              style: SaldovoTypography.amountLarge.copyWith(
                fontSize: 28,
                letterSpacing: -0.6,
                color: amountColor,
              ),
            ),
          ),
        ),
        if (isAdjustment || anyArchived || isRecurring) ...<Widget>[
          const SizedBox(height: SaldovoSpacing.xs),
          Wrap(
            spacing: SaldovoSpacing.xs,
            runSpacing: SaldovoSpacing.xxs,
            children: <Widget>[
              if (isAdjustment) const TransactionBadge.adjustment(),
              if (isRecurring) const TransactionBadge.recurring(),
              if (anyArchived) const TransactionBadge.archived(),
            ],
          ),
        ],
        const SizedBox(height: SaldovoSpacing.sm),
        ...body,
        if (note != null) ...<Widget>[
          const SizedBox(height: SaldovoSpacing.sm),
          Text(
            note,
            key: const ValueKey<String>('transaction-detail-note-text'),
            style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
          ),
        ],
        if (_actionError != null) ...<Widget>[
          const SizedBox(height: SaldovoSpacing.md),
          ErrorBanner(
            message: appErrorMessage(_actionError!, l10n),
            onRetry: () => unawaited(_delete()),
          ),
        ],
        const SizedBox(height: SaldovoSpacing.lg),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: SaldovoSpacing.xs,
          runSpacing: SaldovoSpacing.xs,
          children: <Widget>[
            if (!isAdjustment)
              OutlinedButton(
                key: const ValueKey<String>('transaction-detail-delete'),
                onPressed: _deleting ? null : () => unawaited(_delete()),
                child: _deleting
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: SaldovoSpacing.xs),
                          Text(l10n.actionDelete),
                        ],
                      )
                    : Text(l10n.actionDelete),
              ),
            FilledButton(
              key: const ValueKey<String>('transaction-detail-edit'),
              onPressed: isAdjustment
                  ? (accountArchived
                        ? null
                        : () => unawaited(_startEditAdjustment(account)))
                  : (_deleting
                        ? null
                        : () {
                            setState(() {
                              _resetEditState();
                              _editing = true;
                              _actionError = null;
                            });
                          }),
              child: Text(l10n.actionEdit),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEdit(
    BuildContext context,
    AppLocalizations l10n,
    List<Account> accounts,
    Map<String, Account> accountsById,
    List<Category> categories,
    Map<String, Category> categoriesById,
    Map<String, int> accountBalances,
  ) {
    final SaldovoColors colors = context.saldovoColors;
    final bool isTransfer = _transaction.type == TransactionType.transfer;
    final Account? selectedAccount = _accountId == null
        ? null
        : accountsById[_accountId];
    final Account? selectedTarget = _targetAccountId == null
        ? null
        : accountsById[_targetAccountId];
    final Category? selectedCategory = _categoryId == null
        ? null
        : categoriesById[_categoryId];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (_actionError != null) ...<Widget>[
          ErrorBanner(
            message: appErrorMessage(_actionError!, l10n),
            onRetry: () => unawaited(_save()),
          ),
          const SizedBox(height: SaldovoSpacing.md),
        ],
        TextField(
          key: const ValueKey<String>('transaction-edit-title'),
          controller: _titleController,
          focusNode: _titleFocus,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.captureTitleLabel,
            errorText: _errorText(CaptureField.title, l10n),
          ),
          onChanged: (_) => _clearError(CaptureField.title),
        ),
        const SizedBox(height: SaldovoSpacing.md),
        TextField(
          key: const ValueKey<String>('transaction-edit-amount'),
          controller: _amountController,
          focusNode: _amountFocus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.captureAmountLabel,
            prefixText: '${AppFormats.euroSymbol} ',
            errorText: _errorText(CaptureField.amount, l10n),
          ),
          onChanged: (_) => _clearError(CaptureField.amount),
        ),
        const SizedBox(height: SaldovoSpacing.md),
        _EditFieldRow(
          key: const ValueKey<String>('transaction-edit-date'),
          focusNode: _dateFocus,
          icon: Icons.calendar_today_outlined,
          label: l10n.captureDateLabel,
          value: AppFormats.date(_selectedDate),
          errorText: _errorText(CaptureField.date, l10n),
          onTap: () => unawaited(_pickDate()),
        ),
        const SizedBox(height: SaldovoSpacing.md),
        if (isTransfer) ...<Widget>[
          _EditFieldRow(
            key: const ValueKey<String>('transaction-edit-source-account'),
            focusNode: _accountFocus,
            icon:
                selectedAccount?.icon.iconData ??
                Icons.account_balance_outlined,
            label: l10n.transactionsDetailSourceAccount,
            value: selectedAccount?.name ?? l10n.captureAccountRequired,
            archived: selectedAccount?.archivedAt != null,
            errorText: _errorText(CaptureField.account, l10n),
            onTap: () => unawaited(
              _pickAccount(accounts, accountBalances, target: false),
            ),
          ),
          const SizedBox(height: SaldovoSpacing.md),
          _EditFieldRow(
            key: const ValueKey<String>('transaction-edit-target-account'),
            focusNode: _targetFocus,
            icon: selectedTarget?.icon.iconData ?? Icons.swap_horiz,
            label: l10n.transactionsDetailTargetAccount,
            value: selectedTarget?.name ?? l10n.captureTargetPlaceholder,
            placeholder: selectedTarget == null,
            archived: selectedTarget?.archivedAt != null,
            errorText: _errorText(CaptureField.targetAccount, l10n),
            onTap: () => unawaited(
              _pickAccount(accounts, accountBalances, target: true),
            ),
          ),
        ] else ...<Widget>[
          _EditFieldRow(
            key: const ValueKey<String>('transaction-edit-category'),
            focusNode: _categoryFocus,
            icon: selectedCategory != null
                ? categoryIconData(selectedCategory.icon)
                : Icons.label_off_outlined,
            iconColor: selectedCategory != null
                ? categoryColorValue(selectedCategory.color)
                : colors.muted,
            label: l10n.captureCategoryLabel,
            value: selectedCategory?.name ?? l10n.captureWithoutCategory,
            placeholder: selectedCategory == null,
            archived: selectedCategory?.archivedAt != null,
            errorText: _categoryError,
            onTap: () => unawaited(_pickCategory(categories)),
          ),
          const SizedBox(height: SaldovoSpacing.md),
          _EditFieldRow(
            key: const ValueKey<String>('transaction-edit-account'),
            focusNode: _accountFocus,
            icon:
                selectedAccount?.icon.iconData ??
                Icons.account_balance_outlined,
            label: l10n.captureAccountLabel,
            value: selectedAccount?.name ?? l10n.captureAccountRequired,
            archived: selectedAccount?.archivedAt != null,
            errorText: _errorText(CaptureField.account, l10n),
            onTap: () => unawaited(
              _pickAccount(accounts, accountBalances, target: false),
            ),
          ),
          const SizedBox(height: SaldovoSpacing.md),
          TextField(
            key: const ValueKey<String>('transaction-edit-payee'),
            controller: _payeeController,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: l10n.capturePayeeLabel),
          ),
        ],
        const SizedBox(height: SaldovoSpacing.md),
        TextField(
          key: const ValueKey<String>('transaction-edit-note'),
          controller: _noteController,
          maxLines: 2,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(labelText: l10n.captureNoteLabel),
        ),
        const SizedBox(height: SaldovoSpacing.xl),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: SaldovoSpacing.xs,
          runSpacing: SaldovoSpacing.xs,
          children: <Widget>[
            TextButton(
              key: const ValueKey<String>('transaction-edit-cancel'),
              onPressed: _saving
                  ? null
                  : () {
                      setState(() {
                        _resetEditState();
                        _editing = false;
                        _actionError = null;
                      });
                    },
              child: Text(l10n.actionCancel),
            ),
            FilledButton(
              key: const ValueKey<String>('transaction-edit-save'),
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
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    super.key,
    required this.label,
    required this.value,
    this.archived = false,
    this.semanticValue,
  });

  final String label;
  final String value;
  final bool archived;
  final String? semanticValue;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final String spokenValue = semanticValue ?? value;
    return Semantics(
      container: true,
      label: archived
          ? '$label, $spokenValue, ${context.l10n.accountsArchivedBadge}'
          : '$label, $spokenValue',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SaldovoSpacing.xxs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
            ),
            const SizedBox(height: 2),
            Wrap(
              spacing: SaldovoSpacing.xs,
              runSpacing: SaldovoSpacing.xxs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  value,
                  style: SaldovoTypography.rowTitle.copyWith(
                    color: colors.ink,
                    fontFeatures: SaldovoTypography.tabularFigures,
                  ),
                ),
                if (archived) const ArchivedBadge(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EditFieldRow extends StatelessWidget {
  const _EditFieldRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.focusNode,
    this.iconColor,
    this.placeholder = false,
    this.archived = false,
    this.errorText,
  });

  final IconData icon;
  final Color? iconColor;
  final String label;
  final String value;
  final VoidCallback onTap;
  final FocusNode? focusNode;
  final bool placeholder;
  final bool archived;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final bool invalid = errorText != null;
    final String status = <String>[
      value,
      if (archived) l10n.accountsArchivedBadge,
      ?errorText,
    ].join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AppTappable(
          focusNode: focusNode,
          semanticsLabel: '$label, $status',
          excludeSemantics: true,
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: SaldovoSpacing.md,
              vertical: SaldovoSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(SaldovoRadii.field),
              border: Border.all(
                color: invalid ? colors.negative : colors.line,
              ),
            ),
            child: Row(
              children: <Widget>[
                AppIcon(
                  icon,
                  size: SaldovoSizes.iconSmall,
                  color: iconColor ?? colors.muted,
                ),
                const SizedBox(width: SaldovoSpacing.sm),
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
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: SaldovoSpacing.xs,
                        runSpacing: SaldovoSpacing.xxs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            value,
                            style: SaldovoTypography.body.copyWith(
                              color: placeholder ? colors.muted : colors.ink,
                            ),
                          ),
                          if (archived) const ArchivedBadge(),
                        ],
                      ),
                    ],
                  ),
                ),
                AppIcon(
                  Icons.expand_more,
                  size: SaldovoSizes.iconSmall,
                  color: colors.muted,
                ),
              ],
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(
              top: SaldovoSpacing.xxs,
              left: SaldovoSpacing.xs,
            ),
            child: Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: AppIcon(
                      Icons.error_outline,
                      size: 16,
                      color: colors.negative,
                    ),
                  ),
                  const SizedBox(width: SaldovoSpacing.xxs),
                  Expanded(
                    child: Text(
                      errorText!,
                      style: SaldovoTypography.rowDetail.copyWith(
                        color: colors.negative,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
