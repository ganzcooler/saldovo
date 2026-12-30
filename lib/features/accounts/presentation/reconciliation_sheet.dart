import 'dart:async';

import 'package:material_ui/material_ui.dart';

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
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/section_heading.dart';
import '../domain/account.dart';
import '../domain/account_form_validation.dart';
import '../domain/account_reconciliation.dart';
import '../domain/account_repository.dart';
import 'account_form_components.dart';

DateTime _systemNow() => DateTime.now();

Future<ReconciliationOutcome?> showReconciliationSheet({
  required BuildContext context,
  required Account account,
  required AccountRepository repository,
  DateTime Function() clock = _systemNow,
}) {
  return showAppSheet<ReconciliationOutcome>(
    context: context,
    title: context.l10n.reconcileTitle,
    child: _ReconciliationForm(
      account: account,
      repository: repository,
      clock: clock,
    ),
  );
}

class _ReconciliationForm extends StatefulWidget {
  const _ReconciliationForm({
    required this.account,
    required this.repository,
    required this.clock,
  });

  final Account account;
  final AccountRepository repository;
  final DateTime Function() clock;

  @override
  State<_ReconciliationForm> createState() => _ReconciliationFormState();
}

class _ReconciliationFormState extends State<_ReconciliationForm> {
  final TextEditingController _actualController = TextEditingController();
  final FocusNode _actualFocus = FocusNode();
  late AccountSign _sign;
  late DateTime _selectedDate;
  bool _loadingComputed = true;
  int? _computedCents;
  Object? _computedError;
  int _computedRequestId = 0;
  bool _submitting = false;
  Object? _submitError;
  bool _amountInvalid = false;

  @override
  void initState() {
    super.initState();
    final DateTime now = widget.clock();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _sign = widget.account.type == AccountType.liability
        ? AccountSign.negative
        : AccountSign.positive;
    unawaited(_loadComputed());
  }

  @override
  void dispose() {
    _actualController.dispose();
    _actualFocus.dispose();
    super.dispose();
  }

  Future<void> _loadComputed() async {
    final int requestId = ++_computedRequestId;
    setState(() {
      _loadingComputed = true;
      _computedError = null;
    });
    try {
      final int cents = await widget.repository.balanceAtEndOfDay(
        accountId: widget.account.id,
        date: WallClock.formatDate(_selectedDate),
        now: widget.clock(),
      );
      if (!mounted || requestId != _computedRequestId) {
        return;
      }
      setState(() {
        _computedCents = cents;
        _loadingComputed = false;
      });
    } on Exception catch (error) {
      if (!mounted || requestId != _computedRequestId) {
        return;
      }
      setState(() {
        _computedError = error;
        _loadingComputed = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final int? parsed = parseAccountAmountToCents(_actualController.text);
    final int? actual = parsed == null ? null : _sign.apply(parsed);
    final int? difference = actual == null || _computedCents == null
        ? null
        : actual - _computedCents!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SectionHeading(l10n.reconcileCalculatedLabel),
        const SizedBox(height: SaldovoSpacing.xs),
        if (_computedError != null)
          ErrorBanner(
            message: l10n.reconcileCalculatedLoadError,
            onRetry: () => unawaited(_loadComputed()),
          )
        else if (_computedCents == null)
          const Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else ...<Widget>[
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppFormats.currencyCents(_computedCents!),
              style: SaldovoTypography.amountLarge.copyWith(color: colors.ink),
            ),
          ),
          if (_loadingComputed)
            const Padding(
              padding: EdgeInsets.only(top: SaldovoSpacing.xxs),
              child: LinearProgressIndicator(minHeight: 2),
            ),
        ],
        const SizedBox(height: SaldovoSpacing.lg),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: TextField(
                key: const ValueKey<String>('reconcile-actual-field'),
                controller: _actualController,
                focusNode: _actualFocus,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.reconcileActualLabel,
                  error: _amountInvalid
                      ? AccountInlineError(message: l10n.reconcileActualInvalid)
                      : null,
                ),
                onChanged: (_) => setState(() => _amountInvalid = false),
              ),
            ),
            const SizedBox(width: SaldovoSpacing.xs),
            AccountSignToggle(
              sign: _sign,
              semanticsLabel: l10n.reconcileActualLabel,
              onChanged: (AccountSign sign) => setState(() => _sign = sign),
            ),
          ],
        ),
        const SizedBox(height: SaldovoSpacing.md),
        SectionHeading(l10n.reconcileDateLabel),
        const SizedBox(height: SaldovoSpacing.xs),
        AppTappable(
          key: const ValueKey<String>('reconcile-date-field'),
          semanticsLabel:
              '${l10n.reconcileDateLabel}, ${AppFormats.date(_selectedDate)}',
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
              border: Border.all(color: colors.muted),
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
        const SizedBox(height: SaldovoSpacing.lg),
        Semantics(
          container: true,
          label:
              '${l10n.reconcileDifferenceLabel}, '
              '${difference == null ? '—' : AppFormats.semanticCurrencyCents(difference)}',
          excludeSemantics: true,
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.reconcileDifferenceLabel,
                  style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
                ),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    difference == null
                        ? '—'
                        : AppFormats.currencyCents(difference),
                    style: SaldovoTypography.amountLarge.copyWith(
                      color: difference == null
                          ? colors.muted
                          : difference < 0
                          ? colors.negative
                          : colors.positive,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_submitError != null) ...<Widget>[
          const SizedBox(height: SaldovoSpacing.md),
          ErrorBanner(
            message: appErrorMessage(_submitError!, l10n),
            onRetry: () => unawaited(_submit()),
          ),
        ],
        const SizedBox(height: SaldovoSpacing.xl),
        FilledButton(
          key: const ValueKey<String>('reconcile-submit-button'),
          onPressed: _submitting ? null : () => unawaited(_submit()),
          child: _submitting
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: SaldovoSpacing.xs),
                    Text(l10n.reconcileSubmit),
                  ],
                )
              : Text(l10n.reconcileSubmit),
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final DateTime now = widget.clock();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isAfter(today) ? today : _selectedDate,
      firstDate: DateTime(1900),
      lastDate: today,
      helpText: context.l10n.reconcileDateLabel,
    );
    if (!mounted || picked == null) {
      return;
    }
    final DateTime next = DateTime(picked.year, picked.month, picked.day);
    if (next == _selectedDate) {
      return;
    }
    setState(() => _selectedDate = next);
    await _loadComputed();
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    final int? parsed = parseAccountAmountToCents(_actualController.text);
    if (parsed == null) {
      setState(() => _amountInvalid = true);
      _actualFocus.requestFocus();
      return;
    }
    final int actual = _sign.apply(parsed);
    setState(() {
      _submitting = true;
      _submitError = null;
      _amountInvalid = false;
    });
    try {
      final ReconciliationOutcome outcome = await widget.repository.reconcile(
        accountId: widget.account.id,
        actualBalanceCents: actual,
        date: WallClock.formatDate(_selectedDate),
        now: widget.clock(),
      );
      if (mounted) {
        Navigator.of(context).pop(outcome);
      }
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _submitting = false;
        _submitError = error;
      });
    }
  }
}
