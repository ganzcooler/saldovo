import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_info/app_info.dart';
import '../../../core/diagnostics/diagnostics_exporter.dart';
import '../../../core/diagnostics/diagnostics_last_error.dart';
import '../../../core/diagnostics/diagnostics_log_store.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/section_heading.dart';
import '../data/app_info_provider.dart';
import '../data/diagnostics_providers.dart';
import '../domain/diagnostics_counts.dart';
import 'app_info_labels.dart';

enum _DiagnosticsAction { export, delete }

enum _DiagnosticsResult { exported, deleted }

/// Mehr → Über → Diagnose.
class DiagnosticsScreen extends ConsumerStatefulWidget {
  const DiagnosticsScreen({super.key});

  @override
  ConsumerState<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends ConsumerState<DiagnosticsScreen> {
  _DiagnosticsAction? _running;
  _DiagnosticsResult? _result;
  _DiagnosticsAction? _failedAction;
  Object? _actionError;

  bool get _busy => _running != null;
  bool get _exporting => _running == _DiagnosticsAction.export;
  bool get _deleting => _running == _DiagnosticsAction.delete;

  void _reload() {
    ref.invalidate(appInfoProvider);
    ref.invalidate(diagnosticsCountsProvider);
    ref.invalidate(diagnosticsLogsProvider);
  }

  Future<void> _run(_DiagnosticsAction action) async {
    if (_busy) {
      return;
    }
    setState(() {
      _running = action;
      _result = null;
      _failedAction = null;
      _actionError = null;
    });
    try {
      if (action == _DiagnosticsAction.export) {
        await ref
            .read(diagnosticsExporterProvider)
            .export(lastErrorType: ref.read(diagnosticsLastErrorProvider));
      } else {
        await ref.read(diagnosticsLogStoreProvider).deleteAll();
        if (!mounted) {
          return;
        }
        ref.read(diagnosticsLastErrorProvider.notifier).clear();
        ref.invalidate(diagnosticsLogsProvider);
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _running = null;
        _result = action == _DiagnosticsAction.export
            ? _DiagnosticsResult.exported
            : _DiagnosticsResult.deleted;
      });
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _running = null;
        _failedAction = action;
        _actionError = error;
      });
    }
  }

  Future<void> _confirmDelete() async {
    if (_busy) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showAppDialog<bool>(
      context: context,
      title: l10n.diagnosticsDeleteDialogTitle,
      content: Text(
        l10n.diagnosticsDeleteDialogBody,
        style: SaldovoTypography.body.copyWith(
          color: context.saldovoColors.ink,
        ),
      ),
      actions: <Widget>[
        Builder(
          builder: (BuildContext dialogContext) => TextButton(
            key: const ValueKey<String>('diagnostics-delete-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.actionCancel),
          ),
        ),
        Builder(
          builder: (BuildContext dialogContext) => FilledButton(
            key: const ValueKey<String>('diagnostics-delete-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.actionDelete),
          ),
        ),
      ],
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await _run(_DiagnosticsAction.delete);
  }

  void _retry() {
    final _DiagnosticsAction? failed = _failedAction;
    if (failed != null) {
      unawaited(_run(failed));
    }
  }

  String _appVersionValue(AppLocalizations l10n, AsyncValue<AppInfo?> appInfo) {
    return appInfo.when(
      data: (AppInfo? info) => appVersionText(l10n, info),
      loading: () => l10n.diagnosticsUnavailable,
      error: (Object error, StackTrace stackTrace) =>
          l10n.diagnosticsUnavailable,
    );
  }

  String _appBuildValue(AppLocalizations l10n, AsyncValue<AppInfo?> appInfo) {
    return appInfo.when(
      data: (AppInfo? info) => appBuildText(l10n, info),
      loading: () => l10n.diagnosticsUnavailable,
      error: (Object error, StackTrace stackTrace) =>
          l10n.diagnosticsUnavailable,
    );
  }

  String _countValue(
    AppLocalizations l10n,
    AsyncValue<DiagnosticsCounts> counts,
    int Function(DiagnosticsCounts counts) select,
  ) {
    return counts.when(
      data: (DiagnosticsCounts value) => '${select(value)}',
      loading: () => l10n.diagnosticsUnavailable,
      error: (Object error, StackTrace stackTrace) =>
          l10n.diagnosticsUnavailable,
    );
  }

  String _lastErrorValue(
    AppLocalizations l10n,
    String? lastErrorType,
    AsyncValue<DiagnosticsLogSummary> logs,
  ) {
    if (lastErrorType != null) {
      return lastErrorType;
    }
    return logs.when(
      data: (DiagnosticsLogSummary summary) =>
          summary.lastErrorType ?? l10n.diagnosticsUnavailable,
      loading: () => l10n.diagnosticsUnavailable,
      error: (Object error, StackTrace stackTrace) =>
          l10n.diagnosticsUnavailable,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final AsyncValue<AppInfo?> appInfo = ref.watch(appInfoProvider);
    final AsyncValue<DiagnosticsCounts> counts = ref.watch(
      diagnosticsCountsProvider,
    );
    final AsyncValue<DiagnosticsLogSummary> logs = ref.watch(
      diagnosticsLogsProvider,
    );
    final String? lastErrorType = ref.watch(diagnosticsLastErrorProvider);
    final int schemaVersion = ref.watch(diagnosticsSchemaVersionProvider);
    final DiagnosticsLogSummary? logSummary = logs.when(
      data: (DiagnosticsLogSummary summary) => summary,
      loading: () => null,
      error: (Object error, StackTrace stackTrace) => null,
    );
    final bool busy = _busy;
    final bool hasLogs = logSummary != null && !logSummary.isEmpty && !busy;
    final bool hasLoadError = counts.hasError || logs.hasError;

    return AppScreenScaffold(
      title: l10n.moreDiagnostics,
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
            if (hasLoadError) ...<Widget>[
              ErrorBanner(
                key: const ValueKey<String>('diagnostics-load-error'),
                message: l10n.diagnosticsLoadError,
                onRetry: _reload,
              ),
              const SizedBox(height: SaldovoSpacing.md),
            ],
            if (_actionError != null) ...<Widget>[
              ErrorBanner(
                key: const ValueKey<String>('diagnostics-action-error'),
                message: appErrorMessage(_actionError!, l10n),
                onRetry: _retry,
              ),
              const SizedBox(height: SaldovoSpacing.md),
            ],
            SectionHeading(l10n.diagnosticsInfoHeading),
            const SizedBox(height: SaldovoSpacing.xs),
            _DiagnosticsCard(
              children: <Widget>[
                _DiagnosticsInfoRow(
                  label: l10n.moreVersion,
                  value: _appVersionValue(l10n, appInfo),
                ),
                _DiagnosticsInfoRow(
                  label: l10n.diagnosticsBuildLabel,
                  value: _appBuildValue(l10n, appInfo),
                ),
                _DiagnosticsInfoRow(
                  label: l10n.diagnosticsSchemaVersionLabel,
                  value: '$schemaVersion',
                ),
                _DiagnosticsInfoRow(
                  label: l10n.diagnosticsLastErrorLabel,
                  value: _lastErrorValue(l10n, lastErrorType, logs),
                ),
              ],
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            SectionHeading(l10n.diagnosticsCountsHeading),
            const SizedBox(height: SaldovoSpacing.xs),
            _DiagnosticsCard(
              children: <Widget>[
                _DiagnosticsInfoRow(
                  label: l10n.diagnosticsCountAccounts,
                  value: _countValue(
                    l10n,
                    counts,
                    (DiagnosticsCounts c) => c.accounts,
                  ),
                ),
                _DiagnosticsInfoRow(
                  label: l10n.diagnosticsCountCategories,
                  value: _countValue(
                    l10n,
                    counts,
                    (DiagnosticsCounts c) => c.categories,
                  ),
                ),
                _DiagnosticsInfoRow(
                  label: l10n.diagnosticsCountTransactions,
                  value: _countValue(
                    l10n,
                    counts,
                    (DiagnosticsCounts c) => c.transactions,
                  ),
                ),
                _DiagnosticsInfoRow(
                  label: l10n.diagnosticsCountBudgets,
                  value: _countValue(
                    l10n,
                    counts,
                    (DiagnosticsCounts c) => c.budgets,
                  ),
                ),
                _DiagnosticsInfoRow(
                  label: l10n.diagnosticsCountRecurringRules,
                  value: _countValue(
                    l10n,
                    counts,
                    (DiagnosticsCounts c) => c.recurringRules,
                  ),
                ),
                _DiagnosticsInfoRow(
                  label: l10n.diagnosticsCountImportBatches,
                  value: _countValue(
                    l10n,
                    counts,
                    (DiagnosticsCounts c) => c.importBatches,
                  ),
                ),
              ],
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            SectionHeading(l10n.diagnosticsLogsHeading),
            const SizedBox(height: SaldovoSpacing.xs),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(SaldovoRadii.card),
                border: Border.all(color: colors.line),
              ),
              child: logs.when(
                loading: () => const _LogsLoading(),
                error: (Object error, StackTrace stackTrace) => Padding(
                  padding: const EdgeInsets.all(SaldovoSpacing.md),
                  child: Text(
                    l10n.diagnosticsUnavailable,
                    style: SaldovoTypography.body.copyWith(color: colors.muted),
                  ),
                ),
                data: (DiagnosticsLogSummary summary) {
                  if (summary.isEmpty) {
                    return EmptyState.hint(
                      icon: Icons.description_outlined,
                      title: l10n.diagnosticsNoLogs,
                      description: l10n.diagnosticsNoLogsDescription,
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.all(SaldovoSpacing.md),
                    child: Text(
                      l10n.diagnosticsLogEntryCount(summary.entryCount),
                      style: SaldovoTypography.body.copyWith(color: colors.ink),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: SaldovoSpacing.sm),
            Text(
              l10n.diagnosticsLoggingNote,
              style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
            ),
            const SizedBox(height: SaldovoSpacing.md),
            FilledButton(
              key: const ValueKey<String>('diagnostics-export-button'),
              onPressed: hasLogs
                  ? () => unawaited(_run(_DiagnosticsAction.export))
                  : null,
              child: _exporting
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: SaldovoSpacing.xs),
                        Flexible(child: Text(l10n.diagnosticsExporting)),
                      ],
                    )
                  : Text(l10n.diagnosticsExportLogs),
            ),
            const SizedBox(height: SaldovoSpacing.xs),
            OutlinedButton(
              key: const ValueKey<String>('diagnostics-delete-button'),
              onPressed: hasLogs ? () => unawaited(_confirmDelete()) : null,
              child: _deleting
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: SaldovoSpacing.xs),
                        Flexible(child: Text(l10n.diagnosticsDeleting)),
                      ],
                    )
                  : Text(l10n.diagnosticsDeleteLogs),
            ),
            if (_result == _DiagnosticsResult.exported) ...<Widget>[
              const SizedBox(height: SaldovoSpacing.md),
              Semantics(
                liveRegion: true,
                child: Text(
                  l10n.diagnosticsExported,
                  style: SaldovoTypography.body.copyWith(
                    color: colors.positive,
                  ),
                ),
              ),
            ],
            if (_result == _DiagnosticsResult.deleted) ...<Widget>[
              const SizedBox(height: SaldovoSpacing.md),
              Semantics(
                liveRegion: true,
                child: Text(
                  l10n.diagnosticsLogsDeleted,
                  style: SaldovoTypography.body.copyWith(
                    color: colors.positive,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LogsLoading extends StatelessWidget {
  const _LogsLoading();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Semantics(
      container: true,
      liveRegion: true,
      label: l10n.diagnosticsLogsLoading,
      child: const ExcludeSemantics(
        child: DelayedSkeleton(
          child: Padding(
            padding: EdgeInsets.all(SaldovoSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SkeletonBox(width: SaldovoSizes.skeletonLineWidth),
                SizedBox(height: SaldovoSpacing.sm),
                SkeletonRow(showTrailing: false),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DiagnosticsCard extends StatelessWidget {
  const _DiagnosticsCard({required this.children});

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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < children.length; i++) ...<Widget>[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: SaldovoSpacing.md,
                  color: colors.line,
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _DiagnosticsInfoRow extends StatelessWidget {
  const _DiagnosticsInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Semantics(
      container: true,
      label: '$label, $value',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: SaldovoSizes.minTouchTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SaldovoSpacing.md,
            vertical: SaldovoSpacing.sm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
                ),
              ),
              const SizedBox(width: SaldovoSpacing.sm),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: SaldovoTypography.rowDetail.copyWith(
                    color: colors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
