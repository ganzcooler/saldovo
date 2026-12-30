import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/time/wall_clock.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/section_heading.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/domain/account_form_validation.dart';
import '../../accounts/presentation/account_form_components.dart';
import '../domain/adjustment_rules.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';

DateTime _systemNow() => DateTime.now();

Future<Transaction?> showAdjustmentEditorSheet({
  required BuildContext context,
  required Transaction adjustment,
  required Account account,
  required TransactionRepository repository,
  DateTime Function() clock = _systemNow,
}) {
  return showAppSheet<Transaction>(
    context: context,
    title: context.l10n.adjustmentEditTitle,
    child: _AdjustmentEditorForm(
      adjustment: adjustment,
      account: account,
      repository: repository,
      clock: clock,
    ),
  );
}

enum _AdjustmentField { amount, date }

enum _AdjustmentError { amountInvalid, amountZero, dateInvalid }

class _AdjustmentEditorForm extends StatefulWidget {
  const _AdjustmentEditorForm({
    required this.adjustment,
    required this.account,
    required this.repository,
    required this.clock,
  });

  final Transaction adjustment;
  final Account account;
  final TransactionRepository repository;
  final DateTime Function() clock;

  @override
  State<_AdjustmentEditorForm> createState() => _AdjustmentEditorFormState();
}

