import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/bootstrap/bootstrap_controller.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_inline_error.dart';
import '../../../core/widgets/app_progress.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/error_banner.dart';
import '../data/backup_providers.dart';
import '../data/backup_restore_service.dart';
import '../domain/backup_restore_models.dart';
import '../domain/backup_text.dart';
import 'backup_create_screen.dart';
import 'restore_emergency_screen.dart';

enum _RestoreStep {
  pick,
  preview,
  passphrase,
  confirm,
  working,
  success,
  emergency,
}

/// Mehr → Sicherheit → Backup wiederherstellen and the onboarding restore
/// entry. Keeps all file, passphrase and confirmation handling in one flow.
class BackupRestoreScreen extends ConsumerStatefulWidget {
  const BackupRestoreScreen({
    super.key,
    this.service,
    this.fromOnboarding = false,
  });

  /// Optional service override for widget tests.
  final BackupRestoreService? service;
  final bool fromOnboarding;

  @override
  ConsumerState<BackupRestoreScreen> createState() =>
      _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends ConsumerState<BackupRestoreScreen> {
  late final BackupRestoreService _service;
  final TextEditingController _passphraseController = TextEditingController();

  _RestoreStep _step = _RestoreStep.pick;
  bool _picking = false;
  Object? _pickError;
  PickedBackupFile? _file;
  BackupHeaderPreview? _preview;

  bool _obscurePassphrase = true;
  bool _passphraseTouched = false;
  String? _passphraseError;
  Object? _verifyError;
  int _authFailures = 0;
  int _backoffRemaining = 0;
  int _backoffInitialSeconds = 0;
  Timer? _backoffTimer;

  RestorePlan? _plan;
  bool _hasExistingData = false;

  bool _executing = false;
  Object? _executeError;
  RestorePhase? _phase;
  BackupRestoreCancelToken? _cancelToken;

  Map<String, int>? _successCounts;
  Object? _rollbackFailure;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ref.read(backupRestoreServiceProvider);
    unawaited(_retrieveLostFile());
  }

  @override
  void dispose() {
    _backoffTimer?.cancel();
    _cancelToken?.cancel();
    _passphraseController.dispose();
    super.dispose();
  }

