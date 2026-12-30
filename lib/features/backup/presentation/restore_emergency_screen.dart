import 'dart:async';

import 'package:flutter/services.dart' show SystemNavigator;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/diagnostics/diagnostics_exporter.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/logging/log_formatter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_focus_title.dart';
import '../../../core/widgets/error_banner.dart';

/// Blocking emergency view when an interrupted restore cannot be rolled back.
/// Never shows financial data; only retry, app restart and diagnostics export.
class RestoreEmergencyScreen extends ConsumerStatefulWidget {
  const RestoreEmergencyScreen({super.key, required this.onRetry, this.error});

  final Future<void> Function() onRetry;
  final Object? error;

  @override
  ConsumerState<RestoreEmergencyScreen> createState() =>
      _RestoreEmergencyScreenState();
}

class _RestoreEmergencyScreenState
    extends ConsumerState<RestoreEmergencyScreen> {
  bool _retrying = false;
  bool _resolved = false;
  Object? _retryError;
  bool _exporting = false;
  bool _exported = false;
  Object? _exportError;

  Future<void> _retry() async {
    if (_retrying) {
      return;
    }
    setState(() {
      _retrying = true;
      _retryError = null;
    });
    try {
      await widget.onRetry();
      if (!mounted) {
        return;
      }
      setState(() {
        _retrying = false;
        _resolved = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).maybePop();
        }
      });
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _retrying = false;
        _retryError = error;
      });
    }
  }

  Future<void> _export() async {
    setState(() {
      _exporting = true;
      _exported = false;
      _exportError = null;
    });
    try {
      await ref
          .read(diagnosticsExporterProvider)
          .export(
            lastErrorType: technicalErrorType(widget.error ?? _retryError),
          );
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

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final Object? shownError = _retryError ?? widget.error;
    return PopScope(
      canPop: _resolved,
      child: Scaffold(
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
                      text: l10n.restoreEmergencyTitle,
                      style: SaldovoTypography.screenTitle.copyWith(
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: SaldovoSpacing.sm),
                    Text(
                      l10n.restoreEmergencyDescription,
                      style: SaldovoTypography.body.copyWith(
                        color: colors.muted,
                      ),
                    ),
                    if (_retryError != null) ...<Widget>[
                      const SizedBox(height: SaldovoSpacing.md),
                      ErrorBanner(
                        key: const ValueKey<String>(
                          'restore-emergency-retry-error',
                        ),
                        message: appErrorMessage(shownError!, l10n),
                        onRetry: () => unawaited(_retry()),
                      ),
                    ],
                    if (_exportError != null) ...<Widget>[
                      const SizedBox(height: SaldovoSpacing.md),
                      ErrorBanner(
                        message: appErrorMessage(_exportError!, l10n),
                        onRetry: () => unawaited(_export()),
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
                      key: const ValueKey<String>('restore-emergency-retry'),
                      onPressed: _retrying ? null : () => unawaited(_retry()),
                      child: Text(l10n.actionRetry),
                    ),
                    const SizedBox(height: SaldovoSpacing.xs),
                    OutlinedButton(
                      key: const ValueKey<String>('restore-emergency-restart'),
                      onPressed: _retrying
                          ? null
                          : () => unawaited(SystemNavigator.pop()),
                      child: Text(l10n.restoreRestartApp),
                    ),
                    const SizedBox(height: SaldovoSpacing.xs),
                    OutlinedButton(
                      key: const ValueKey<String>(
                        'restore-emergency-diagnostics',
                      ),
                      onPressed: _exporting ? null : () => unawaited(_export()),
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
      ),
    );
  }
}
