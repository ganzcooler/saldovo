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
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/section_heading.dart';
import '../domain/account.dart';
import '../domain/account_form_validation.dart';
import '../domain/account_opening.dart';
import '../domain/account_validation.dart';
import 'account_form_components.dart';
import 'account_presentation.dart';

typedef AccountFormSubmit = Future<void> Function(AccountOpening opening);

enum _FormField { name, balance, openingDate, iban }

enum _FieldError {
  nameRequired,
  nameDuplicate,
  balanceInvalid,
  openingDateInvalid,
  ibanInvalid,
  ibanDuplicate,
}

/// One-step account creation form shared by onboarding, the start page empty
/// state and capture's blocked state.
class AccountFormScreen extends StatefulWidget {
  const AccountFormScreen({
    super.key,
    required this.onSubmit,
    this.initialIban,
  });

  final AccountFormSubmit onSubmit;

  /// Optional prefilled IBAN, e.g. detected during CSV import.
  final String? initialIban;

  @override
  State<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends State<AccountFormScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _balanceController = TextEditingController();
  late final TextEditingController _ibanController;
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _balanceFocus = FocusNode();
  final FocusNode _dateFocus = FocusNode();
  final FocusNode _ibanFocus = FocusNode();

  AccountType _type = AccountType.asset;
  AccountIcon _icon = AccountIcon.bank;
  bool _iconTouched = false;
  AccountSign _sign = AccountSign.positive;
  bool _signTouched = false;
  DateTime? _openingDate;
  Map<_FormField, _FieldError> _errors = <_FormField, _FieldError>{};
  bool _saving = false;
  Object? _saveError;

