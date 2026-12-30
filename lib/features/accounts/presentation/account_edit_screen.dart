import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../../../core/widgets/section_heading.dart';
import '../data/account_repository_provider.dart';
import '../domain/account.dart';
import '../domain/account_validation.dart';
import 'account_form_components.dart';
import 'account_presentation.dart';
import 'account_queries.dart';

typedef AccountEditSubmit = Future<void> Function({
  required String name,
  required AccountIcon icon,
  String? iban,
});

enum _EditField { name, iban }

enum _EditFieldError { nameRequired, nameDuplicate, ibanInvalid, ibanDuplicate }

/// Edits name, icon and IBAN of an account; type stays read-only.
class AccountEditScreen extends ConsumerWidget {
  const AccountEditScreen({super.key, required this.accountId});

  final String accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<List<Account>> accounts = ref.watch(allAccountsProvider);
    return accounts.when(
      loading: () => AppScreenScaffold(
        title: l10n.accountEditTitle,
        showBackButton: true,
        child: const DelayedSkeleton(
          child: Padding(
            padding: EdgeInsets.only(top: SaldovoSpacing.md),
            child: Column(children: <Widget>[SkeletonRow(), SkeletonRow()]),
          ),
        ),
      ),
      error: (Object error, StackTrace stackTrace) => AppScreenScaffold(
        title: l10n.accountEditTitle,
        showBackButton: true,
        child: ScreenErrorState(
          title: l10n.accountDetailLoadError,
          description: l10n.errorUnexpected,
          onRetry: () => ref.invalidate(allAccountsProvider),
        ),
      ),
      data: (List<Account> accounts) {
        Account? account;
        for (final Account candidate in accounts) {
          if (candidate.id == accountId) {
            account = candidate;
            break;
          }
        }
        if (account == null) {
          return AppScreenScaffold(
            title: l10n.accountEditTitle,
            showBackButton: true,
            child: EmptyState.full(
              icon: Icons.search_off,
              title: l10n.notFoundTitle,
              description: l10n.accountDetailNotFoundDescription,
            ),
          );
        }
        final Account current = account;
        return _AccountEditForm(
          key: ValueKey<String>('account-edit-${current.id}'),
          account: current,
          onSubmit:
              ({
                required String name,
                required AccountIcon icon,
                String? iban,
              }) async {
                final Account updated = await ref
                    .read(accountRepositoryProvider)
                    .updateDetails(
                      id: current.id,
                      name: name,
                      icon: icon,
                      iban: iban,
                    );
                ref.invalidate(allAccountsProvider);
                ref.invalidate(accountBalancesProvider);
                if (context.mounted) {
                  context.pop(updated);
                }
              },
        );
      },
    );
  }
}

class _AccountEditForm extends StatefulWidget {
  const _AccountEditForm({
    super.key,
    required this.account,
    required this.onSubmit,
  });

  final Account account;
  final AccountEditSubmit onSubmit;

  @override
  State<_AccountEditForm> createState() => _AccountEditFormState();
}

class _AccountEditFormState extends State<_AccountEditForm> {
  late final TextEditingController _nameController;
  late final TextEditingController _ibanController;
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _ibanFocus = FocusNode();
  late AccountIcon _icon;
  Map<_EditField, _EditFieldError> _errors = <_EditField, _EditFieldError>{};
  bool _saving = false;
  Object? _saveError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.account.name);
    _ibanController = TextEditingController(text: widget.account.iban ?? '');
    _icon = widget.account.icon;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ibanController.dispose();
    _nameFocus.dispose();
    _ibanFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return AppScreenScaffold(
      title: l10n.accountEditTitle,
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
                error: _fieldErrorWidget(_errors[_EditField.name], l10n),
              ),
              onChanged: (_) => _clearError(_EditField.name),
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            SectionHeading(l10n.accountTypeLabel),
            const SizedBox(height: SaldovoSpacing.xs),
            Container(
              key: const ValueKey<String>('account-type-readonly'),
              padding: const EdgeInsets.symmetric(
                horizontal: SaldovoSpacing.md,
                vertical: SaldovoSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: colors.surface2,
                borderRadius: BorderRadius.circular(SaldovoRadii.field),
                border: Border.all(color: colors.line),
              ),
              child: Text(
                widget.account.type.label(l10n),
                style: SaldovoTypography.body.copyWith(color: colors.muted),
              ),
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            SectionHeading(l10n.accountIconLabel),
            const SizedBox(height: SaldovoSpacing.xs),
            AccountIconChooser(
              selected: _icon,
              onSelected: (AccountIcon icon) => setState(() => _icon = icon),
            ),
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
                error: _fieldErrorWidget(_errors[_EditField.iban], l10n),
              ),
              onChanged: (_) => _clearError(_EditField.iban),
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

  Widget? _fieldErrorWidget(_EditFieldError? error, AppLocalizations l10n) {
    if (error == null) {
      return null;
    }
    final String message = switch (error) {
      _EditFieldError.nameRequired => l10n.accountNameRequired,
      _EditFieldError.nameDuplicate => l10n.accountNameDuplicate,
      _EditFieldError.ibanInvalid => l10n.accountIbanInvalid,
      _EditFieldError.ibanDuplicate => l10n.accountIbanDuplicate,
    };
    return AccountInlineError(message: message);
  }

  void _clearError(_EditField field) {
    if (!_errors.containsKey(field)) {
      return;
    }
    setState(() {
      _errors = Map<_EditField, _EditFieldError>.of(_errors)..remove(field);
    });
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final Map<_EditField, _EditFieldError> errors =
        <_EditField, _EditFieldError>{};
    final String name = _nameController.text;
    if (name.trim().isEmpty) {
      errors[_EditField.name] = _EditFieldError.nameRequired;
    }
    final String? normalizedIban = normalizeIban(_ibanController.text);
    if (normalizedIban != null && !isValidIban(normalizedIban)) {
      errors[_EditField.iban] = _EditFieldError.ibanInvalid;
    }
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      if (errors.containsKey(_EditField.name)) {
        _nameFocus.requestFocus();
      } else {
        _ibanFocus.requestFocus();
      }
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
      _errors = <_EditField, _EditFieldError>{};
    });
    try {
      await widget.onSubmit(name: name, icon: _icon, iban: normalizedIban);
      if (mounted) {
        setState(() => _saving = false);
      }
    } on ValidationFailure catch (failure) {
      if (!mounted) {
        return;
      }
      final ({_EditField field, _EditFieldError error})?
      mapped = switch (failure.field) {
        'name' => (field: _EditField.name, error: _EditFieldError.nameRequired),
        'nameDuplicate' => (
          field: _EditField.name,
          error: _EditFieldError.nameDuplicate,
        ),
        'iban' => (field: _EditField.iban, error: _EditFieldError.ibanInvalid),
        'ibanDuplicate' => (
          field: _EditField.iban,
          error: _EditFieldError.ibanDuplicate,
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
        _errors = <_EditField, _EditFieldError>{mapped.field: mapped.error};
      });
      if (mapped.field == _EditField.name) {
        _nameFocus.requestFocus();
      } else {
        _ibanFocus.requestFocus();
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
