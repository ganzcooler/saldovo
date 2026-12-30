import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/diagnostics/diagnostics_exporter.dart';
import '../../core/errors/error_messages.dart';
import '../../core/l10n/l10n.dart';
import '../../core/logging/log_formatter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_focus_title.dart';
import '../../core/widgets/app_progress.dart';
import '../../core/widgets/error_banner.dart';
import '../../features/app_lock/presentation/app_lock_screen.dart';
import '../../features/backup/presentation/restore_emergency_screen.dart';
import '../../features/data_reset/presentation/data_reset_failure_screen.dart';
import '../../features/data_reset/presentation/data_reset_progress_screen.dart';
import 'bootstrap_controller.dart';
import 'bootstrap_state.dart';

class BootstrapGate extends ConsumerWidget {
  const BootstrapGate({super.key, required this.state});

  final BootstrapState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (state.stage) {
      BootstrapStage.starting => const _BootstrapStarting(
        phaseKey: _PhaseKey.opening,
      ),
      BootstrapStage.locked =>
        state.awaitingUnlock
            ? const AppLockScreen()
            : const _BootstrapStarting(phaseKey: _PhaseKey.preparing),
      BootstrapStage.failure => BootstrapFailureScreen(error: state.error),
      BootstrapStage.resetting => const DataResetProgressScreen(),
      BootstrapStage.resetFailure => DataResetFailureScreen(
        error: state.error,
        onRetry: () =>
            ref.read(bootstrapControllerProvider.notifier).retryDataReset(),
      ),
      BootstrapStage.emergency => RestoreEmergencyScreen(
        error: state.error,
        onRetry: () => ref.read(bootstrapControllerProvider.notifier).retry(),
      ),
      BootstrapStage.ready => const SizedBox.shrink(),
    };
  }
}

enum _PhaseKey { opening, preparing }

class _BootstrapStarting extends StatelessWidget {
  const _BootstrapStarting({required this.phaseKey});

  final _PhaseKey phaseKey;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SaldovoSizes.contentMaxWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.all(SaldovoSpacing.xl),
              child: AppProgress(
                phase: phaseKey == _PhaseKey.opening
                    ? l10n.bootstrapOpeningPhase
                    : l10n.bootstrapPreparingPhase,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BootstrapFailureScreen extends ConsumerStatefulWidget {
  const BootstrapFailureScreen({super.key, required this.error});

  final Object? error;

  @override
  ConsumerState<BootstrapFailureScreen> createState() =>
      _BootstrapFailureScreenState();
}

class _BootstrapFailureScreenState
    extends ConsumerState<BootstrapFailureScreen> {
  bool _exporting = false;
  bool _exported = false;
  Object? _exportError;

  Future<void> _export() async {
    setState(() {
      _exporting = true;
      _exported = false;
      _exportError = null;
    });
    try {
      await ref
          .read(diagnosticsExporterProvider)
          .export(lastErrorType: technicalErrorType(widget.error));
      if (!mounted) {
        return;
      }
      setState(() {
        _exporting = false;
        _exported = true;
      });
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _exporting = false;
        _exportError = error;
      });
    }
  }

  Future<void> _retry() {
    return ref.read(bootstrapControllerProvider.notifier).retry();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SaldovoSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: SaldovoSizes.contentMaxWidth,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppFocusTitle(
                    text: l10n.bootstrapFailureTitle,
                    style: SaldovoTypography.screenTitle.copyWith(
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: SaldovoSpacing.sm),
                  Text(
                    l10n.bootstrapFailureDescription,
                    style: SaldovoTypography.body.copyWith(color: colors.muted),
                  ),
                  if (_exportError != null) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.md),
                    ErrorBanner(
                      message: appErrorMessage(_exportError!, l10n),
                      onRetry: _export,
                    ),
                  ],
                  if (_exported) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.md),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.bootstrapDiagnosticsExported,
                        style: SaldovoTypography.body.copyWith(
                          color: colors.positive,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: SaldovoSpacing.lg),
                  FilledButton(
                    onPressed: _exporting ? null : _retry,
                    child: Text(l10n.actionRetry),
                  ),
                  const SizedBox(height: SaldovoSpacing.xs),
                  OutlinedButton(
                    onPressed: _exporting ? null : _export,
                    child: _exporting
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: SaldovoSpacing.xs),
                              Flexible(
                                child: Text(l10n.bootstrapExportDiagnostics),
                              ),
                            ],
                          )
                        : Text(l10n.bootstrapExportDiagnostics),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
