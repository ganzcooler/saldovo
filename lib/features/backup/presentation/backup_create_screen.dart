import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_progress.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/error_banner.dart';
import '../data/backup_export_service.dart';
import '../data/backup_providers.dart';
import '../domain/backup_export_models.dart';
import '../domain/passphrase_policy.dart';

/// Mehr → Sicherheit → Backup erstellen.
class BackupCreateScreen extends ConsumerStatefulWidget {
  const BackupCreateScreen({super.key, this.service});

  /// Optional service override for widget tests.
  final BackupExportService? service;

  @override
  ConsumerState<BackupCreateScreen> createState() => _BackupCreateScreenState();
}

class _BackupCreateScreenState extends ConsumerState<BackupCreateScreen> {
  static const Duration _strengthDelay = Duration(milliseconds: 80);

  late final BackupExportService _service;
  final TextEditingController _passphraseController = TextEditingController();
  final TextEditingController _confirmationController = TextEditingController();

  bool _obscurePassphrase = true;
  bool _obscureConfirmation = true;
  bool _passphraseTouched = false;
  bool _confirmationTouched = false;
  bool _strengthChecking = false;
  BackupPassphraseAnalysis? _analysis;
  Timer? _strengthTimer;
  String? _generatedPassphrase;
  bool _confirmed = false;

