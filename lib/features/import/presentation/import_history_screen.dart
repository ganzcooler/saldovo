import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_icon_action.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../data/csv_file_picker_provider.dart';
import '../domain/import_models.dart';
import 'import_pending_file.dart';
import 'import_presentation.dart';
import 'import_queries.dart';

/// CSV-Import entry: permanent file-picker action and persistent batch history.
class ImportHistoryScreen extends ConsumerStatefulWidget {
  const ImportHistoryScreen({super.key});

  @override
  ConsumerState<ImportHistoryScreen> createState() =>
      _ImportHistoryScreenState();
}

class _ImportHistoryScreenState extends ConsumerState<ImportHistoryScreen> {
  bool _picking = false;
  Object? _pickError;

  Future<void> _pickFile() async {
    if (_picking) {
      return;
    }
    setState(() {
      _picking = true;
      _pickError = null;
    });
    try {
      final file = await ref.read(csvFilePickerProvider).pickCsvFile();
      if (!mounted) {
        return;
      }
      setState(() => _picking = false);
      if (file == null) {
        return;
      }
      ref.read(pendingImportFileProvider.notifier).put(file);
      await const ImportWizardRoute().push<void>(context);
      if (!mounted) {
        return;
      }
      ref.invalidate(importHistoryProvider);
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _picking = false;
        _pickError = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<ImportHistoryData> history = ref.watch(
      importHistoryProvider,
    );
    return AppScreenScaffold(
      title: l10n.importTitle,
      showBackButton: true,
      actions: <Widget>[
        AppIconAction(
          key: const ValueKey<String>('import-select-file'),
          icon: Icons.file_open_outlined,
          label: l10n.importSelectFile,
          onPressed: _picking ? null : () => unawaited(_pickFile()),
        ),
      ],
      child: Column(
        children: <Widget>[
          if (_picking)
            const LinearProgressIndicator(
              key: ValueKey<String>('import-pick-progress'),
              minHeight: 2,
            ),
          if (_pickError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SaldovoSpacing.md,
                SaldovoSpacing.sm,
                SaldovoSpacing.md,
                0,
              ),
              child: ErrorBanner(
                key: const ValueKey<String>('import-pick-error'),
                message: l10n.importFilePickError,
                onRetry: () => unawaited(_pickFile()),
              ),
            ),
          Expanded(
            child: history.when(
              loading: () => const _ImportHistorySkeleton(),
              error: (Object error, StackTrace stackTrace) => ScreenErrorState(
                title: l10n.importHistoryLoadError,
                description: l10n.errorUnexpected,
                onRetry: () => ref.invalidate(importHistoryProvider),
              ),
              data: (ImportHistoryData data) => _buildContent(context, data),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, ImportHistoryData data) {
    final AppLocalizations l10n = context.l10n;
    if (data.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(SaldovoSpacing.md),
        child: EmptyState.compact(
          icon: Icons.list_alt_outlined,
          title: l10n.importHistoryEmptyTitle,
          description: l10n.importHistoryEmptyDescription,
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: SaldovoSpacing.xxl),
      itemCount: data.items.length,
      itemBuilder: (BuildContext context, int index) {
        final ImportHistoryItem item = data.items[index];
        return _ImportBatchRow(
          key: ValueKey<String>('import-batch-row-${item.batch.id}'),
          item: item,
          onTap: () => unawaited(
            ImportBatchDetailRoute(batchId: item.batch.id).push<void>(context),
          ),
        );
      },
    );
  }
}

class _ImportHistorySkeleton extends StatelessWidget {
  const _ImportHistorySkeleton();

  @override
  Widget build(BuildContext context) {
    return const DelayedSkeleton(
      child: Column(
        children: <Widget>[
          SizedBox(height: SaldovoSpacing.md),
          SkeletonRow(),
          SkeletonRow(),
          SkeletonRow(),
        ],
      ),
    );
  }
}

class _ImportBatchRow extends StatelessWidget {
  const _ImportBatchRow({super.key, required this.item, required this.onTap});

  final ImportHistoryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final ImportBatch batch = item.batch;
    final String statusLabel = importBatchStatusLabel(batch.status, l10n);
    final String accountName = item.account?.name ?? '—';
    final String time = AppFormats.dateTime(batch.importedAt.toLocal());
    final String counters = l10n.importHistoryCounters(
      batch.rowsImported,
      batch.rowsDuplicate,
      batch.rowsError,
    );
    final String semanticsLabel = <String>[
      batch.fileName,
      time,
      accountName,
      statusLabel,
      counters,
    ].join(', ');
    final Color statusColor = importBatchStatusColor(batch.status, colors);
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: AppTappable(
        semanticsLabel: semanticsLabel,
        excludeSemantics: true,
        borderRadius: BorderRadius.zero,
        onTap: onTap,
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
                  importBatchStatusIcon(batch.status),
                  size: SaldovoSizes.iconSmall,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: SaldovoSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      batch.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SaldovoTypography.rowTitle.copyWith(
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: SaldovoSpacing.xxs),
                    Text(
                      '$time · $accountName',
                      style: SaldovoTypography.rowDetail.copyWith(
                        color: colors.muted,
                      ),
                    ),
                    const SizedBox(height: SaldovoSpacing.xxs),
                    Text(
                      counters,
                      style: SaldovoTypography.rowDetail.copyWith(
                        color: colors.muted,
                      ),
                    ),
                    const SizedBox(height: SaldovoSpacing.xxs),
                    Text(
                      statusLabel,
                      style: SaldovoTypography.label.copyWith(
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: SaldovoSpacing.xs),
              AppIcon(
                Icons.chevron_right,
                size: SaldovoSizes.iconSmall,
                color: colors.faint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
