import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/bootstrap/bootstrap_controller.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_inline_error.dart';
import '../../../core/widgets/app_progress.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/error_banner.dart';
import '../../app_lock/domain/app_lock_authenticator.dart';
import '../../app_lock/presentation/app_lock_controller.dart';
import '../../app_lock/presentation/app_lock_messages.dart';
import '../../backup/presentation/backup_create_screen.dart';

/// Mehr → Daten → Alle Daten löschen.
class DataResetScreen extends ConsumerStatefulWidget {
  const DataResetScreen({super.key});

  @override
  ConsumerState<DataResetScreen> createState() => _DataResetScreenState();
}

class _DataResetScreenState extends ConsumerState<DataResetScreen> {
  bool _checkingAccess = true;
  bool _authenticating = false;
  bool _authorized = false;
  bool _openingBackup = false;
  bool _confirmed = false;
  bool _starting = false;
  AppLockIssue? _authIssue;
  Object? _accessError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_prepareAccess());
      }
    });
  }

  Future<void> _prepareAccess() async {
    setState(() {
      _checkingAccess = true;
      _accessError = null;
      _authIssue = null;
    });
    final AppLockController controller = ref.read(
      appLockControllerProvider.notifier,
    );
    try {
      final AppLockState current = ref.read(appLockControllerProvider);
      if (current.settingsLoadError != null) {
        await controller.refreshSettings();
      } else if (!current.initialized) {
        await controller.ensureInitialized();
      }
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _checkingAccess = false;
        _accessError = error;
      });
      return;
    }
    if (!mounted) {
      return;
    }
    final AppLockState state = ref.read(appLockControllerProvider);
    if (state.settingsLoadError != null) {
      setState(() {
        _checkingAccess = false;
        _accessError = state.settingsLoadError;
      });
      return;
    }
    if (!state.settings.enabled) {
      setState(() {
        _checkingAccess = false;
        _authorized = true;
      });
      return;
    }
    setState(() {
      _checkingAccess = false;
      _authenticating = true;
    });
    await _authenticate();
  }

  Future<void> _authenticate() async {
    if (!mounted) {
      return;
    }
    final String reason = context.l10n.dataResetAuthReason;
    setState(() {
      _authenticating = true;
      _authIssue = null;
    });
    final AppLockAuthResult result = await ref
        .read(appLockControllerProvider.notifier)
        .verifyDeviceCredential(reason: reason);
    if (!mounted) {
      return;
    }
    switch (result) {
      case AppLockAuthResult.authenticated:
        setState(() {
          _authenticating = false;
          _authorized = true;
          _authIssue = null;
        });
      case AppLockAuthResult.canceled:
        setState(() {
          _authenticating = false;
          _authorized = false;
          _authIssue = null;
        });
      case AppLockAuthResult.lockout:
        setState(() {
          _authenticating = false;
          _authorized = false;
          _authIssue = AppLockIssue.lockout;
        });
      case AppLockAuthResult.noDeviceCredential:
        setState(() {
          _authenticating = false;
          _authorized = false;
          _authIssue = AppLockIssue.noDeviceCredential;
        });
      case AppLockAuthResult.noBiometricHardware:
        setState(() {
          _authenticating = false;
          _authorized = false;
          _authIssue = AppLockIssue.noBiometricHardware;
        });
      case AppLockAuthResult.failed:
        setState(() {
          _authenticating = false;
          _authorized = false;
          _authIssue = AppLockIssue.failed;
        });
    }
  }

  Future<void> _openBackup() async {
    if (_openingBackup) {
      return;
    }
    setState(() => _openingBackup = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (BuildContext routeContext) => const BackupCreateScreen(),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _openingBackup = false);
      }
    }
  }

  Future<void> _startReset() async {
    if (!_confirmed || _starting) {
      return;
    }
    setState(() => _starting = true);
    await ref.read(bootstrapControllerProvider.notifier).startDataReset();
    if (mounted) {
      setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppScreenScaffold(
      title: l10n.dataResetTitle,
      showBackButton: true,
      child: _buildBody(l10n),
    );
  }

  Widget _scrollBody(Widget child) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        SaldovoSpacing.md,
        SaldovoSpacing.xs,
        SaldovoSpacing.md,
        SaldovoSpacing.xxl,
      ),
      child: child,
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    final SaldovoColors colors = context.saldovoColors;
    if (_accessError != null) {
      return _scrollBody(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ErrorBanner(
              key: const ValueKey<String>('data-reset-access-error'),
              message: appErrorMessage(_accessError!, l10n),
              onRetry: () => unawaited(_prepareAccess()),
            ),
          ],
        ),
      );
    }
    if (_checkingAccess || _authenticating) {
      return _scrollBody(
        Padding(
          padding: const EdgeInsets.only(top: SaldovoSpacing.lg),
          child: AppProgress(
            key: const ValueKey<String>('data-reset-auth-progress'),
            phase: l10n.appLockAuthenticating,
          ),
        ),
      );
    }
    if (!_authorized) {
      return _scrollBody(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.dataResetAuthRequired,
              style: SaldovoTypography.body.copyWith(color: colors.ink),
            ),
            if (_authIssue != null) ...<Widget>[
              const SizedBox(height: SaldovoSpacing.sm),
              AppInlineError(
                key: const ValueKey<String>('data-reset-auth-issue'),
                message: appLockSettingsIssueMessage(_authIssue!, l10n),
              ),
            ],
            const SizedBox(height: SaldovoSpacing.lg),
            FilledButton(
              key: const ValueKey<String>('data-reset-authenticate-button'),
              onPressed: () => unawaited(_authenticate()),
              child: Text(l10n.dataResetAuthenticate),
            ),
          ],
        ),
      );
    }
    return _buildWarning(l10n);
  }

  Widget _buildWarning(AppLocalizations l10n) {
    final SaldovoColors colors = context.saldovoColors;
    return _scrollBody(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.dataResetWarningTitle,
            key: const ValueKey<String>('data-reset-warning-title'),
            style: SaldovoTypography.title.copyWith(color: colors.ink),
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          Text(
            l10n.dataResetWarningIntro,
            style: SaldovoTypography.body.copyWith(color: colors.muted),
          ),
          const SizedBox(height: SaldovoSpacing.md),
          _ConsequenceCard(
            consequences: <String>[
              l10n.dataResetConsequenceData,
              l10n.dataResetConsequenceSettings,
              l10n.dataResetConsequenceRestart,
            ],
          ),
          const SizedBox(height: SaldovoSpacing.md),
          CheckboxListTile(
            key: const ValueKey<String>('data-reset-confirm-checkbox'),
            value: _confirmed,
            onChanged: _starting
                ? null
                : (bool? value) => setState(() => _confirmed = value ?? false),
            title: Text(
              l10n.dataResetConfirmCheckbox,
              style: SaldovoTypography.body.copyWith(color: colors.ink),
            ),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: SaldovoSpacing.md),
          OutlinedButton(
            key: const ValueKey<String>('data-reset-create-backup'),
            onPressed: _openingBackup || _starting
                ? null
                : () => unawaited(_openBackup()),
            child: Text(l10n.dataResetCreateBackupFirst),
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          FilledButton(
            key: const ValueKey<String>('data-reset-confirm-button'),
            style: FilledButton.styleFrom(
              backgroundColor: colors.negative,
              foregroundColor: colors.bg,
            ),
            onPressed: _confirmed && !_starting
                ? () => unawaited(_startReset())
                : null,
            child: _starting
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: SaldovoSpacing.xs),
                      Flexible(child: Text(l10n.dataResetConfirmAction)),
                    ],
                  )
                : Text(l10n.dataResetConfirmAction),
          ),
        ],
      ),
    );
  }
}

class _ConsequenceCard extends StatelessWidget {
  const _ConsequenceCard({required this.consequences});

  final List<String> consequences;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.negativeSoft,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        border: Border.all(color: colors.negative),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SaldovoSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < consequences.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: SaldovoSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: AppIcon(
                      Icons.warning_amber_outlined,
                      size: SaldovoSizes.iconSmall,
                      color: colors.negative,
                    ),
                  ),
                  const SizedBox(width: SaldovoSpacing.xs),
                  Expanded(
                    child: Text(
                      consequences[i],
                      style: SaldovoTypography.body.copyWith(color: colors.ink),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