  bool _exporting = false;
  bool _awaitingSystem = false;
  BackupExportPhase? _phase;
  BackupExportTarget? _lastTarget;
  BackupExportOutcome? _outcome;
  Object? _error;
  BackupCancelToken? _cancelToken;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ref.read(backupExportServiceProvider);
  }

  @override
  void dispose() {
    _strengthTimer?.cancel();
    _cancelToken?.cancel();
    _passphraseController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  bool get _confirmationMatches {
    final String confirmation = _confirmationController.text;
    if (confirmation.isEmpty) {
      return false;
    }
    return backupPassphrasesMatch(_passphraseController.text, confirmation);
  }

  bool get _canExport {
    final BackupPassphraseAnalysis? analysis = _analysis;
    return !_exporting &&
        !_awaitingSystem &&
        !_strengthChecking &&
        _confirmed &&
        analysis != null &&
        analysis.canExport &&
        _confirmationMatches;
  }

  void _scheduleStrengthCheck(String value) {
    _strengthTimer?.cancel();
    setState(() {
      _passphraseTouched = true;
      _strengthChecking = true;
      _analysis = null;
      _confirmed = false;
      if (_generatedPassphrase != null && value != _generatedPassphrase) {
        _generatedPassphrase = null;
      }
    });
    _strengthTimer = Timer(_strengthDelay, () {
      if (!mounted) {
        return;
      }
      final BackupPassphraseAnalysis analysis = analyzeBackupPassphrase(
        _passphraseController.text,
      );
      setState(() {
        _analysis = analysis;
        _strengthChecking = false;
      });
    });
  }

  void _generatePassphrase() {
    _strengthTimer?.cancel();
    final String phrase = generateBackupPassphrase();
    _passphraseController.text = phrase;
    _confirmationController.text = phrase;
    setState(() {
      _generatedPassphrase = phrase;
      _passphraseTouched = true;
      _confirmationTouched = true;
      _confirmed = false;
      _strengthChecking = false;
      _analysis = analyzeBackupPassphrase(phrase);
      _error = null;
    });
  }

  void _cancelExport() {
    _cancelToken?.cancel();
  }

  Future<void> _startExport(BackupExportTarget target) async {
    if (!_canExport) {
      return;
    }
    final BackupCancelToken token = BackupCancelToken();
    setState(() {
      _exporting = true;
      _awaitingSystem = false;
      _phase = null;
      _lastTarget = target;
      _error = null;
      _cancelToken = token;
    });
    try {
      final BackupExportOutcome outcome = await _service.export(
        passphrase: normalizeBackupPassphrase(_passphraseController.text),
        target: target,
        cancelToken: token,
        onPhase: (BackupExportPhase phase) {
          if (!mounted) {
            return;
          }
          setState(() => _phase = phase);
        },
        onSystemActionStarting: () {
          if (!mounted) {
            return;
          }
          setState(() => _awaitingSystem = true);
        },
      );
      if (!mounted) {
        return;
      }
      if (outcome.succeeded) {
        ref.invalidate(lastBackupAtProvider);
        setState(() {
          _outcome = outcome;
          _exporting = false;
          _awaitingSystem = false;
          _phase = null;
          _error = null;
        });
      } else {
        setState(() {
          _exporting = false;
          _awaitingSystem = false;
          _phase = null;
        });
      }
    } on BackupExportCancelled {
      if (!mounted) {
        return;
      }
      setState(() {
        _exporting = false;
        _awaitingSystem = false;
        _phase = null;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _exporting = false;
        _awaitingSystem = false;
        _phase = null;
        _error = error;
      });
    } finally {
      if (identical(_cancelToken, token)) {
        _cancelToken = null;
      }
    }
  }

  String? _passphraseError(AppLocalizations l10n) {
    if (!_passphraseTouched) {
      return null;
    }
    return switch (_analysis?.issue) {
      BackupPassphraseIssue.empty => l10n.backupPassphraseRequired,
      BackupPassphraseIssue.tooShort => l10n.backupPassphraseTooShort,
      BackupPassphraseIssue.tooLong => l10n.backupPassphraseTooLong,
      BackupPassphraseIssue.common => l10n.backupPassphraseCommon,
      BackupPassphraseIssue.tooWeak => l10n.backupPassphraseWeak,
      null => null,
    };
  }

  String? _confirmationError(AppLocalizations l10n) {
    if (!_confirmationTouched && _confirmationController.text.isEmpty) {
      return null;
    }
    if (_confirmationController.text.isEmpty) {
      return l10n.backupPassphraseMismatch;
    }
    if (!_confirmationMatches) {
      return l10n.backupPassphraseMismatch;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final BackupExportOutcome? success = _outcome?.succeeded == true
        ? _outcome
        : null;
    return PopScope(
      canPop: !_exporting,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop && _exporting) {
          _cancelExport();
        }
      },
      child: AppScreenScaffold(
        title: l10n.backupCreateTitle,
        showBackButton: true,
        onBack: _exporting ? _cancelExport : null,
        child: success != null
            ? _SuccessView(outcome: success)
            : _buildForm(l10n),
      ),
    );
  }

  Widget _buildForm(AppLocalizations l10n) {
    final SaldovoColors colors = context.saldovoColors;
    final String? passphraseError = _passphraseError(l10n);
    final String? confirmationError = _confirmationError(l10n);
    final bool fieldsEnabled = !_exporting;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        SaldovoSpacing.md,
        SaldovoSpacing.xs,
        SaldovoSpacing.md,
        SaldovoSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _NoteCard(
            icon: Icons.lock_outline,
            text: l10n.backupPassphraseRecoveryHint,
          ),
          const SizedBox(height: SaldovoSpacing.sm),
          _NoteCard(
            icon: Icons.key_outlined,
            text: l10n.backupPassphrasePinHint,
          ),
          const SizedBox(height: SaldovoSpacing.sm),
          _NoteCard(
            icon: Icons.info_outline,
            text: l10n.backupIncludeDeletedHint,
          ),
          const SizedBox(height: SaldovoSpacing.lg),
          AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextField(
                  key: const ValueKey<String>('backup-passphrase-field'),
                  controller: _passphraseController,
                  enabled: fieldsEnabled,
                  obscureText: _obscurePassphrase,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  decoration: InputDecoration(
                    labelText: l10n.backupPassphraseLabel,
                    helperText: l10n.backupPassphraseHint,
                    helperMaxLines: 3,
                    errorMaxLines: 4,
                    errorText: passphraseError,
                    suffixIcon: _VisibilityToggle(
                      key: const ValueKey<String>(
                        'backup-passphrase-visibility',
                      ),
                      label: _obscurePassphrase
                          ? l10n.backupShowPassphrase
                          : l10n.backupHidePassphrase,
                      visible: !_obscurePassphrase,
                      onPressed: () => setState(
                        () => _obscurePassphrase = !_obscurePassphrase,
                      ),
                    ),
                  ),
                  onChanged: _scheduleStrengthCheck,
                ),
                const SizedBox(height: SaldovoSpacing.xs),
                _StrengthStatus(
                  checking: _strengthChecking,
                  analysis: _analysis,
                  blocked: passphraseError != null,
                ),
                const SizedBox(height: SaldovoSpacing.md),
                TextField(
                  key: const ValueKey<String>(
                    'backup-passphrase-confirm-field',
                  ),
                  controller: _confirmationController,
                  enabled: fieldsEnabled,
                  obscureText: _obscureConfirmation,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  decoration: InputDecoration(
                    labelText: l10n.backupPassphraseConfirmLabel,
                    errorText: confirmationError,
                    errorMaxLines: 4,
                    suffixIcon: _VisibilityToggle(
                      key: const ValueKey<String>(
                        'backup-passphrase-confirm-visibility',
                      ),
                      label: _obscureConfirmation
                          ? l10n.backupShowConfirmation
                          : l10n.backupHideConfirmation,
                      visible: !_obscureConfirmation,
                      onPressed: () => setState(
                        () => _obscureConfirmation = !_obscureConfirmation,
                      ),
                    ),
                  ),
                  onChanged: (_) => setState(() {
                    _confirmationTouched = true;
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: SaldovoSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const ValueKey<String>('backup-generate-button'),
              onPressed: fieldsEnabled ? _generatePassphrase : null,
              icon: const AppIcon(Icons.auto_awesome_outlined, size: 18),
              label: Text(l10n.backupGeneratePassphrase),
            ),
          ),
          if (_generatedPassphrase != null) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.sm),
            _GeneratedPassphraseCard(phrase: _generatedPassphrase!),
          ],
          const SizedBox(height: SaldovoSpacing.sm),
          CheckboxListTile(
            key: const ValueKey<String>('backup-saved-checkbox'),
            value: _confirmed,
            onChanged: fieldsEnabled
                ? (bool? value) => setState(() => _confirmed = value ?? false)
                : null,
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: Text(
              l10n.backupConfirmSaved,
              style: SaldovoTypography.rowDetail.copyWith(color: colors.ink),
            ),
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.sm),
            ErrorBanner(
              key: const ValueKey<String>('backup-export-error'),
              message: appErrorMessage(_error!, l10n),
              onRetry: () => unawaited(
                _startExport(_lastTarget ?? BackupExportTarget.share),
              ),
            ),
          ],
          const SizedBox(height: SaldovoSpacing.lg),
          if (_exporting)
            _ExportProgressCard(
              phase: _phase,
              awaitingSystem: _awaitingSystem,
              onCancel: _cancelExport,
            )
          else ...<Widget>[
            FilledButton(
              key: const ValueKey<String>('backup-share-button'),
              onPressed: _canExport
                  ? () => unawaited(_startExport(BackupExportTarget.share))
                  : null,
              child: Text(l10n.backupShare),
            ),
            const SizedBox(height: SaldovoSpacing.xs),
            OutlinedButton(
              key: const ValueKey<String>('backup-save-button'),
              onPressed: _canExport
                  ? () => unawaited(_startExport(BackupExportTarget.saveToFile))
                  : null,
              child: Text(l10n.backupSaveToFile),
            ),
          ],
        ],
      ),
    );
  }
}

