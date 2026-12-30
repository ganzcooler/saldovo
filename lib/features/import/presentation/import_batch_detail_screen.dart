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
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../../../core/widgets/section_heading.dart';
import '../../transactions/presentation/ledger_refresh.dart';
import '../data/import_repository_provider.dart';
import '../domain/import_models.dart';
import '../domain/import_snapshot.dart';
import 'import_presentation.dart';
import 'import_queries.dart';

class ImportBatchDetailScreen extends ConsumerStatefulWidget {
  const ImportBatchDetailScreen({super.key, required this.batchId});

  final String batchId;

  @override
  ConsumerState<ImportBatchDetailScreen> createState() =>
      _ImportBatchDetailScreenState();
}

class _ImportBatchDetailScreenState
    extends ConsumerState<ImportBatchDetailScreen> {
  bool _busy = false;
  Object? _actionError;

  Future<bool> _undo({required bool confirm, required int count}) async {
    if (_busy) {
      return false;
    }
    if (confirm) {
      final AppLocalizations l10n = context.l10n;
      final bool? confirmed = await showAppDialog<bool>(
        context: context,
        title: l10n.importUndoDialogTitle,
        content: Text(l10n.importUndoDialogBody(count)),
        actions: <Widget>[
          Builder(
            builder: (BuildContext dialogContext) => TextButton(
              key: const ValueKey<String>('import-undo-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.actionCancel),
            ),
          ),
          Builder(
            builder: (BuildContext dialogContext) => FilledButton(
              key: const ValueKey<String>('import-undo-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.importUndoConfirm),
            ),
          ),
        ],
      );
      if (confirmed != true || !mounted) {
        return false;
      }
    }
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      await container
          .read(importRepositoryProvider)
          .undoBatch(widget.batchId, DateTime.now().toUtc());
      refreshLedgerAfterMutation(container);
      container.invalidate(importHistoryProvider);
      container.invalidate(importBatchDetailProvider(widget.batchId));
      await container.read(importBatchDetailProvider(widget.batchId).future);
      if (mounted) {
        setState(() => _busy = false);
        final AppLocalizations l10n = context.l10n;
        ScaffoldMessenger.of(context)
          ..removeCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.importUndoSuccess)));
      }
      return true;
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _actionError = error;
        });
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<ImportBatchDetailData?> detail = ref.watch(
      importBatchDetailProvider(widget.batchId),
    );
    return AppScreenScaffold(
      title: l10n.importDetailTitle,
      showBackButton: true,
      child: detail.when(
        loading: () => const _DetailSkeleton(),
        error: (Object error, StackTrace stackTrace) => ScreenErrorState(
          title: l10n.importDetailLoadError,
          description: l10n.errorUnexpected,
          onRetry: () =>
              ref.invalidate(importBatchDetailProvider(widget.batchId)),
        ),
        data: (ImportBatchDetailData? data) {
          if (data == null) {
            return EmptyState.full(
              icon: Icons.search_off,
              title: l10n.importBatchNotFoundTitle,
              description: l10n.importBatchNotFoundDescription,
            );
          }
          return _buildContent(context, data);
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, ImportBatchDetailData data) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final ImportBatch batch = data.batch;
    final String statusLabel = importBatchStatusLabel(batch.status, l10n);
    final Color statusColor = importBatchStatusColor(batch.status, colors);
    final String accountName = data.account?.name ?? '—';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        SaldovoSpacing.md,
        SaldovoSpacing.md,
        SaldovoSpacing.md,
        SaldovoSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(bottom: SaldovoSpacing.sm),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          if (_actionError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: SaldovoSpacing.sm),
              child: ErrorBanner(
                key: const ValueKey<String>('import-undo-error'),
                message:
                    '${l10n.importUndoError} ${appErrorMessage(_actionError!, l10n)}',
                onRetry: () => unawaited(
                  _undo(confirm: false, count: data.activeTransactionCount),
                ),
              ),
            ),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    AppIcon(
                      importBatchStatusIcon(batch.status),
                      color: statusColor,
                    ),
                    const SizedBox(width: SaldovoSpacing.xs),
                    Expanded(
                      child: Text(
                        statusLabel,
                        style: SaldovoTypography.title.copyWith(
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SaldovoSpacing.sm),
                _DetailRow(label: l10n.importFileLabel, value: batch.fileName),
                _DetailRow(
                  label: l10n.importImportedAtLabel,
                  value: AppFormats.dateTime(batch.importedAt.toLocal()),
                ),
                _DetailRow(label: l10n.importAccountLabel, value: accountName),
                _DetailRow(
                  label: l10n.importCountsLabel,
                  value: <String>[
                    '${l10n.importCounterTotal}: ${batch.rowsTotal}',
                    '${l10n.importCounterImported}: ${batch.rowsImported}',
                    '${l10n.importCounterDuplicate}: ${batch.rowsDuplicate}',
                    '${l10n.importCounterWarning}: ${batch.rowsWarning}',
                    '${l10n.importCounterError}: ${batch.rowsError}',
                    '${l10n.importCounterSkipped}: ${batch.rowsSkipped}',
                  ].join(' · '),
                ),
                _DetailRow(
                  label: l10n.importDateRangeLabel,
                  value: importSummaryDateRange(batch.dateMin, batch.dateMax),
                ),
                _DetailRow(
                  label: l10n.importSumsLabel,
                  value: l10n.importSumsValue(
                    AppFormats.currencyCents(batch.sumExpenseCents),
                    AppFormats.currencyCents(batch.sumIncomeCents),
                  ),
                ),
                if (batch.undoneAt != null)
                  _DetailRow(
                    label: l10n.importStatusUndone,
                    value: AppFormats.dateTime(batch.undoneAt!.toLocal()),
                  ),
              ],
            ),
          ),
          const SizedBox(height: SaldovoSpacing.lg),
          SectionHeading(l10n.importSectionMapping),
          const SizedBox(height: SaldovoSpacing.xs),
          _MappingSnapshotCard(
            raw: batch.mappingSnapshot,
            categoryNames: data.categoryNames,
          ),
          const SizedBox(height: SaldovoSpacing.lg),
          SectionHeading(l10n.importSectionProblems),
          const SizedBox(height: SaldovoSpacing.xs),
          if (data.problems.isEmpty)
            _Card(
              child: EmptyState.compact(
                icon: Icons.check_circle_outline,
                title: l10n.importNoProblems,
                description: l10n.importNoProblemsDescription,
              ),
            )
          else
            _Card(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < data.problems.length; i++) ...<Widget>[
                    if (i > 0) Divider(height: 1, color: colors.line),
                    _ProblemRow(problem: data.problems[i]),
                  ],
                ],
              ),
            ),
          if (batch.status == ImportBatchStatus.committed) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.lg),
            FilledButton(
              key: const ValueKey<String>('import-undo-button'),
              onPressed: _busy
                  ? null
                  : () => unawaited(
                      _undo(confirm: true, count: data.activeTransactionCount),
                    ),
              child: Text(l10n.importUndo),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return const DelayedSkeleton(
      child: Padding(
        padding: EdgeInsets.all(SaldovoSpacing.md),
        child: Column(
          children: <Widget>[SkeletonRow(), SkeletonRow(), SkeletonRow()],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        border: Border.all(color: colors.line),
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(SaldovoSpacing.md),
        child: child,
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SaldovoSpacing.xxs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: SaldovoTypography.label.copyWith(color: colors.muted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: SaldovoTypography.body.copyWith(color: colors.ink),
          ),
        ],
      ),
    );
  }
}