  Future<void> _retrieveLostFile() async {
    try {
      final PickedBackupFile? recovered = await _service
          .retrieveLostBackupFile();
      if (!mounted || recovered == null) {
        return;
      }
      await _handlePickedFile(recovered);
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _pickError = error);
    }
  }

  void _resetForNewFile() {
    _backoffTimer?.cancel();
    _backoffTimer = null;
    _backoffRemaining = 0;
    _backoffInitialSeconds = 0;
    _authFailures = 0;
    _passphraseController.clear();
    _passphraseTouched = false;
    _passphraseError = null;
    _verifyError = null;
    _plan = null;
    _hasExistingData = false;
    _executeError = null;
    _successCounts = null;
    _rollbackFailure = null;
  }

  Future<void> _pickFile() async {
    if (_picking) {
      return;
    }
    setState(() {
      _picking = true;
      _pickError = null;
    });
    try {
      final PickedBackupFile? picked = await _service.pickBackupFile();
      if (!mounted) {
        return;
      }
      if (picked == null) {
        setState(() => _picking = false);
        return;
      }
      await _handlePickedFile(picked);
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _picking = false;
        _pickError = error;
      });
      return;
    }
    if (mounted) {
      setState(() => _picking = false);
    }
  }

  Future<void> _handlePickedFile(PickedBackupFile file) async {
    final BackupHeaderPreview preview = _service.previewFile(file);
    if (!mounted) {
      return;
    }
    setState(() {
      _resetForNewFile();
      _file = file;
      _preview = preview;
      _pickError = null;
      _step = _RestoreStep.preview;
    });
  }

  Future<void> _chooseOtherFile() async {
    setState(() {
      _resetForNewFile();
      _file = null;
      _preview = null;
      _pickError = null;
      _step = _RestoreStep.pick;
    });
    await _pickFile();
  }

  Future<void> _submitPassphrase() async {
    final AppLocalizations l10n = context.l10n;
    if (_backoffRemaining > 0) {
      return;
    }
    final String raw = _passphraseController.text;
    if (raw.isEmpty) {
      setState(() {
        _passphraseTouched = true;
        _passphraseError = l10n.backupPassphraseRequired;
      });
      return;
    }
    final PickedBackupFile? file = _file;
    if (file == null) {
      return;
    }
    final BackupRestoreCancelToken token = BackupRestoreCancelToken();
    setState(() {
      _passphraseTouched = true;
      _passphraseError = null;
      _verifyError = null;
      _phase = RestorePhase.decrypting;
      _cancelToken = token;
      _step = _RestoreStep.working;
    });
    try {
      final RestorePlan plan = await _service.verify(
        file: file,
        passphrase: normalizeBackupPassphrase(raw),
        cancelToken: token,
        onPhase: (RestorePhase phase) {
          if (!mounted) {
            return;
          }
          setState(() => _phase = phase);
        },
      );
      bool hasData = false;
      try {
        hasData = await _service.hasExistingData();
      } on Object {
        hasData = false;
      }
      if (!mounted) {
        return;
      }
      _passphraseController.clear();
      _backoffTimer?.cancel();
      _backoffTimer = null;
      setState(() {
        _cancelToken = null;
        _phase = null;
        _plan = plan;
        _hasExistingData = hasData;
        _authFailures = 0;
        _backoffRemaining = 0;
        _backoffInitialSeconds = 0;
        _step = _RestoreStep.confirm;
      });
    } on BackupRestoreCancelled {
      if (!mounted) {
        return;
      }
      setState(() {
        _cancelToken = null;
        _phase = null;
        _step = _RestoreStep.passphrase;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      final bool authFailure =
          error is CryptoFailure &&
          error.kind == CryptoFailureKind.wrongPassphrase;
      int delaySeconds = 0;
      if (authFailure) {
        _authFailures++;
        if (_authFailures >= 3) {
          final int exponent = _authFailures - 3;
          final int rawDelay = exponent >= 5 ? 30 : (1 << exponent);
          delaySeconds = rawDelay > 30 ? 30 : rawDelay;
        }
      }
      setState(() {
        _cancelToken = null;
        _phase = null;
        _verifyError = error;
        _step = _RestoreStep.passphrase;
        if (delaySeconds > 0) {
          _backoffRemaining = delaySeconds;
          _backoffInitialSeconds = delaySeconds;
        }
      });
      if (delaySeconds > 0) {
        _startBackoffTimer();
      }
    }
  }

  void _startBackoffTimer() {
    _backoffTimer?.cancel();
    _backoffTimer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _backoffRemaining = _backoffRemaining > 1 ? _backoffRemaining - 1 : 0;
      });
      if (_backoffRemaining == 0) {
        timer.cancel();
        _backoffTimer = null;
      }
    });
  }

  Future<void> _executeRestore() async {
    final RestorePlan? plan = _plan;
    if (_executing || plan == null) {
      return;
    }
    final BackupRestoreCancelToken token = BackupRestoreCancelToken();
    setState(() {
      _executing = true;
      _executeError = null;
      _phase = RestorePhase.staging;
      _cancelToken = token;
      _step = _RestoreStep.working;
    });
    try {
      final RestoreExecutionOutcome outcome = await _service.execute(
        plan: plan,
        cancelToken: token,
        onPhase: (RestorePhase phase) {
          if (!mounted) {
            return;
          }
          setState(() => _phase = phase);
        },
      );
      if (!mounted) {
        return;
      }
      _cancelToken = null;
      await ref.read(bootstrapControllerProvider.notifier).completeRestore();
      if (!mounted) {
        return;
      }
      setState(() {
        _executing = false;
        _phase = null;
        _successCounts = outcome.counts;
        _step = _RestoreStep.success;
      });
    } on BackupRestoreCancelled {
      if (!mounted) {
        return;
      }
      setState(() {
        _executing = false;
        _cancelToken = null;
        _phase = null;
        _step = _RestoreStep.confirm;
      });
    } on RestoreRollbackFailure catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _executing = false;
        _cancelToken = null;
        _phase = null;
        _rollbackFailure = error;
        _step = _RestoreStep.emergency;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _executing = false;
        _cancelToken = null;
        _phase = null;
        _executeError = error;
        _step = _RestoreStep.confirm;
      });
    }
  }

  bool get _canCancelActiveWork =>
      _step == _RestoreStep.working &&
      (_phase == RestorePhase.decrypting ||
          _phase == RestorePhase.staging ||
          _phase == null);

  void _cancelActiveWork() {
    if (_canCancelActiveWork) {
      _cancelToken?.cancel();
    }
  }

  Future<void> _retryJournalRecovery() async {
    await ref.read(backupRestoreRecoveryProvider).recoverIfNeeded();
    final database = await ref.read(appDatabaseOpenerProvider)();
    await database.ensureReady();
    if (!mounted) {
      await database.close();
      return;
    }
    ref.read(databaseHolderProvider.notifier).attach(database);
    await ref.read(bootstrapControllerProvider.notifier).completeRestore();
    if (mounted) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _openBackupCreate() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext routeContext) => const BackupCreateScreen(),
      ),
    );
  }

  String _phaseLabel(AppLocalizations l10n, RestorePhase? phase) {
    return switch (phase) {
      RestorePhase.decrypting => l10n.restorePhaseDecrypting,
      RestorePhase.staging => l10n.restorePhaseStaging,
      RestorePhase.swapping => l10n.restorePhaseSwapping,
      RestorePhase.verifying => l10n.restorePhaseVerifying,
      RestorePhase.finishing => l10n.restorePhaseFinishing,
      null => l10n.restoreTitle,
    };
  }

  String _errorMessage(Object error, AppLocalizations l10n) {
    if (error is CryptoFailure) {
      return switch (error.kind) {
        CryptoFailureKind.wrongPassphrase => l10n.errorCryptoWrongPassphrase,
        CryptoFailureKind.unsupportedVersion =>
          l10n.errorCryptoUnsupportedVersion,
        CryptoFailureKind.unsupported => l10n.errorCryptoUnsupported,
        CryptoFailureKind.invalidParameters =>
          l10n.errorCryptoInvalidParameters,
        CryptoFailureKind.fileTooLarge => l10n.errorCryptoFileTooLarge,
        CryptoFailureKind.corrupt => l10n.errorCryptoCorrupt,
        CryptoFailureKind.generic => l10n.errorCrypto,
      };
    }
    if (error is StorageFailure) {
      return switch (error.kind) {
        StorageFailureKind.full => l10n.restoreStorageFull,
        StorageFailureKind.corrupt => l10n.restoreFileReadError,
        StorageFailureKind.generic => l10n.errorStorage,
      };
    }
    return appErrorMessage(error, l10n);
  }

  void _handleBack() {
    if (_step == _RestoreStep.working) {
      _cancelActiveWork();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    if (_step == _RestoreStep.emergency) {
      return RestoreEmergencyScreen(
        error: _rollbackFailure,
        onRetry: _retryJournalRecovery,
      );
    }
    final bool working = _step == _RestoreStep.working;
    return PopScope(
      canPop: !working,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          return;
        }
        if (working) {
          _cancelActiveWork();
        }
      },
      child: AppScreenScaffold(
        title: l10n.restoreTitle,
        showBackButton: true,
        onBack: _handleBack,
        child: switch (_step) {
          _RestoreStep.pick => _buildPick(l10n),
          _RestoreStep.preview => _buildPreview(l10n),
          _RestoreStep.passphrase => _buildPassphrase(l10n),
          _RestoreStep.confirm => _buildConfirm(l10n),
          _RestoreStep.working => _buildWorking(l10n),
          _RestoreStep.success => _buildSuccess(l10n),
          _RestoreStep.emergency => const SizedBox.shrink(),
        },
      ),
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

  Widget _buildPick(AppLocalizations l10n) {
    final SaldovoColors colors = context.saldovoColors;
    return _scrollBody(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.restoreIntroDescription,
            style: SaldovoTypography.body.copyWith(color: colors.muted),
          ),
          if (_pickError != null) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.md),
            ErrorBanner(
              key: const ValueKey<String>('restore-pick-error'),
              message: _errorMessage(_pickError!, l10n),
              onRetry: () => unawaited(_pickFile()),
            ),
          ],
          if (_picking) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.lg),
            const DelayedSkeleton(
              child: Column(
                key: ValueKey<String>('restore-preview-skeleton'),
                children: <Widget>[
                  SkeletonRow(showLeading: false, showTrailing: false),
                  SkeletonRow(showLeading: false, showTrailing: false),
                  SkeletonRow(showLeading: false, showTrailing: false),
                ],
              ),
            ),
          ],
          const SizedBox(height: SaldovoSpacing.lg),
          FilledButton(
            key: const ValueKey<String>('restore-pick-button'),
            onPressed: _picking ? null : () => unawaited(_pickFile()),
            child: _picking
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: SaldovoSpacing.xs),
                      Flexible(child: Text(l10n.restoreChooseFile)),
                    ],
                  )
                : Text(l10n.restoreChooseFile),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderSummary(
    AppLocalizations l10n,
    BackupHeaderPreview preview,
  ) {
    final SaldovoColors colors = context.saldovoColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        border: Border.all(color: colors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SaldovoSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _InfoRow(
              label: l10n.restoreBackupDateLabel,
              value: AppFormats.dateTime(preview.createdAt.toLocal()),
            ),
            const SizedBox(height: SaldovoSpacing.xs),
            _InfoRow(
              label: l10n.restoreAppVersionLabel,
              value: preview.appVersion,
            ),
            const SizedBox(height: SaldovoSpacing.xs),
            _InfoRow(
              label: l10n.restoreBuildLabel,
              value: '${preview.buildNumber}',
            ),
            const SizedBox(height: SaldovoSpacing.xs),
            _InfoRow(
              label: l10n.restoreSchemaVersionLabel,
              value: '${preview.schemaVersion}',
            ),
            const SizedBox(height: SaldovoSpacing.xs),
            _InfoRow(
              label: l10n.restoreFormatVersionLabel,
              value: '${preview.formatVersion}',
            ),
            const SizedBox(height: SaldovoSpacing.xs),
            _InfoRow(
              label: l10n.restoreKdfProfileLabel,
              value: l10n.restoreKdfProfileValue(
                preview.kdfProfileLabel,
                preview.kdfMemoryKiB,
                preview.kdfIterations,
                preview.kdfParallelism,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview(AppLocalizations l10n) {
    final BackupHeaderPreview? preview = _preview;
    if (preview == null) {
      return const SizedBox.shrink();
    }
    final SaldovoColors colors = context.saldovoColors;
    return _scrollBody(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _RestoreHeading(l10n.restorePreviewHeading),
          const SizedBox(height: SaldovoSpacing.xs),
          _buildHeaderSummary(l10n, preview),
          const SizedBox(height: SaldovoSpacing.lg),
          FilledButton(
            key: const ValueKey<String>('restore-preview-continue'),
            onPressed: () => setState(() => _step = _RestoreStep.passphrase),
            child: Text(l10n.restoreContinue),
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          OutlinedButton(
            key: const ValueKey<String>('restore-preview-other-file'),
            onPressed: () => unawaited(_chooseOtherFile()),
            child: Text(l10n.restoreChooseOtherFile),
          ),
          const SizedBox(height: SaldovoSpacing.sm),
          Text(
            l10n.restoreIntroDescription,
            style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildPassphrase(AppLocalizations l10n) {
    final bool blocked = _backoffRemaining > 0;
    return _scrollBody(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _RestoreHeading(l10n.restorePassphraseHeading),
          const SizedBox(height: SaldovoSpacing.md),
          TextField(
            key: const ValueKey<String>('restore-passphrase-field'),
            controller: _passphraseController,
            obscureText: _obscurePassphrase,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.visiblePassword,
            textInputAction: TextInputAction.done,
            autofillHints: const <String>[AutofillHints.password],
            decoration: InputDecoration(
              labelText: l10n.backupPassphraseLabel,
              helperText: l10n.restorePassphraseHint,
              helperMaxLines: 3,
              errorText: _passphraseTouched ? _passphraseError : null,
              errorMaxLines: 4,
              suffixIcon: _VisibilityToggle(
                key: const ValueKey<String>('restore-passphrase-visibility'),
                label: _obscurePassphrase
                    ? l10n.backupShowPassphrase
                    : l10n.backupHidePassphrase,
                visible: !_obscurePassphrase,
                onPressed: () =>
                    setState(() => _obscurePassphrase = !_obscurePassphrase),
              ),
            ),
            onChanged: (_) {
              if (_passphraseTouched || _verifyError != null) {
                setState(() {
                  if (_passphraseController.text.isNotEmpty) {
                    _passphraseError = null;
                  }
                });
              }
            },
            onSubmitted: (_) {
              if (!blocked) {
                unawaited(_submitPassphrase());
              }
            },
          ),
          if (_verifyError != null) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.sm),
            AppInlineError(
              key: const ValueKey<String>('restore-verify-error'),
              message: _errorMessage(_verifyError!, l10n),
            ),
          ],
          if (blocked) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.sm),
            Semantics(
              liveRegion: true,
              label: l10n.restoreBackoff(_backoffInitialSeconds),
              child: ExcludeSemantics(
                child: Text(
                  l10n.restoreBackoff(_backoffRemaining),
                  key: const ValueKey<String>('restore-backoff-countdown'),
                  style: SaldovoTypography.body.copyWith(
                    color: context.saldovoColors.negative,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: SaldovoSpacing.lg),
          FilledButton(
            key: const ValueKey<String>('restore-verify-button'),
            onPressed: blocked ? null : () => unawaited(_submitPassphrase()),
            child: Text(l10n.restoreVerifyAction),
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          OutlinedButton(
            key: const ValueKey<String>('restore-passphrase-other-file'),
            onPressed: () => unawaited(_chooseOtherFile()),
            child: Text(l10n.restoreChooseOtherFile),
          ),
        ],
      ),
    );
  }

  Widget _buildCounts(AppLocalizations l10n, Map<String, int> counts) {
    final List<({String key, String label})> rows =
        <({String key, String label})>[
          (key: 'accounts', label: l10n.restoreCountAccounts),
          (key: 'categories', label: l10n.restoreCountCategories),
          (key: 'transactions', label: l10n.restoreCountTransactions),
          (key: 'budgets', label: l10n.restoreCountBudgets),
          (key: 'recurringRules', label: l10n.restoreCountRecurringRules),
          (key: 'importBatches', label: l10n.restoreCountImportBatches),
        ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.saldovoColors.surface,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        border: Border.all(color: context.saldovoColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SaldovoSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < rows.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: SaldovoSpacing.xs),
              MergeSemantics(
                child: Row(
                  key: ValueKey<String>('restore-count-${rows[i].key}'),
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        rows[i].label,
                        style: SaldovoTypography.body.copyWith(
                          color: context.saldovoColors.ink,
                        ),
                      ),
                    ),
                    Text(
                      AppFormats.number(counts[rows[i].key] ?? 0),
                      style: SaldovoTypography.rowTitle.copyWith(
                        color: context.saldovoColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildConfirm(AppLocalizations l10n) {
    final RestorePlan? plan = _plan;
    if (plan == null) {
      return const SizedBox.shrink();
    }
    final SaldovoColors colors = context.saldovoColors;
    return _scrollBody(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.restoreConfirmTitle,
            key: const ValueKey<String>('restore-confirm-title'),
            style: SaldovoTypography.title.copyWith(color: colors.ink),
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          Text(
            l10n.restoreConfirmDescription,
            style: SaldovoTypography.body.copyWith(color: colors.muted),
          ),
          const SizedBox(height: SaldovoSpacing.md),
          _WarningCard(text: l10n.restoreConfirmWarning),
          const SizedBox(height: SaldovoSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.restoreBackupDateLabel,
                  style: SaldovoTypography.rowDetail.copyWith(
                    color: colors.muted,
                  ),
                ),
              ),
              Text(
                AppFormats.dateTime(plan.preview.createdAt.toLocal()),
                key: const ValueKey<String>('restore-confirm-date'),
                style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
              ),
            ],
          ),
          const SizedBox(height: SaldovoSpacing.md),
          _RestoreHeading(l10n.restoreConfirmCountsHeading),
          const SizedBox(height: SaldovoSpacing.xs),
          _buildCounts(l10n, plan.counts),
          const SizedBox(height: SaldovoSpacing.xs),
          Text(
            l10n.restoreConfirmDeletedHint,
            style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
          ),
          if (_executeError != null) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.md),
            ErrorBanner(
              key: const ValueKey<String>('restore-execute-error'),
              message: _errorMessage(_executeError!, l10n),
              onRetry: () => unawaited(_executeRestore()),
            ),
          ],
          const SizedBox(height: SaldovoSpacing.lg),
          if (_hasExistingData) ...<Widget>[
            OutlinedButton(
              key: const ValueKey<String>('restore-create-backup-first'),
              onPressed: () => unawaited(_openBackupCreate()),
              child: Text(l10n.restoreCreateBackupFirst),
            ),
            const SizedBox(height: SaldovoSpacing.xs),
          ],
          FilledButton(
            key: const ValueKey<String>('restore-replace-all-button'),
            style: FilledButton.styleFrom(
              backgroundColor: colors.negative,
              foregroundColor: colors.bg,
            ),
            onPressed: () => unawaited(_executeRestore()),
            child: Text(l10n.restoreReplaceAll),
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          TextButton(
            key: const ValueKey<String>('restore-confirm-cancel'),
            onPressed: () => Navigator.of(context).maybePop(),
            child: Text(l10n.restoreCancel),
          ),
        ],
      ),
    );
  }

  Widget _buildWorking(AppLocalizations l10n) {
    final bool canCancel = _canCancelActiveWork;
    return _scrollBody(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(height: SaldovoSpacing.lg),
          AppProgress(
            key: const ValueKey<String>('restore-progress'),
            phase: _phaseLabel(l10n, _phase),
          ),
          if (canCancel) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.md),
            OutlinedButton(
              key: const ValueKey<String>('restore-cancel-button'),
              onPressed: () => _cancelActiveWork(),
              child: Text(l10n.restoreCancel),
            ),
          ] else if (_phase == RestorePhase.swapping ||
              _phase == RestorePhase.verifying ||
              _phase == RestorePhase.finishing) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.md),
            Text(
              l10n.restoreSwapBlocking,
              key: const ValueKey<String>('restore-swap-blocking'),
              style: SaldovoTypography.rowDetail.copyWith(
                color: context.saldovoColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSuccess(AppLocalizations l10n) {
    final Map<String, int> counts = _successCounts ?? const <String, int>{};
    final RestorePlan? plan = _plan;
    final SaldovoColors colors = context.saldovoColors;
    return _scrollBody(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppIcon(
            Icons.check_circle_outline,
            size: SaldovoSizes.iconLarge,
            color: colors.positive,
          ),
          const SizedBox(height: SaldovoSpacing.sm),
          Text(
            l10n.restoreSuccessTitle,
            key: const ValueKey<String>('restore-success-title'),
            style: SaldovoTypography.title.copyWith(color: colors.ink),
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          Text(
            l10n.restoreSuccessDescription,
            style: SaldovoTypography.body.copyWith(color: colors.muted),
          ),
          if (plan != null) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.sm),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.restoreBackupDateLabel,
                    style: SaldovoTypography.rowDetail.copyWith(
                      color: colors.muted,
                    ),
                  ),
                ),
                Text(
                  AppFormats.dateTime(plan.preview.createdAt.toLocal()),
                  style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
                ),
              ],
            ),
          ],
          const SizedBox(height: SaldovoSpacing.md),
          _RestoreHeading(l10n.restoreConfirmCountsHeading),
          const SizedBox(height: SaldovoSpacing.xs),
          _buildCounts(l10n, counts),
          if (!widget.fromOnboarding) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.lg),
            FilledButton(
              key: const ValueKey<String>('restore-success-done'),
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text(l10n.backupDone),
            ),
          ],
        ],
      ),
    );
  }
}

class _RestoreHeading extends StatelessWidget {
  const _RestoreHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: SaldovoTypography.section.copyWith(
          color: context.saldovoColors.muted,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
            ),
          ),
          const SizedBox(width: SaldovoSpacing.xs),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: SaldovoTypography.body.copyWith(color: colors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _WarningCard extends StatelessWidget {
  const _WarningCard({required this.text});

  final String text;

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
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: AppIcon(
                Icons.warning_amber_outlined,
                size: SaldovoSizes.iconSmall,
                color: colors.negative,
              ),
            ),
            const SizedBox(width: SaldovoSpacing.xs),
            Expanded(
              child: Text(
                text,
                style: SaldovoTypography.body.copyWith(color: colors.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VisibilityToggle extends StatelessWidget {
  const _VisibilityToggle({
    super.key,
    required this.label,
    required this.visible,
    required this.onPressed,
  });

  final String label;
  final bool visible;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: visible,
      label: label,
      child: ExcludeSemantics(
        child: IconButton(
          onPressed: onPressed,
          tooltip: label,
          icon: AppIcon(
            visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: SaldovoSizes.iconSmall,
          ),
        ),
      ),
    );
  }
}