String _phaseLabel(AppLocalizations l10n, BackupExportPhase? phase) {
  return switch (phase) {
    BackupExportPhase.encrypting => l10n.backupPhaseEncrypting,
    BackupExportPhase.preparingFile => l10n.backupPhasePreparingFile,
    null => l10n.backupExportProgressLabel,
  };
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

class _StrengthStatus extends StatelessWidget {
  const _StrengthStatus({
    required this.checking,
    required this.analysis,
    required this.blocked,
  });

  final bool checking;
  final BackupPassphraseAnalysis? analysis;
  final bool blocked;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    if (checking) {
      return Semantics(
        key: const ValueKey<String>('backup-strength-checking'),
        liveRegion: true,
        label: l10n.backupPassphraseStrengthChecking,
        child: ExcludeSemantics(
          child: Row(
            children: <Widget>[
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: SaldovoSpacing.xs),
              Expanded(
                child: Text(
                  l10n.backupPassphraseStrengthChecking,
                  style: SaldovoTypography.rowDetail.copyWith(
                    color: colors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (analysis == null || blocked || analysis!.issue != null) {
      return const SizedBox.shrink();
    }
    if (analysis!.isWarning) {
      return Semantics(
        key: const ValueKey<String>('backup-strength-fair'),
        liveRegion: true,
        label:
            '${l10n.backupPassphraseStrengthLabel}: '
            '${l10n.backupPassphraseStrengthFair}',
        child: ExcludeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: AppIcon(
                  Icons.info_outline,
                  size: 16,
                  color: colors.accentText,
                ),
              ),
              const SizedBox(width: SaldovoSpacing.xxs),
              Expanded(
                child: Text(
                  l10n.backupPassphraseStrengthFair,
                  style: SaldovoTypography.rowDetail.copyWith(
                    color: colors.accentText,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (analysis!.isStrong) {
      return Semantics(
        key: const ValueKey<String>('backup-strength-strong'),
        liveRegion: true,
        label:
            '${l10n.backupPassphraseStrengthLabel}: '
            '${l10n.backupPassphraseStrengthStrong}',
        child: ExcludeSemantics(
          child: Row(
            children: <Widget>[
              AppIcon(
                Icons.check_circle_outline,
                size: 16,
                color: colors.positive,
              ),
              const SizedBox(width: SaldovoSpacing.xxs),
              Expanded(
                child: Text(
                  l10n.backupPassphraseStrengthStrong,
                  style: SaldovoTypography.rowDetail.copyWith(
                    color: colors.positive,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _GeneratedPassphraseCard extends StatelessWidget {
  const _GeneratedPassphraseCard({required this.phrase});

  final String phrase;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primarySoft,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        border: Border.all(color: colors.primary),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SaldovoSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.backupGeneratedPassphraseTitle,
              style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
            ),
            const SizedBox(height: SaldovoSpacing.xxs),
            Text(
              phrase,
              key: const ValueKey<String>('backup-generated-passphrase'),
              style: SaldovoTypography.body.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: SaldovoSpacing.xxs),
            Text(
              l10n.backupGeneratedPassphraseHint,
              style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExportProgressCard extends StatelessWidget {
  const _ExportProgressCard({
    required this.phase,
    required this.awaitingSystem,
    required this.onCancel,
  });

  final BackupExportPhase? phase;
  final bool awaitingSystem;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        border: Border.all(color: colors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SaldovoSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppProgress(
              key: const ValueKey<String>('backup-export-progress'),
              phase: _phaseLabel(l10n, phase),
              detail: l10n.backupExportProgressLabel,
            ),
            if (!awaitingSystem) ...<Widget>[
              const SizedBox(height: SaldovoSpacing.sm),
              OutlinedButton(
                key: const ValueKey<String>('backup-cancel-export'),
                onPressed: onCancel,
                child: Text(l10n.backupCancelExport),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.outcome});

  final BackupExportOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final DateTime? savedAt = outcome.lastBackupAt;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        SaldovoSpacing.md,
        SaldovoSpacing.xl,
        SaldovoSpacing.md,
        SaldovoSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(SaldovoRadii.card),
              border: Border.all(color: colors.line),
            ),
            child: Padding(
              padding: const EdgeInsets.all(SaldovoSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppIcon(
                    Icons.check_circle_outline,
                    size: SaldovoSizes.iconLarge,
                    color: colors.positive,
                  ),
                  const SizedBox(height: SaldovoSpacing.sm),
                  Text(
                    l10n.backupSuccessTitle,
                    key: const ValueKey<String>('backup-success-title'),
                    style: SaldovoTypography.title.copyWith(color: colors.ink),
                  ),
                  if (savedAt != null) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.xs),
                    Text(
                      l10n.backupSuccessLastBackup(
                        AppFormats.dateTime(savedAt.toLocal()),
                      ),
                      key: const ValueKey<String>('backup-success-last-backup'),
                      style: SaldovoTypography.body.copyWith(color: colors.ink),
                    ),
                  ],
                  if (outcome.fileName != null) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.xxs),
                    Text(
                      l10n.backupSuccessFileName(outcome.fileName!),
                      key: const ValueKey<String>('backup-success-file-name'),
                      style: SaldovoTypography.rowDetail.copyWith(
                        color: colors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: SaldovoSpacing.lg),
          FilledButton(
            key: const ValueKey<String>('backup-done-button'),
            onPressed: () => Navigator.of(context).maybePop(),
            child: Text(l10n.backupDone),
          ),
        ],
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface2,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SaldovoSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: AppIcon(
                icon,
                size: SaldovoSizes.iconSmall,
                color: colors.muted,
              ),
            ),
            const SizedBox(width: SaldovoSpacing.xs),
            Expanded(
              child: Text(
                text,
                style: SaldovoTypography.rowDetail.copyWith(
                  color: colors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