class _MappingSnapshotCard extends StatelessWidget {
  const _MappingSnapshotCard({required this.raw, required this.categoryNames});

  final String raw;
  final Map<String, String> categoryNames;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final ImportSnapshotView view;
    try {
      view = ImportSnapshotView.parse(raw);
    } on Exception {
      return _Card(
        child: SelectableText(
          raw,
          key: const ValueKey<String>('import-mapping-raw'),
          style: SaldovoTypography.rowDetail.copyWith(color: colors.ink),
        ),
      );
    }

    String directional(Map<String, Object?> mapping, String key) {
      final Object? value = mapping[key];
      if (value is! Map) {
        return '—';
      }
      final List<String> parts = <String>[];
      void add(String part, String column) {
        final String labelValue = view.columnLabel(value[column]);
        if (labelValue != '—') {
          parts.add('$part: $labelValue');
        }
      }

      add(l10n.importMappingIncomeLabel, 'income');
      add(l10n.importMappingExpenseLabel, 'expense');
      add(l10n.importMappingFallbackLabel, 'single');
      return parts.isEmpty ? '—' : parts.join(' · ');
    }

    final Object? fallbackRaw = view.mapping['fallbackCategoryId'];
    final String? fallbackId = fallbackRaw is String ? fallbackRaw : null;
    final String fallbackLabel = fallbackId == null
        ? l10n.captureWithoutCategory
        : (categoryNames[fallbackId] ?? fallbackId);
    final String headerValue = view.headerless
        ? l10n.importHeaderlessValue
        : (view.headerLine == null
              ? '—'
              : l10n.importHeaderRowValue(view.headerLine!));

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _DetailRow(
            label: l10n.importEncodingLabel,
            value: encodingLabelFromName(view.encoding),
          ),
          _DetailRow(
            label: l10n.importDelimiterLabel,
            value: delimiterLabelFromName(view.delimiter),
          ),
          _DetailRow(label: l10n.importHeaderRowLabel, value: headerValue),
          _DetailRow(
            label: l10n.importDateFormatLabel,
            value: dateFormatLabel(view.dateFormat),
          ),
          _DetailRow(
            label: l10n.importNumberFormatLabel,
            value: numberFormatLabel(view.numberFormat),
          ),
          _DetailRow(
            label: l10n.importInvertSignLabel,
            value: view.mapping['invertSign'] == true
                ? l10n.importBooleanOn
                : l10n.importBooleanOff,
          ),
          _DetailRow(
            label: l10n.importMappingDate,
            value: view.mappingColumn('date'),
          ),
          _DetailRow(
            label: l10n.importMappingValueDate,
            value: view.mappingColumn('valueDate'),
          ),
          _DetailRow(
            label: l10n.importMappingAmount,
            value: view.mappingColumn('amount'),
          ),
          _DetailRow(
            label: l10n.importMappingDebit,
            value: view.mappingColumn('debit'),
          ),
          _DetailRow(
            label: l10n.importMappingCredit,
            value: view.mappingColumn('credit'),
          ),
          _DetailRow(
            label: l10n.importMappingAdditionalAmount,
            value: view.mappingColumn('additionalAmount'),
          ),
          _DetailRow(
            label: l10n.importMappingTitle,
            value: directional(view.mapping, 'title'),
          ),
          _DetailRow(
            label: l10n.importMappingPayee,
            value: directional(view.mapping, 'payee'),
          ),
          _DetailRow(
            label: l10n.importMappingNote,
            value: view.mappingColumn('note'),
          ),
          _DetailRow(
            label: l10n.importMappingCategory,
            value: view.mappingColumn('category'),
          ),
          _DetailRow(
            label: l10n.importMappingCurrency,
            value: view.mappingColumn('currency'),
          ),
          _DetailRow(
            label: l10n.importMappingStatus,
            value: view.mappingColumn('status'),
          ),
          _DetailRow(
            label: l10n.importMappingDirection,
            value: view.mappingColumn('direction'),
          ),
          _DetailRow(
            label: l10n.importMappingOwnIbanLabel,
            value: view.mappingColumn('ownIban'),
          ),
          _DetailRow(
            label: l10n.importMappingCounterIbanLabel,
            value: view.mappingColumn('counterIban'),
          ),
          _DetailRow(
            label: l10n.importFallbackCategoryLabel,
            value: fallbackLabel,
          ),
        ],
      ),
    );
  }
}

