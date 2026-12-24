import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/domain/amount_input.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/ids/uuid_v7.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/time/wall_clock.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../../../core/widgets/section_heading.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_queries.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_presentation.dart';
import '../../categories/presentation/category_queries.dart';
import '../data/transaction_repository_provider.dart';
import '../domain/capture_rules.dart';
import '../domain/capture_suggestions.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import 'capture_queries.dart';
import 'capture_selection.dart';
import 'capture_sheets.dart';

DateTime _systemNow() => DateTime.now();

/// Full-screen amount-first capture modal for expenses, income and transfers.
class CaptureScreen extends ConsumerWidget {
  const CaptureScreen({
    super.key,
    this.initialAccountId,
    this.clock = _systemNow,
  });

  final String? initialAccountId;
  final DateTime Function() clock;

  Future<void> _createAccount(BuildContext context, WidgetRef ref) async {
    final Account? created = await const AccountCreateRoute().push<Account>(
      context,
    );
    if (created == null) {
      return;
    }
    ref.read(captureSelectionProvider.notifier).select(created.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final ScaffoldMessengerState? rootMessenger = ScaffoldMessenger.maybeOf(
      context,
    );
    final AsyncValue<CaptureData> data = ref.watch(captureDataProvider);
    final String? selectedFromSession = ref.watch(captureSelectionProvider);
    final Widget scaffold = AppScreenScaffold(
      title: l10n.captureTitle,
      showBackButton: true,
      backLabel: l10n.actionClose,
      backIcon: Icons.close,
      child: data.hasValue
          ? _buildData(
              context,
              ref,
              l10n,
              data.requireValue,
              selectedFromSession,
              rootMessenger,
            )
          : data.hasError
          ? ScreenErrorState(
              title: l10n.captureLoadError,
              description: l10n.errorUnexpected,
              onRetry: () {
                ref.invalidate(allAccountsProvider);
                ref.invalidate(activeAccountsProvider);
                ref.invalidate(allCategoriesProvider);
                ref.invalidate(activeCategoriesProvider);
                ref.invalidate(accountBalancesProvider);
                ref.invalidate(captureHistoryProvider);
                ref.invalidate(captureDataProvider);
              },
            )
          : const _CaptureSkeleton(),
    );
    // Keep the root undo snackbar on the shell while the modal is open instead
    // of rendering it over the capture footer.
    return ScaffoldMessenger(child: scaffold);
  }

  Widget _buildData(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    CaptureData data,
    String? selectedFromSession,
    ScaffoldMessengerState? rootMessenger,
  ) {
    if (data.accounts.isEmpty) {
      return EmptyState.full(
        icon: Icons.account_balance_outlined,
        title: l10n.captureNeedsAccountTitle,
        description: l10n.captureNeedsAccountDescription,
        primaryActionLabel: l10n.captureCreateAccount,
        onPrimaryAction: () => unawaited(_createAccount(context, ref)),
      );
    }
    return _CaptureForm(
      data: data,
      preferredAccountId: selectedFromSession ?? initialAccountId,
      clock: clock,
      rootMessenger: rootMessenger,
    );
  }
}

class _CaptureSkeleton extends StatelessWidget {
  const _CaptureSkeleton();

  @override
  Widget build(BuildContext context) {
    return const DelayedSkeleton(
      child: Padding(
        padding: EdgeInsets.all(SaldovoSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SkeletonBox(width: 280, height: 36),
            SizedBox(height: SaldovoSpacing.lg),
            SkeletonBox(width: 120, height: 14),
            SizedBox(height: SaldovoSpacing.xs),
            SkeletonBox(height: 52),
            SizedBox(height: SaldovoSpacing.lg),
            SkeletonBox(width: 140, height: 14),
            SizedBox(height: SaldovoSpacing.xs),
            SkeletonBox(height: 52),
            SizedBox(height: SaldovoSpacing.lg),
            SkeletonRow(showLeading: false, showTrailing: false),
            SkeletonRow(showLeading: false, showTrailing: false),
            SkeletonRow(showLeading: false, showTrailing: false),
          ],
        ),
      ),
    );
  }
}

enum _SaveMode { close, saveAndNew }

class _CaptureForm extends ConsumerStatefulWidget {
  const _CaptureForm({
    required this.data,
    required this.clock,
    this.preferredAccountId,
    this.rootMessenger,
  });

  final CaptureData data;
  final String? preferredAccountId;
  final DateTime Function() clock;
  final ScaffoldMessengerState? rootMessenger;

  @override
  ConsumerState<_CaptureForm> createState() => _CaptureFormState();
}