class _AdjustmentEditorFormState extends State<_AdjustmentEditorForm> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  final FocusNode _amountFocus = FocusNode();
  final FocusNode _dateFocus = FocusNode();
  late AccountSign _sign;
  late DateTime _selectedDate;
  Map<_AdjustmentField, _AdjustmentError> _errors =
      <_AdjustmentField, _AdjustmentError>{};
  bool _saving = false;
  Object? _saveError;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: formatAccountAmountInput(widget.adjustment.amountCents),
    );
    _noteController = TextEditingController(text: widget.adjustment.note ?? '');
    _sign = widget.adjustment.amountCents < 0
        ? AccountSign.negative
        : AccountSign.positive;
    final DateTime now = widget.clock();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final String existingDate = widget.adjustment.occurredAt.substring(0, 10);
    _selectedDate = DateTime.tryParse(existingDate) ?? today;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _amountFocus.dispose();
    _dateFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _ReadOnlyRow(
          label: l10n.adjustmentTitleLabel,
          value: widget.adjustment.title,
        ),
        const SizedBox(height: SaldovoSpacing.xs),
        _ReadOnlyRow(
          label: l10n.adjustmentTypeLabel,
          value: l10n.adjustmentTypeValue,
        ),
        const SizedBox(height: SaldovoSpacing.xs),
        _ReadOnlyRow(
          label: l10n.adjustmentAccountLabel,
          value: widget.account.name,
        ),
        const SizedBox(height: SaldovoSpacing.lg),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: TextField(
                key: const ValueKey<String>('adjustment-amount-field'),
                controller: _amountController,
                focusNode: _amountFocus,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.adjustmentAmountLabel,
                  error: _errorWidget(_errors[_AdjustmentField.amount], l10n),
                ),
                onChanged: (_) => _clearError(_AdjustmentField.amount),
              ),
            ),
            const SizedBox(width: SaldovoSpacing.xs),
            AccountSignToggle(
              sign: _sign,
              semanticsLabel: l10n.adjustmentAmountLabel,
              onChanged: (AccountSign sign) => setState(() => _sign = sign),
            ),
          ],
        ),
        const SizedBox(height: SaldovoSpacing.md),
        SectionHeading(l10n.adjustmentDateLabel),
        const SizedBox(height: SaldovoSpacing.xs),
        AppTappable(
          key: const ValueKey<String>('adjustment-date-field'),
          focusNode: _dateFocus,
          semanticsLabel:
              '${l10n.adjustmentDateLabel}, ${AppFormats.date(_selectedDate)}',
          excludeSemantics: true,
          onTap: () => unawaited(_pickDate()),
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
                color: _errors.containsKey(_AdjustmentField.date)
                    ? colors.negative
                    : colors.muted,
              ),
            ),
            child: Row(
              children: <Widget>[
                AppIcon(
                  Icons.calendar_today_outlined,
                  size: SaldovoSizes.iconSmall,
                  color: colors.muted,
                ),
                const SizedBox(width: SaldovoSpacing.sm),
                Expanded(
                  child: Text(
                    AppFormats.date(_selectedDate),
                    style: SaldovoTypography.body.copyWith(color: colors.ink),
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
        if (_errors[_AdjustmentField.date] case final _AdjustmentError error)
          Padding(
            padding: const EdgeInsets.only(top: SaldovoSpacing.xxs),
            child: AccountInlineError(message: _errorText(error, l10n)),
          ),
        const SizedBox(height: SaldovoSpacing.lg),
        TextField(
          key: const ValueKey<String>('adjustment-note-field'),
          controller: _noteController,
          maxLines: 2,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(labelText: l10n.adjustmentNoteLabel),
        ),
        if (_saveError != null) ...<Widget>[
          const SizedBox(height: SaldovoSpacing.md),
          ErrorBanner(
            message: appErrorMessage(_saveError!, l10n),
            onRetry: () => unawaited(_save()),
          ),
        ],
        const SizedBox(height: SaldovoSpacing.xl),
        FilledButton(
          key: const ValueKey<String>('adjustment-save-button'),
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
    );
  }

  Widget? _errorWidget(_AdjustmentError? error, AppLocalizations l10n) {
    if (error == null) {
      return null;
    }
    return AccountInlineError(message: _errorText(error, l10n));
  }

  String _errorText(_AdjustmentError error, AppLocalizations l10n) {
    return switch (error) {
      _AdjustmentError.amountInvalid => l10n.adjustmentAmountInvalid,
      _AdjustmentError.amountZero => l10n.adjustmentAmountNonZero,
      _AdjustmentError.dateInvalid => l10n.adjustmentDateInvalid,
    };
  }

  void _clearError(_AdjustmentField field) {
    if (!_errors.containsKey(field)) {
      return;
    }
    setState(() {
      _errors = Map<_AdjustmentField, _AdjustmentError>.of(_errors)
        ..remove(field);
    });
  }

  Future<void> _pickDate() async {
    final DateTime now = widget.clock();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime initial = _selectedDate.isAfter(today)
        ? today
        : _selectedDate;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: today,
      helpText: context.l10n.adjustmentDateLabel,
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day);
      _errors = Map<_AdjustmentField, _AdjustmentError>.of(_errors)
        ..remove(_AdjustmentField.date);
    });
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final Map<_AdjustmentField, _AdjustmentError> errors =
        <_AdjustmentField, _AdjustmentError>{};
    final int? parsed = parseAccountAmountToCents(_amountController.text);
    if (parsed == null) {
      errors[_AdjustmentField.amount] = _AdjustmentError.amountInvalid;
    } else if (parsed == 0) {
      errors[_AdjustmentField.amount] = _AdjustmentError.amountZero;
    }
    final DateTime now = widget.clock();
    final String date = WallClock.formatDate(_selectedDate);
    if (!WallClock.isValidDateNotFuture(date, now)) {
      errors[_AdjustmentField.date] = _AdjustmentError.dateInvalid;
    }
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      if (errors.containsKey(_AdjustmentField.amount)) {
        _amountFocus.requestFocus();
      } else if (errors.containsKey(_AdjustmentField.date)) {
        _dateFocus.requestFocus();
      }
      return;
    }
    final int signed = _sign.apply(parsed!);
    final String occurredAt = editedAdjustmentOccurredAt(
      existingOccurredAt: widget.adjustment.occurredAt,
      title: widget.adjustment.title,
      date: date,
      now: now,
    );
    final String noteText = _noteController.text.trim();
    final Transaction updated = widget.adjustment.copyWith(
      amountCents: signed,
      occurredAt: occurredAt,
      note: noteText.isEmpty ? null : noteText,
    );
    setState(() {
      _saving = true;
      _saveError = null;
      _errors = <_AdjustmentField, _AdjustmentError>{};
    });
    try {
      await widget.repository.update(updated, now: now);
      if (mounted) {
        Navigator.of(context).pop(updated);
      }
    } on ValidationFailure catch (failure) {
      if (!mounted) {
        return;
      }
      if (failure.field == 'amount') {
        setState(() {
          _saving = false;
          _errors = <_AdjustmentField, _AdjustmentError>{
            _AdjustmentField.amount: _AdjustmentError.amountZero,
          };
        });
        _amountFocus.requestFocus();
      } else if (failure.field == 'occurredAt') {
        setState(() {
          _saving = false;
          _errors = <_AdjustmentField, _AdjustmentError>{
            _AdjustmentField.date: _AdjustmentError.dateInvalid,
          };
        });
        _dateFocus.requestFocus();
      } else {
        setState(() {
          _saving = false;
          _saveError = failure;
        });
      }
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

class _ReadOnlyRow extends StatelessWidget {
  const _ReadOnlyRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Semantics(
      container: true,
      label: '$label, $value',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
          ),
          const SizedBox(height: SaldovoSpacing.xxs),
          Text(
            value,
            style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
          ),
        ],
      ),
    );
  }
}