class _ProblemRow extends StatelessWidget {
  const _ProblemRow({required this.problem});

  final ImportProblem problem;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String severityLabel = importProblemSeverityLabel(
      problem.severity,
      l10n,
    );
    final String? rowLabel = problem.rowNumber == null
        ? null
        : l10n.importRowLine(problem.rowNumber!);
    final String semanticsLabel = <String>[
      severityLabel,
      ?rowLabel,
      problem.message,
      ?problem.rawExcerpt,
    ].join(', ');
    return Semantics(
      container: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SaldovoSpacing.md,
          vertical: SaldovoSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: AppIcon(
                importProblemSeverityIcon(problem.severity),
                size: SaldovoSizes.iconSmall,
                color: importProblemSeverityColor(problem.severity, colors),
              ),
            ),
            const SizedBox(width: SaldovoSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    <String>[severityLabel, ?rowLabel].join(' · '),
                    style: SaldovoTypography.label.copyWith(
                      color: colors.muted,
                    ),
                  ),
                  const SizedBox(height: SaldovoSpacing.xxs),
                  Text(
                    problem.message,
                    style: SaldovoTypography.body.copyWith(color: colors.ink),
                  ),
                  if (problem.rawExcerpt != null) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.xxs),
                    Text(
                      problem.rawExcerpt!,
                      style: SaldovoTypography.rowDetail.copyWith(
                        color: colors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