class _CaptureFormState extends ConsumerState<_CaptureForm> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _payeeController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  final FocusNode _amountFocus = FocusNode();
  final FocusNode _titleFocus = FocusNode();
  final FocusNode _categoryFocus = FocusNode();
  final FocusNode _accountFocus = FocusNode();
  final FocusNode _targetFocus = FocusNode();
  final FocusNode _dateFocus = FocusNode();

  TransactionType _type = TransactionType.expense;
  String? _categoryId;
  String? _accountId;
  String? _targetAccountId;
  late DateTime _selectedDate;
  bool _titleAuto = false;
  bool _moreOpen = false;
  Map<CaptureField, CaptureError> _errors = <CaptureField, CaptureError>{};
  bool _saving = false;
  Object? _saveError;
  _SaveMode _pendingMode = _SaveMode.close;
  String? _inlineSnackMessage;
  String? _inlineSnackTransactionId;
  Timer? _inlineSnackTimer;
  bool _inlineSnackIsRetry = false;
  bool _inlineSnackPersistent = false;

  @override
  void initState() {
    super.initState();
    final DateTime now = widget.clock();
    _selectedDate = DateTime(now.year, now.month, now.day);
    final CaptureDefaults defaults = _defaultsFor(TransactionType.expense);
    final bool preferredValid =
        widget.preferredAccountId != null &&
        widget.data.accounts.any(
          (Account account) => account.id == widget.preferredAccountId,
        );
    _accountId = preferredValid
        ? widget.preferredAccountId
        : defaults.accountId;
    _categoryId = defaults.categoryId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _amountFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _inlineSnackTimer?.cancel();
    _amountController.dispose();
    _titleController.dispose();
    _payeeController.dispose();
    _noteController.dispose();
    _amountFocus.dispose();
    _titleFocus.dispose();
    _categoryFocus.dispose();
    _accountFocus.dispose();
    _targetFocus.dispose();
    _dateFocus.dispose();
    super.dispose();
  }

  DateTime get _now => widget.clock();

  String get _dateString => WallClock.formatDate(_selectedDate);

  CaptureDefaults _defaultsFor(TransactionType type) {
    return resolveCaptureDefaults(
      history: widget.data.history,
      type: type,
      activeAccountIds: widget.data.accounts
          .map((Account account) => account.id)
          .toList(growable: false),
      activeCategoryIds: widget.data.categories
          .map((Category category) => category.id)
          .toSet(),
    );
  }

  Account? _accountById(String? id) {
    if (id == null) {
      return null;
    }
    for (final Account account in widget.data.accounts) {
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
    for (final Category category in widget.data.categories) {
      if (category.id == id) {
        return category;
      }
    }
    return null;
  }

  bool _isActiveAccount(String? id) => _accountById(id) != null;

  bool _isActiveCategory(String? id) => _categoryById(id) != null;

  String? _firstOtherAccount(String? excluded) {
    for (final Account account in widget.data.accounts) {
      if (account.id != excluded) {
        return account.id;
      }
    }
    return null;
  }

  String? _transferTargetFor(String? sourceId) {
    if (sourceId == null) {
      return null;
    }
    final List<CaptureHistoryEntry> transfers =
        widget.data.history
            .where(
              (CaptureHistoryEntry entry) =>
                  entry.type == TransactionType.transfer,
            )
            .toList()
          ..sort((CaptureHistoryEntry a, CaptureHistoryEntry b) {
            final int byTime = b.occurredAt.compareTo(a.occurredAt);
            return byTime != 0
                ? byTime
                : b.transactionId.compareTo(a.transactionId);
          });
    for (final CaptureHistoryEntry entry in transfers) {
      final String? target = entry.targetAccountId;
      if (target != null && target != sourceId && _isActiveAccount(target)) {
        return target;
      }
    }
    return _firstOtherAccount(sourceId);
  }

  String? _resolveTargetForSource(String? sourceId, String? preferredTarget) {
    if (preferredTarget != null &&
        preferredTarget != sourceId &&
        _isActiveAccount(preferredTarget)) {
      return preferredTarget;
    }
    return _transferTargetFor(sourceId);
  }

  String _transferTitleFor(
    String? sourceId,
    String? targetId, {
    String? targetNameOverride,
  }) {
    final AppLocalizations l10n = context.l10n;
    return captureTransferTitle(
      prefix: l10n.transactionTypeTransfer,
      source: _accountById(sourceId)?.name ?? l10n.captureAccountLabel,
      target:
          targetNameOverride ??
          _accountById(targetId)?.name ??
          l10n.captureTargetPlaceholder,
    );
  }

  void _updateAutoTitle() {
    if (!_titleAuto || _type != TransactionType.transfer) {
      return;
    }
    _titleController.text = _transferTitleFor(_accountId, _targetAccountId);
  }

  void _applyType(TransactionType next) {
    if (next == _type) {
      return;
    }
    final bool wasTransfer = _type == TransactionType.transfer;
    final bool titleWasEmpty = _titleController.text.trim().isEmpty;
    final bool titleWasAuto = _titleAuto;
    setState(() {
      _type = next;
      _errors = <CaptureField, CaptureError>{};
      _saveError = null;
      if (next == TransactionType.transfer) {
        final CaptureDefaults defaults = _defaultsFor(TransactionType.transfer);
        if (titleWasEmpty || titleWasAuto) {
          _accountId = defaults.accountId ?? _firstOtherAccount(null);
          _titleController.text = '';
          _titleAuto = false;
        } else if (!_isActiveAccount(_accountId)) {
          _accountId = defaults.accountId;
        }
        _categoryId = null;
        _targetAccountId = _resolveTargetForSource(
          _accountId,
          defaults.targetAccountId,
        );
        if (_titleController.text.trim().isEmpty || titleWasAuto) {
          _titleAuto = true;
          _updateAutoTitle();
        }
      } else {
        if (titleWasAuto) {
          _titleController.text = '';
          _titleAuto = false;
        }
        final CaptureDefaults defaults = _defaultsFor(next);
        final bool nowEmpty = _titleController.text.trim().isEmpty;
        if (nowEmpty) {
          _categoryId = defaults.categoryId;
          _accountId = defaults.accountId;
        } else if (wasTransfer) {
          _categoryId = defaults.categoryId;
          if (!_isActiveAccount(_accountId)) {
            _accountId = defaults.accountId;
          }
        } else {
          if (!_isActiveAccount(_accountId)) {
            _accountId = defaults.accountId;
          }
          if (_categoryId == null || !_isActiveCategory(_categoryId)) {
            _categoryId = defaults.categoryId;
          }
        }
        _targetAccountId = null;
      }
    });
  }

  void _applySuggestion(CaptureSuggestion suggestion) {
    setState(() {
      _type = suggestion.type;
      _errors = <CaptureField, CaptureError>{};
      _saveError = null;
      _titleController.text = suggestion.title;
      _titleAuto = false;
      if (suggestion.type == TransactionType.transfer) {
        _categoryId = null;
        _accountId = _isActiveAccount(suggestion.accountId)
            ? suggestion.accountId
            : _defaultsFor(TransactionType.transfer).accountId;
        final String? target = suggestion.targetAccountId;
        _targetAccountId =
            target != null && target != _accountId && _isActiveAccount(target)
            ? target
            : _transferTargetFor(_accountId);
      } else {
        _targetAccountId = null;
        _accountId = _isActiveAccount(suggestion.accountId)
            ? suggestion.accountId
            : _defaultsFor(suggestion.type).accountId;
        _categoryId =
            suggestion.categoryId != null &&
                _isActiveCategory(suggestion.categoryId)
            ? suggestion.categoryId
            : null;
      }
    });
  }

  Map<CaptureField, CaptureError> _withoutError(CaptureField field) {
    return Map<CaptureField, CaptureError>.of(_errors)..remove(field);
  }

  void _clearError(CaptureField field) {
    if (!_errors.containsKey(field)) {
      return;
    }
    setState(() {
      _errors = _withoutError(field);
    });
  }

  void _focusTitle() {
    _titleFocus.requestFocus();
  }

  Future<void> _pickCategory() async {
    final CategorySelection? selection = await showCaptureCategorySheet(
      context: context,
      categories: widget.data.categories,
      selectedId: _categoryId,
      returnFocusTo: _categoryFocus,
    );
    if (!mounted || selection == null) {
      return;
    }
    setState(() {
      _categoryId = selection.categoryId;
    });
  }

  Future<void> _pickAccount({required bool target}) async {
    final AppLocalizations l10n = context.l10n;
    final String title = target
        ? l10n.captureTargetSheetTitle
        : (_type == TransactionType.transfer
              ? l10n.captureSourceSheetTitle
              : l10n.captureAccountSheetTitle);
    final AccountSheetResult? result = await showCaptureAccountSheet(
      context: context,
      title: title,
      accounts: widget.data.accounts,
      balances: widget.data.balances,
      selectedId: target ? _targetAccountId : _accountId,
      target: target,
      sourceAccountId: _accountId,
      returnFocusTo: target ? _targetFocus : _accountFocus,
    );
    if (!mounted || result == null) {
      return;
    }
    if (result.createNew) {
      await _createAccountForTarget();
      return;
    }
    final String? pickedId = result.accountId;
    if (pickedId == null) {
      return;
    }
    setState(() {
      if (target) {
        _targetAccountId = pickedId;
        _errors = _withoutError(CaptureField.targetAccount);
        _updateAutoTitle();
      } else {
        _accountId = pickedId;
        _errors = _withoutError(CaptureField.account);
        if (_type == TransactionType.transfer) {
          if (_targetAccountId == _accountId) {
            _targetAccountId = _transferTargetFor(_accountId);
          }
          _updateAutoTitle();
        }
      }
    });
  }

  Future<void> _createAccountForTarget() async {
    final Account? created = await const AccountCreateRoute().push<Account>(
      context,
    );
    if (!mounted || created == null) {
      return;
    }
    ref.invalidate(captureDataProvider);
    setState(() {
      _targetAccountId = created.id;
      _errors = _withoutError(CaptureField.targetAccount);
      if (_titleAuto) {
        _titleController.text = _transferTitleFor(
          _accountId,
          created.id,
          targetNameOverride: created.name,
        );
      }
    });
  }

  Future<void> _pickDate() async {
    final String? picked = await showCaptureDateSheet(
      context: context,
      selectedDate: _dateString,
      now: _now,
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
      _errors = _withoutError(CaptureField.date);
    });
  }

  String _errorMessage(CaptureError error, AppLocalizations l10n) {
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

  String? _errorText(CaptureField field, AppLocalizations l10n) {
    final CaptureError? error = _errors[field];
    return error == null ? null : _errorMessage(error, l10n);
  }

  Widget? _errorWidget(CaptureField field, AppLocalizations l10n) {
    final CaptureError? error = _errors[field];
    if (error == null) {
      return null;
    }
    return _CaptureInlineError(message: _errorMessage(error, l10n));
  }

  void _focusFirstError(Map<CaptureField, CaptureError> errors) {
    for (final CaptureField field in CaptureField.values) {
      if (!errors.containsKey(field)) {
        continue;
      }
      final FocusNode node = switch (field) {
        CaptureField.amount => _amountFocus,
        CaptureField.title => _titleFocus,
        CaptureField.account => _accountFocus,
        CaptureField.targetAccount => _targetFocus,
        CaptureField.date => _dateFocus,
      };
      node.requestFocus();
      return;
    }
  }

  Future<void> _requestSave(_SaveMode mode) async {
    if (_saving) {
      return;
    }
    _pendingMode = mode;
    final DateTime now = _now;
    final Map<CaptureField, CaptureError> errors = validateCaptureDraft(
      amountText: _amountController.text,
      title: _titleController.text,
      type: _type,
      accountId: _accountId,
      targetAccountId: _type == TransactionType.transfer
          ? _targetAccountId
          : null,
      date: _dateString,
      now: now,
    );
    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _saveError = null;
      });
      _focusFirstError(errors);
      return;
    }
    final int cents = parseAmountToCents(_amountController.text)!;
    final String title = _titleController.text.trim();
    final String? payee = _type == TransactionType.transfer
        ? null
        : _trimmedOrNull(_payeeController.text);
    final String? note = _trimmedOrNull(_noteController.text);
    final Transaction candidate = Transaction(
      id: generateUuidV7(),
      type: _type,
      amountCents: cents,
      occurredAt: captureOccurredAt(date: _dateString, now: now),
      accountId: _accountId!,
      targetAccountId: _type == TransactionType.transfer
          ? _targetAccountId
          : null,
      categoryId: _type == TransactionType.transfer ? null : _categoryId,
      title: title,
      payee: payee,
      note: note,
    );
    setState(() {
      _errors = <CaptureField, CaptureError>{};
      _saveError = null;
      _saving = true;
    });
    try {
      final TransactionRepository repository = ref.read(
        transactionRepositoryProvider,
      );
      final bool duplicate = await repository.hasPotentialDuplicate(
        type: candidate.type,
        title: candidate.title,
        amountCents: candidate.amountCents,
        occurredAt: candidate.occurredAt,
      );
      if (!mounted) {
        return;
      }
      if (duplicate) {
        setState(() => _saving = false);
        final AppLocalizations l10n = context.l10n;
        final bool? proceed = await showCaptureDuplicateSheet(
          context: context,
          title: candidate.title,
          amountCents: candidate.amountCents,
          typeLabel: _typeLabel(candidate.type, l10n),
          dateLabel: AppFormats.date(_selectedDate),
        );
        if (!mounted) {
          return;
        }
        if (proceed != true) {
          return;
        }
        setState(() => _saving = true);
      }
      await _commitSave(candidate, mode, now);
    } on ValidationFailure catch (failure) {
      _handleRepositoryValidationFailure(failure);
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

  void _handleRepositoryValidationFailure(ValidationFailure failure) {
    if (!mounted) {
      return;
    }
    final ({CaptureField field, CaptureError error})? mapped = switch (failure
        .field) {
      'accountArchived' => (
        field: CaptureField.account,
        error: CaptureError.accountArchived,
      ),
      'targetAccountArchived' => (
        field: CaptureField.targetAccount,
        error: CaptureError.targetArchived,
      ),
      'occurredAt' => (
        field: CaptureField.date,
        error: CaptureError.dateFuture,
      ),
      'title' => (field: CaptureField.title, error: CaptureError.titleRequired),
      _ => null,
    };
    if (mapped == null) {
      setState(() {
        _saving = false;
        _saveError = failure;
      });
      return;
    }
    setState(() {
      _saving = false;
      _errors = <CaptureField, CaptureError>{mapped.field: mapped.error};
    });
    _focusFirstError(<CaptureField, CaptureError>{mapped.field: mapped.error});
  }

  Future<void> _commitSave(
    Transaction transaction,
    _SaveMode mode,
    DateTime now,
  ) async {
    final TransactionRepository repository = ref.read(
      transactionRepositoryProvider,
    );
    try {
      await repository.insert(transaction, now: now);
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      if (error is ValidationFailure) {
        _handleRepositoryValidationFailure(error);
      } else {
        setState(() {
          _saving = false;
          _saveError = error;
        });
      }
      return;
    }
    if (!mounted) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final String message = l10n.captureSavedMessage(
      _typeLabel(transaction.type, l10n),
      AppFormats.currencyCents(transaction.amountCents),
    );
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final ScaffoldMessengerState nestedMessenger = ScaffoldMessenger.of(
      context,
    );
    final ScaffoldMessengerState rootMessenger =
        widget.rootMessenger ?? nestedMessenger;
    final bool willPop = Navigator.of(context).canPop();
    final ScaffoldMessengerState displayMessenger =
        mode == _SaveMode.close && willPop ? rootMessenger : nestedMessenger;
    refreshCaptureLedger(container);
    final bool accessible = MediaQuery.of(context).accessibleNavigation;
    if (mode == _SaveMode.close) {
      final SnackBar snackbar = _buildUndoSnackbar(
        accessible: accessible,
        messenger: displayMessenger,
        container: container,
        repository: repository,
        transactionId: transaction.id,
        message: message,
        l10n: l10n,
        clock: widget.clock,
      );
      if (willPop) {
        Navigator.of(context).pop();
      }
      rootMessenger.removeCurrentSnackBar();
      nestedMessenger.removeCurrentSnackBar();
      displayMessenger.showSnackBar(snackbar);
      return;
    }

    setState(() {
      _saving = false;
      _saveError = null;
      _errors = <CaptureField, CaptureError>{};
      _amountController.clear();
      _titleController.clear();
      _titleAuto = false;
      _payeeController.clear();
      _noteController.clear();
    });
    rootMessenger.removeCurrentSnackBar();
    nestedMessenger.removeCurrentSnackBar();
    _showInlineSnack(
      message: message,
      transactionId: transaction.id,
      duration: const Duration(seconds: 5),
      persist: accessible,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _amountFocus.requestFocus();
      }
    });
  }

  void _showInlineSnack({
    required String message,
    String? transactionId,
    required Duration duration,
    bool persist = false,
    bool retry = false,
  }) {
    _inlineSnackTimer?.cancel();
    _inlineSnackTimer = null;
    if (!mounted) {
      return;
    }
    setState(() {
      _inlineSnackMessage = message;
      _inlineSnackTransactionId = transactionId;
      _inlineSnackIsRetry = retry;
      _inlineSnackPersistent = persist;
    });
    if (!persist) {
      _inlineSnackTimer = Timer(duration, () {
        if (!mounted) {
          return;
        }
        setState(() {
          _inlineSnackMessage = null;
          _inlineSnackTransactionId = null;
          _inlineSnackIsRetry = false;
          _inlineSnackPersistent = false;
        });
      });
    }
  }

  Future<void> _undoInline({
    required String transactionId,
    required ProviderContainer container,
    required TransactionRepository repository,
    required AppLocalizations l10n,
  }) async {
    try {
      await repository.softDelete(transactionId, _now.toUtc());
      refreshCaptureLedger(container);
      _showInlineSnack(
        message: l10n.captureDiscardedMessage,
        duration: const Duration(seconds: 2),
      );
    } on Object {
      _showInlineSnack(
        message: l10n.captureUndoFailed,
        transactionId: transactionId,
        duration: const Duration(seconds: 5),
        persist: true,
        retry: true,
      );
    }
  }

  SnackBar _buildUndoSnackbar({
    required bool accessible,
    required ScaffoldMessengerState messenger,
    required ProviderContainer container,
    required TransactionRepository repository,
    required String transactionId,
    required String message,
    required AppLocalizations l10n,
    required DateTime Function() clock,
  }) {
    return SnackBar(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(message),
          if (!accessible) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.xxs),
            const _UndoCountdown(key: ValueKey<String>('capture-countdown')),
          ],
        ],
      ),
      duration: const Duration(seconds: 5),
      persist: accessible,
      action: SnackBarAction(
        key: const ValueKey<String>('capture-undo-action'),
        label: l10n.actionUndo,
        onPressed: () {
          unawaited(
            _undoTransaction(
              container: container,
              repository: repository,
              transactionId: transactionId,
              messenger: messenger,
              l10n: l10n,
              clock: clock,
            ),
          );
        },
      ),
    );
  }

  Future<void> _undoTransaction({
    required ProviderContainer container,
    required TransactionRepository repository,
    required String transactionId,
    required ScaffoldMessengerState messenger,
    required AppLocalizations l10n,
    required DateTime Function() clock,
  }) async {
    try {
      await repository.softDelete(transactionId, clock().toUtc());
      refreshCaptureLedger(container);
      messenger.removeCurrentSnackBar();
    } on Object {
      messenger.removeCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.captureUndoFailed),
          duration: const Duration(seconds: 5),
          persist: true,
          action: SnackBarAction(
            label: l10n.actionRetry,
            onPressed: () {
              unawaited(
                _undoTransaction(
                  container: container,
                  repository: repository,
                  transactionId: transactionId,
                  messenger: messenger,
                  l10n: l10n,
                  clock: clock,
                ),
              );
            },
          ),
        ),
      );
    }
  }

  static String? _trimmedOrNull(String value) {
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String _typeLabel(TransactionType type, AppLocalizations l10n) {
    return switch (type) {
      TransactionType.expense => l10n.transactionTypeExpense,
      TransactionType.income => l10n.transactionTypeIncome,
      TransactionType.transfer => l10n.transactionTypeTransfer,
      TransactionType.adjustment => l10n.adjustmentBadge,
    };
  }

  String _suggestionMeta(CaptureSuggestion suggestion, AppLocalizations l10n) {
    if (suggestion.type == TransactionType.transfer) {
      final String source = _accountById(suggestion.accountId)?.name ?? '—';
      final String target =
          _accountById(suggestion.targetAccountId)?.name ?? '—';
      return '${l10n.transactionTypeTransfer} · $source → $target';
    }
    final String category =
        _categoryById(suggestion.categoryId)?.name ??
        l10n.captureWithoutCategory;
    final String account = _accountById(suggestion.accountId)?.name ?? '—';
    return '${_typeLabel(suggestion.type, l10n)} · $category · $account';
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final List<CaptureSuggestion> suggestions = buildCaptureSuggestions(
      history: widget.data.history,
      currentType: _type,
      query: _titleAuto ? '' : _titleController.text,
      now: _now,
    );
    final bool isTransfer = _type == TransactionType.transfer;
    final Account? selectedAccount = _accountById(_accountId);
    final Account? selectedTarget = _accountById(_targetAccountId);
    final Category? selectedCategory = _categoryById(_categoryId);

    return Column(
      children: <Widget>[
        Expanded(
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
                    onRetry: () => unawaited(_requestSave(_pendingMode)),
                  ),
                  const SizedBox(height: SaldovoSpacing.md),
                ],
                Semantics(
                  container: true,
                  label: l10n.captureTypeLabel,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SegmentedButton<TransactionType>(
                      segments: <ButtonSegment<TransactionType>>[
                        ButtonSegment<TransactionType>(
                          value: TransactionType.expense,
                          label: _TypeTabLabel(
                            text: l10n.transactionTypeExpense,
                            selected: _type == TransactionType.expense,
                          ),
                        ),
                        ButtonSegment<TransactionType>(
                          value: TransactionType.income,
                          label: _TypeTabLabel(
                            text: l10n.transactionTypeIncome,
                            selected: _type == TransactionType.income,
                          ),
                        ),
                        ButtonSegment<TransactionType>(
                          value: TransactionType.transfer,
                          label: _TypeTabLabel(
                            text: l10n.transactionTypeTransfer,
                            selected: _type == TransactionType.transfer,
                          ),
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
                ),
                const SizedBox(height: SaldovoSpacing.lg),
                TextField(
                  key: const ValueKey<String>('capture-amount-field'),
                  controller: _amountController,
                  focusNode: _amountFocus,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  style: SaldovoTypography.amountLarge.copyWith(
                    color: colors.ink,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.captureAmountLabel,
                    prefixText: '${AppFormats.euroSymbol} ',
                    error: _errorWidget(CaptureField.amount, l10n),
                    helper: _errors.containsKey(CaptureField.amount)
                        ? null
                        : Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  l10n.captureAmountHint,
                                  style: SaldovoTypography.rowDetail.copyWith(
                                    color: colors.muted,
                                  ),
                                ),
                              ),
                              TextButton(
                                key: const ValueKey<String>(
                                  'capture-next-button',
                                ),
                                onPressed: _focusTitle,
                                child: Text(l10n.captureNext),
                              ),
                            ],
                          ),
                  ),
                  onChanged: (_) => _clearError(CaptureField.amount),
                  onSubmitted: (_) => _focusTitle(),
                ),
                const SizedBox(height: SaldovoSpacing.lg),
                TextField(
                  key: const ValueKey<String>('capture-title-field'),
                  controller: _titleController,
                  focusNode: _titleFocus,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: l10n.captureTitleLabel,
                    hintText: l10n.captureTitleHint,
                    error: _errorWidget(CaptureField.title, l10n),
                  ),
                  onChanged: (_) {
                    setState(() {
                      _titleAuto = false;
                      if (_errors.containsKey(CaptureField.title)) {
                        _errors = _withoutError(CaptureField.title);
                      }
                    });
                  },
                  onSubmitted: (_) => unawaited(_requestSave(_SaveMode.close)),
                ),
                const SizedBox(height: SaldovoSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: SectionHeading(l10n.captureSuggestionsHeading),
                    ),
                  ],
                ),
                const SizedBox(height: SaldovoSpacing.xs),
                if (suggestions.isEmpty)
                  Text(
                    l10n.captureSuggestionsEmpty,
                    style: SaldovoTypography.rowDetail.copyWith(
                      color: colors.muted,
                    ),
                  )
                else
                  for (final CaptureSuggestion suggestion in suggestions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: SaldovoSpacing.xs),
                      child: _SuggestionTile(
                        key: ValueKey<String>(
                          'capture-suggestion-${suggestion.type.name}-'
                          '${suggestion.normalizedTitle}',
                        ),
                        suggestion: suggestion,
                        meta: _suggestionMeta(suggestion, l10n),
                        currentType: _type,
                        typeLabel: _typeLabel,
                        l10n: l10n,
                        onTap: () => _applySuggestion(suggestion),
                      ),
                    ),
                const SizedBox(height: SaldovoSpacing.sm),
                _SummaryCard(
                  children: <Widget>[
                    if (isTransfer) ...<Widget>[
                      _SummaryRow(
                        key: const ValueKey<String>('capture-source-row'),
                        focusNode: _accountFocus,
                        label: l10n.captureSourceLabel,
                        value:
                            selectedAccount?.name ??
                            l10n.captureAccountRequired,
                        invalid: _errors.containsKey(CaptureField.account),
                        errorMessage: _errorWidget(CaptureField.account, l10n),
                        errorText: _errorText(CaptureField.account, l10n),
                        onTap: () => unawaited(_pickAccount(target: false)),
                      ),
                      _SummaryRow(
                        key: const ValueKey<String>('capture-target-row'),
                        focusNode: _targetFocus,
                        label: l10n.captureTargetLabel,
                        value:
                            selectedTarget?.name ??
                            l10n.captureTargetPlaceholder,
                        placeholder: selectedTarget == null,
                        invalid: _errors.containsKey(
                          CaptureField.targetAccount,
                        ),
                        errorMessage: _errorWidget(
                          CaptureField.targetAccount,
                          l10n,
                        ),
                        errorText: _errorText(CaptureField.targetAccount, l10n),
                        onTap: () => unawaited(_pickAccount(target: true)),
                      ),
                    ] else ...<Widget>[
                      _SummaryRow(
                        key: const ValueKey<String>('capture-category-row'),
                        focusNode: _categoryFocus,
                        leading: selectedCategory != null
                            ? Container(
                                width: SaldovoSizes.iconSmall,
                                height: SaldovoSizes.iconSmall,
                                decoration: BoxDecoration(
                                  color: categoryColorValue(
                                    selectedCategory.color,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: AppIcon(
                                  categoryIconData(selectedCategory.icon),
                                  size: 12,
                                  color: Colors.white,
                                ),
                              )
                            : null,
                        label: l10n.captureCategoryLabel,
                        value:
                            selectedCategory?.name ??
                            l10n.captureWithoutCategory,
                        placeholder: selectedCategory == null,
                        onTap: () => unawaited(_pickCategory()),
                      ),
                      _SummaryRow(
                        key: const ValueKey<String>('capture-account-row'),
                        focusNode: _accountFocus,
                        label: l10n.captureAccountLabel,
                        value:
                            selectedAccount?.name ??
                            l10n.captureAccountRequired,
                        invalid: _errors.containsKey(CaptureField.account),
                        errorMessage: _errorWidget(CaptureField.account, l10n),
                        errorText: _errorText(CaptureField.account, l10n),
                        onTap: () => unawaited(_pickAccount(target: false)),
                      ),
                    ],
                    _SummaryRow(
                      key: const ValueKey<String>('capture-date-row'),
                      focusNode: _dateFocus,
                      label: l10n.captureDateLabel,
                      value: AppFormats.date(_selectedDate),
                      invalid: _errors.containsKey(CaptureField.date),
                      errorMessage: _errorWidget(CaptureField.date, l10n),
                      errorText: _errorText(CaptureField.date, l10n),
                      onTap: () => unawaited(_pickDate()),
                    ),
                    _SummaryRow(
                      key: const ValueKey<String>('capture-more-row'),
                      label: _moreOpen ? l10n.captureLess : l10n.captureMore,
                      value: _moreOpen
                          ? l10n.captureMoreHideSummary
                          : l10n.captureMoreSummary,
                      trailingIcon: _moreOpen
                          ? Icons.expand_less
                          : Icons.more_horiz,
                      onTap: () => setState(() => _moreOpen = !_moreOpen),
                    ),
                  ],
                ),
                if (_moreOpen) ...<Widget>[
                  const SizedBox(height: SaldovoSpacing.md),
                  if (!isTransfer) ...<Widget>[
                    TextField(
                      key: const ValueKey<String>('capture-payee-field'),
                      controller: _payeeController,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.capturePayeeLabel,
                      ),
                    ),
                    const SizedBox(height: SaldovoSpacing.md),
                  ],
                  TextField(
                    key: const ValueKey<String>('capture-note-field'),
                    controller: _noteController,
                    maxLines: 2,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l10n.captureNoteLabel,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (_inlineSnackMessage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SaldovoSpacing.md,
              SaldovoSpacing.xs,
              SaldovoSpacing.md,
              0,
            ),
            child: _InlineUndoSnackbar(
              key: const ValueKey<String>('capture-inline-snackbar'),
              message: _inlineSnackMessage!,
              actionLabel: _inlineSnackTransactionId == null
                  ? null
                  : (_inlineSnackIsRetry ? l10n.actionRetry : l10n.actionUndo),
              showCountdown:
                  _inlineSnackTransactionId != null &&
                  !_inlineSnackPersistent &&
                  !MediaQuery.of(context).accessibleNavigation,
              onAction: _inlineSnackTransactionId == null
                  ? null
                  : () {
                      final ProviderContainer container =
                          ProviderScope.containerOf(context, listen: false);
                      final TransactionRepository repository = ref.read(
                        transactionRepositoryProvider,
                      );
                      unawaited(
                        _undoInline(
                          transactionId: _inlineSnackTransactionId!,
                          container: container,
                          repository: repository,
                          l10n: l10n,
                        ),
                      );
                    },
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(top: BorderSide(color: colors.line)),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(
              SaldovoSpacing.md,
              SaldovoSpacing.sm,
              SaldovoSpacing.md,
              SaldovoSpacing.sm,
            ),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: SaldovoSpacing.xs,
              runSpacing: SaldovoSpacing.xs,
              children: <Widget>[
                OutlinedButton(
                  key: const ValueKey<String>('capture-save-and-new'),
                  onPressed: _saving
                      ? null
                      : () => unawaited(_requestSave(_SaveMode.saveAndNew)),
                  child: Text(l10n.captureSaveAndNew),
                ),
                FilledButton(
                  key: const ValueKey<String>('capture-save'),
                  onPressed: _saving
                      ? null
                      : () => unawaited(_requestSave(_SaveMode.close)),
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
        ),
      ],
    );
  }
}

class _CaptureInlineError extends StatelessWidget {
  const _CaptureInlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Semantics(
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
              message,
              style: SaldovoTypography.rowDetail.copyWith(
                color: colors.negative,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeTabLabel extends StatelessWidget {
  const _TypeTabLabel({required this.text, required this.selected});

  final String text;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: selected
          ? const TextStyle(decoration: TextDecoration.underline)
          : null,
    );
  }
}

class _UndoCountdown extends StatefulWidget {
  const _UndoCountdown({super.key});

  @override
  State<_UndoCountdown> createState() => _UndoCountdownState();
}

class _UndoCountdownState extends State<_UndoCountdown> {
  int _remaining = 5;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remaining <= 1) {
        timer.cancel();
        setState(() => _remaining = 0);
        return;
      }
      setState(() => _remaining -= 1);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle base = DefaultTextStyle.of(context).style;
    return ExcludeSemantics(
      child: Text(
        context.l10n.captureSecondsRemaining(_remaining),
        style: base.copyWith(fontSize: 11),
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    super.key,
    required this.suggestion,
    required this.meta,
    required this.currentType,
    required this.typeLabel,
    required this.l10n,
    required this.onTap,
  });

  final CaptureSuggestion suggestion;
  final String meta;
  final TransactionType currentType;
  final String Function(TransactionType, AppLocalizations) typeLabel;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final bool switchesType = suggestion.type != currentType;
    final String countLabel = l10n.captureSuggestionCount(suggestion.count);
    final String? switchLabel = switchesType
        ? l10n.captureSuggestionSwitch(typeLabel(suggestion.type, l10n))
        : null;
    final String semanticsLabel = <String>[
      suggestion.title,
      meta,
      ?switchLabel,
      countLabel,
    ].join(', ');
    return AppTappable(
      semanticsLabel: semanticsLabel,
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(SaldovoRadii.field),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: SaldovoSpacing.sm,
          vertical: SaldovoSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(SaldovoRadii.field),
          border: Border.all(color: colors.line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    suggestion.title,
                    style: SaldovoTypography.rowTitle.copyWith(
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: SaldovoSpacing.xxs),
                  Text(
                    meta,
                    style: SaldovoTypography.rowDetail.copyWith(
                      color: colors.muted,
                    ),
                  ),
                  if (switchesType) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.xxs),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.accentSoft,
                        borderRadius: BorderRadius.circular(SaldovoRadii.pill),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: SaldovoSpacing.xs,
                          vertical: 2,
                        ),
                        child: Text(
                          switchLabel!,
                          style: SaldovoTypography.label.copyWith(
                            color: colors.accentText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: SaldovoSpacing.xs),
            Text(
              countLabel,
              style: SaldovoTypography.label.copyWith(color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        border: Border.all(color: colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _InlineUndoSnackbar extends StatelessWidget {
  const _InlineUndoSnackbar({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.showCountdown = false,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool showCountdown;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.snackBg,
          borderRadius: BorderRadius.circular(SaldovoRadii.field),
        ),
        child: DefaultTextStyle(
          style: SaldovoTypography.snackbar.copyWith(color: colors.snackInk),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              SaldovoSpacing.sm,
              SaldovoSpacing.xs,
              SaldovoSpacing.xs,
              SaldovoSpacing.xs,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(message),
                      if (showCountdown) ...<Widget>[
                        const SizedBox(height: SaldovoSpacing.xxs),
                        const _UndoCountdown(),
                      ],
                    ],
                  ),
                ),
                if (actionLabel != null && onAction != null)
                  TextButton(
                    key: const ValueKey<String>('capture-inline-undo'),
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      foregroundColor: colors.snackAction,
                    ),
                    child: Text(actionLabel!),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    Key? key,
    required this.label,
    required this.value,
    required this.onTap,
    this.focusNode,
    this.leading,
    this.trailingIcon = Icons.chevron_right,
    this.placeholder = false,
    this.invalid = false,
    this.errorMessage,
    this.errorText,
  }) : rowKey = key;

  final Key? rowKey;
  final FocusNode? focusNode;
  final Widget? leading;
  final String label;
  final String value;
  final VoidCallback onTap;
  final IconData trailingIcon;
  final bool placeholder;
  final bool invalid;
  final Widget? errorMessage;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final Widget content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SaldovoSpacing.md,
        vertical: SaldovoSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          if (leading != null) ...<Widget>[
            leading!,
            const SizedBox(width: SaldovoSpacing.xs),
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
                Text(
                  value,
                  style: SaldovoTypography.rowTitle.copyWith(
                    color: placeholder ? colors.muted : colors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: SaldovoSpacing.xs),
          AppIcon(
            trailingIcon,
            size: SaldovoSizes.iconSmall,
            color: colors.muted,
          ),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AppTappable(
            key: rowKey,
            focusNode: focusNode,
            semanticsLabel: errorText == null
                ? '$label, $value'
                : '$label, $value, $errorText',
            excludeSemantics: true,
            borderRadius: BorderRadius.zero,
            onTap: onTap,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: invalid
                  ? BoxDecoration(
                      border: Border(
                        left: BorderSide(color: colors.negative, width: 3),
                      ),
                    )
                  : const BoxDecoration(),
              child: content,
            ),
          ),
          if (errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SaldovoSpacing.md,
                0,
                SaldovoSpacing.md,
                SaldovoSpacing.xs,
              ),
              child: errorMessage!,
            ),
        ],
      ),
    );
  }
}