  @override
  void initState() {
    super.initState();
    _ibanController = TextEditingController(text: widget.initialIban ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    _ibanController.dispose();
    _nameFocus.dispose();
    _balanceFocus.dispose();
    _dateFocus.dispose();
    _ibanFocus.dispose();
    super.dispose();
  }

  DateTime _today() {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool get _showOpeningDate {
    final int? cents = parseAccountAmountToCents(_balanceController.text);
    return cents != null && cents != 0;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return AppScreenScaffold(
      title: l10n.accountFormTitle,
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
            TextField(
              key: const ValueKey<String>('account-name-field'),
              controller: _nameController,
              focusNode: _nameFocus,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.accountNameLabel,
                error: _fieldErrorWidget(_errors[_FormField.name], l10n),
              ),
              onChanged: (_) => _clearError(_FormField.name),
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            SectionHeading(l10n.accountTypeLabel),
            const SizedBox(height: SaldovoSpacing.xs),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<AccountType>(
                segments: <ButtonSegment<AccountType>>[
                  ButtonSegment<AccountType>(
                    value: AccountType.asset,
                    label: Text(l10n.accountTypeAsset),
                  ),
                  ButtonSegment<AccountType>(
                    value: AccountType.liability,
                    label: Text(l10n.accountTypeLiability),
                  ),
                ],
                selected: <AccountType>{_type},
                onSelectionChanged: (Set<AccountType> selection) {
                  if (selection.isEmpty) {
                    return;
                  }
                  final AccountType next = selection.first;
                  setState(() {
                    _type = next;
                    if (!_iconTouched) {
                      _icon = next.defaultIcon;
                    }
                    if (!_signTouched) {
                      _sign = next == AccountType.liability
                          ? AccountSign.negative
                          : AccountSign.positive;
                    }
                  });
                },
              ),
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            SectionHeading(l10n.accountIconLabel),
            const SizedBox(height: SaldovoSpacing.xs),
            AccountIconChooser(
              selected: _icon,
              onSelected: (AccountIcon icon) {
                setState(() {
                  _icon = icon;
                  _iconTouched = true;
                });
              },
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const ValueKey<String>('account-balance-field'),
                    controller: _balanceController,
                    focusNode: _balanceFocus,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.accountBalanceLabel,
                      helperText: l10n.accountBalanceHint,
                      error: _fieldErrorWidget(
                        _errors[_FormField.balance],
                        l10n,
                      ),
                    ),
                    onChanged: _handleBalanceChanged,
                  ),
                ),
                const SizedBox(width: SaldovoSpacing.xs),
                AccountSignToggle(
                  sign: _sign,
                  semanticsLabel: l10n.accountBalanceLabel,
                  onChanged: (AccountSign sign) {
                    setState(() {
                      _sign = sign;
                      _signTouched = true;
                    });
                  },
                ),
              ],
            ),
            if (_showOpeningDate) ...<Widget>[
              const SizedBox(height: SaldovoSpacing.md),
              SectionHeading(l10n.accountOpeningDateLabel),
              const SizedBox(height: SaldovoSpacing.xs),
              AppTappable(
                key: const ValueKey<String>('account-opening-date-field'),
                focusNode: _dateFocus,
                semanticsLabel:
                    '${l10n.accountOpeningDateLabel}, ${AppFormats.date(_openingDate ?? _today())}',
                excludeSemantics: true,
                onTap: () => unawaited(_pickOpeningDate()),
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
                      color: _errors.containsKey(_FormField.openingDate)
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
                          AppFormats.date(_openingDate ?? _today()),
                          style: SaldovoTypography.body.copyWith(
                            color: colors.ink,
                          ),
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
              if (_errors[_FormField.openingDate] case final _FieldError error)
                Padding(
                  padding: const EdgeInsets.only(top: SaldovoSpacing.xxs),
                  child: _fieldErrorWidget(error, l10n),
                ),
            ],
            const SizedBox(height: SaldovoSpacing.lg),
            TextField(
              key: const ValueKey<String>('account-iban-field'),
              controller: _ibanController,
              focusNode: _ibanFocus,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l10n.accountIbanLabel,
                error: _fieldErrorWidget(_errors[_FormField.iban], l10n),
              ),
              onChanged: (_) => _clearError(_FormField.iban),
              onSubmitted: (_) => unawaited(_save()),
            ),
            const SizedBox(height: SaldovoSpacing.xl),
            FilledButton(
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

  Widget? _fieldErrorWidget(_FieldError? error, AppLocalizations l10n) {
    if (error == null) {
      return null;
    }
    final String message = switch (error) {
      _FieldError.nameRequired => l10n.accountNameRequired,
      _FieldError.nameDuplicate => l10n.accountNameDuplicate,
      _FieldError.balanceInvalid => l10n.accountBalanceInvalid,
      _FieldError.openingDateInvalid => l10n.accountOpeningDateInvalid,
      _FieldError.ibanInvalid => l10n.accountIbanInvalid,
      _FieldError.ibanDuplicate => l10n.accountIbanDuplicate,
    };
    return AccountInlineError(message: message);
  }

  void _clearError(_FormField field) {
    if (!_errors.containsKey(field)) {
      return;
    }
    setState(() {
      _errors = Map<_FormField, _FieldError>.of(_errors)..remove(field);
    });
  }

  void _handleBalanceChanged(String value) {
    final int? parsed = parseAccountAmountToCents(value);
    setState(() {
      _errors = Map<_FormField, _FieldError>.of(_errors)
        ..remove(_FormField.balance);
      if (value.trim().isEmpty || parsed == 0) {
        _openingDate = null;
      } else if (parsed != null) {
        _openingDate ??= _today();
      }
    });
  }

  Future<void> _pickOpeningDate() async {
    final AppLocalizations l10n = context.l10n;
    final DateTime today = _today();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _openingDate ?? today,
      firstDate: DateTime(1900),
      lastDate: today,
      helpText: l10n.accountOpeningDateLabel,
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() {
      _openingDate = DateTime(picked.year, picked.month, picked.day);
      _errors = Map<_FormField, _FieldError>.of(_errors)
        ..remove(_FormField.openingDate);
    });
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final Map<_FormField, _FieldError> errors = <_FormField, _FieldError>{};
    final String name = _nameController.text;
    if (name.trim().isEmpty) {
      errors[_FormField.name] = _FieldError.nameRequired;
    }

    int signedCents = 0;
    final String balanceText = _balanceController.text.trim();
    if (balanceText.isNotEmpty) {
      final int? parsed = parseAccountAmountToCents(balanceText);
      if (parsed == null) {
        errors[_FormField.balance] = _FieldError.balanceInvalid;
      } else {
        signedCents = _sign == AccountSign.negative ? -parsed : parsed;
      }
    }

    DateTime? date = _openingDate;
    String? dateString;
    if (!errors.containsKey(_FormField.balance) && signedCents != 0) {
      date ??= _today();
      final String candidate = WallClock.formatDate(date);
      if (!isValidOpeningBalanceDate(candidate, DateTime.now())) {
        errors[_FormField.openingDate] = _FieldError.openingDateInvalid;
      } else {
        dateString = candidate;
      }
    }

    final String? normalizedIban = normalizeIban(_ibanController.text);
    if (normalizedIban != null && !isValidIban(normalizedIban)) {
      errors[_FormField.iban] = _FieldError.ibanInvalid;
    }

    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _openingDate = date;
      });
      _focusFirstError(errors);
      return;
    }

    setState(() {
      _saving = true;
      _saveError = null;
      _errors = <_FormField, _FieldError>{};
      _openingDate = date;
    });

    final AccountOpening opening = AccountOpening(
      name: name,
      type: _type,
      icon: _icon,
      iban: normalizedIban,
      openingBalanceCents: signedCents == 0 ? null : signedCents,
      openingBalanceDate: dateString,
    );

    try {
      await widget.onSubmit(opening);
      if (mounted) {
        setState(() => _saving = false);
      }
    } on ValidationFailure catch (failure) {
      if (!mounted) {
        return;
      }
      final ({_FormField field, _FieldError error})? mapped =
          switch (failure.field) {
            'name' => (field: _FormField.name, error: _FieldError.nameRequired),
            'nameDuplicate' => (
              field: _FormField.name,
              error: _FieldError.nameDuplicate,
            ),
            'ibanDuplicate' => (
              field: _FormField.iban,
              error: _FieldError.ibanDuplicate,
            ),
            'iban' => (field: _FormField.iban, error: _FieldError.ibanInvalid),
            'openingBalanceDate' => (
              field: _FormField.openingDate,
              error: _FieldError.openingDateInvalid,
            ),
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
        _errors = <_FormField, _FieldError>{mapped.field: mapped.error};
      });
      _focusFirstError(<_FormField, _FieldError>{mapped.field: mapped.error});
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

  void _focusFirstError(Map<_FormField, _FieldError> errors) {
    for (final _FormField field in _FormField.values) {
      if (!errors.containsKey(field)) {
        continue;
      }
      final FocusNode node = switch (field) {
        _FormField.name => _nameFocus,
        _FormField.balance => _balanceFocus,
        _FormField.openingDate => _dateFocus,
        _FormField.iban => _ibanFocus,
      };
      node.requestFocus();
      return;
    }
  }
}
