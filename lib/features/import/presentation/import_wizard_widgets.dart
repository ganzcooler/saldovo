import 'package:material_ui/material_ui.dart';

import '../../../core/domain/name_key.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_presentation.dart';
import '../domain/csv_models.dart';
import '../domain/csv_parser.dart';
import '../domain/csv_validation.dart';
import '../domain/import_models.dart';
import 'import_presentation.dart';

class ImportCategorySelection {
  const ImportCategorySelection(this.categoryId);

  final String? categoryId;
}

Future<ImportCategorySelection?> showImportCategorySheet({
  required BuildContext context,
  required List<Category> categories,
  required String? selectedCategoryId,
}) {
  final AppLocalizations l10n = context.l10n;
  final SaldovoColors colors = context.saldovoColors;
  final List<Category> active =
      categories
          .where((Category c) => c.archivedAt == null)
          .toList(growable: false)
        ..sort((Category a, Category b) => compareGermanNames(a.name, b.name));
  return showAppSheet<ImportCategorySelection>(
    context: context,
    title: l10n.importCategorySheetTitle,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AppTappable(
          key: const ValueKey<String>('import-category-none'),
          semanticsLabel: l10n.captureWithoutCategory,
          selected: selectedCategoryId == null,
          borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
          onTap: () =>
              Navigator.of(context).pop(const ImportCategorySelection(null)),
          child: Padding(
            padding: const EdgeInsets.all(SaldovoSpacing.xs),
            child: Row(
              children: <Widget>[
                Container(
                  width: SaldovoSizes.settingsIconContainer,
                  height: SaldovoSizes.settingsIconContainer,
                  decoration: BoxDecoration(
                    color: colors.surface2,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: AppIcon(
                    Icons.category_outlined,
                    size: SaldovoSizes.iconSmall,
                    color: colors.muted,
                  ),
                ),
                const SizedBox(width: SaldovoSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.captureWithoutCategory,
                    style: SaldovoTypography.rowTitle.copyWith(
                      color: colors.ink,
                    ),
                  ),
                ),
                if (selectedCategoryId == null)
                  AppIcon(
                    Icons.check,
                    size: SaldovoSizes.iconSmall,
                    color: colors.primary,
                  ),
              ],
            ),
          ),
        ),
        for (final Category category in active)
          AppTappable(
            key: ValueKey<String>('import-category-${category.id}'),
            semanticsLabel: category.name,
            selected: selectedCategoryId == category.id,
            borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
            onTap: () =>
                Navigator.of(context).pop(ImportCategorySelection(category.id)),
            child: Padding(
              padding: const EdgeInsets.all(SaldovoSpacing.xs),
              child: Row(
                children: <Widget>[
                  CategoryAvatar(icon: category.icon, color: category.color),
                  const SizedBox(width: SaldovoSpacing.sm),
                  Expanded(
                    child: Text(
                      category.name,
                      style: SaldovoTypography.rowTitle.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  ),
                  if (selectedCategoryId == category.id)
                    AppIcon(
                      Icons.check,
                      size: SaldovoSizes.iconSmall,
                      color: colors.primary,
                    ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

Widget _semanticTableCell(String header, String value) {
  return Semantics(
    label: '$header: $value',
    excludeSemantics: true,
    child: Text(value),
  );
}

class ImportRawPreviewTable extends StatelessWidget {
  const ImportRawPreviewTable({super.key, required this.layout});

  final CsvParsedLayout layout;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final List<CsvColumn> columns = layout.columns;
    final int columnCount = columns.isNotEmpty
        ? columns.length
        : layout.records.fold<int>(
            0,
            (int max, CsvRecord r) =>
                r.fields.length > max ? r.fields.length : max,
          );
    final List<CsvRecord> records = layout.records
        .take(15)
        .toList(growable: false);
    final List<String> headers = <String>[
      l10n.importLineLabel,
      for (int i = 0; i < columnCount; i++)
        i < columns.length ? columns[i].label : l10n.importColumnLabel(i + 1),
    ];
    final List<DataColumn> dataColumns = <DataColumn>[
      for (final String header in headers) DataColumn(label: Text(header)),
    ];
    final List<DataRow> dataRows = <DataRow>[
      for (final CsvRecord record in records)
        DataRow(
          cells: <DataCell>[
            DataCell(_semanticTableCell(headers[0], '${record.lineNumber}')),
            for (int i = 0; i < columnCount; i++)
              DataCell(
                _semanticTableCell(
                  headers[i + 1],
                  i < record.fields.length ? record.fields[i] : '',
                ),
              ),
          ],
        ),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        key: const ValueKey<String>('import-raw-preview-table'),
        headingRowHeight: 40,
        dataRowMinHeight: 32,
        dataRowMaxHeight: 56,
        columnSpacing: SaldovoSpacing.md,
        headingTextStyle: SaldovoTypography.label.copyWith(color: colors.muted),
        dataTextStyle: SaldovoTypography.rowDetail.copyWith(color: colors.ink),
        columns: dataColumns,
        rows: dataRows,
      ),
    );
  }
}

class ImportInterpretedPreviewTable extends StatelessWidget {
  const ImportInterpretedPreviewTable({
    super.key,
    required this.rows,
    required this.categories,
    required this.categoryOverrides,
  });

  final List<CsvValidatedRow> rows;
  final List<Category> categories;
  final Map<int, String?> categoryOverrides;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final Map<String, String> categoryNames = <String, String>{
      for (final Category category in categories) category.id: category.name,
    };
    final Map<String, CsvCategoryOption> categoryOptions =
        <String, CsvCategoryOption>{
          for (final Category category in categories)
            category.id: CsvCategoryOption(
              id: category.id,
              name: category.name,
            ),
        };
    final List<CsvValidatedRow> preview = rows.take(10).toList(growable: false);
    final List<String> headers = <String>[
      l10n.importPreviewDate,
      l10n.importPreviewAmount,
      l10n.importPreviewType,
      l10n.importPreviewTitleColumn,
      l10n.importPreviewPayee,
      l10n.importPreviewCategory,
    ];
    final List<DataColumn> dataColumns = <DataColumn>[
      for (final String header in headers) DataColumn(label: Text(header)),
    ];
    final List<DataRow> dataRows = <DataRow>[
      for (final CsvValidatedRow row in preview)
        DataRow(
          key: ValueKey<String>('import-preview-row-${row.recordIndex}'),
          cells: <DataCell>[
            DataCell(_semanticTableCell(headers[0], row.date ?? '—')),
            DataCell(_semanticTableCell(headers[1], importSignedAmount(row))),
            DataCell(
              _semanticTableCell(
                headers[2],
                importTypeShortLabel(row.type, l10n),
              ),
            ),
            DataCell(
              _semanticTableCell(
                headers[3],
                row.title ?? _problemSummary(row, l10n),
              ),
            ),
            DataCell(_semanticTableCell(headers[4], row.payee ?? '—')),
            DataCell(
              _semanticTableCell(
                headers[5],
                categoryOverrides.containsKey(row.recordIndex)
                    ? activeCategoryLabel(
                        categoryOverrides[row.recordIndex],
                        categoryOptions,
                      )
                    : (row.categoryId == null
                          ? l10n.captureWithoutCategory
                          : (categoryNames[row.categoryId] ??
                                l10n.captureWithoutCategory)),
              ),
            ),
          ],
        ),
    ];
    if (preview.isEmpty) {
      return Text(
        l10n.importPreviewError,
        style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        key: const ValueKey<String>('import-interpreted-preview-table'),
        headingRowHeight: 40,
        dataRowMinHeight: 32,
        dataRowMaxHeight: 56,
        columnSpacing: SaldovoSpacing.md,
        headingTextStyle: SaldovoTypography.label.copyWith(color: colors.muted),
        dataTextStyle: SaldovoTypography.rowDetail.copyWith(color: colors.ink),
        columns: dataColumns,
        rows: dataRows,
      ),
    );
  }

  String _problemSummary(CsvValidatedRow row, AppLocalizations l10n) {
    for (final CsvRowProblem problem in row.problems) {
      if (problem.severity == ImportProblemSeverity.error) {
        return problem.message;
      }
    }
    return l10n.importPreviewError;
  }
}

class ImportSummaryCard extends StatelessWidget {
  const ImportSummaryCard({super.key, required this.summary});

  final CsvValidationSummary summary;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final List<({CsvRowState state, int count})> states =
        <({CsvRowState state, int count})>[
          (state: CsvRowState.valid, count: summary.valid),
          (state: CsvRowState.duplicate, count: summary.duplicate),
          (state: CsvRowState.warning, count: summary.warning),
          (state: CsvRowState.error, count: summary.error),
          (state: CsvRowState.skipped, count: summary.skipped),
        ];
    return Container(
      padding: const EdgeInsets.all(SaldovoSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        border: Border.all(color: colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.importReviewSummaryTitle,
            style: SaldovoTypography.title.copyWith(color: colors.ink),
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          Wrap(
            spacing: SaldovoSpacing.md,
            runSpacing: SaldovoSpacing.xs,
            children: <Widget>[
              for (final item in states)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    AppIcon(
                      importRowStateIcon(item.state),
                      size: 16,
                      color: importRowStateColor(item.state, colors),
                    ),
                    const SizedBox(width: SaldovoSpacing.xxs),
                    Text(
                      '${importRowStateLabel(item.state, l10n)}: '
                      '${item.count}',
                      style: SaldovoTypography.body.copyWith(color: colors.ink),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: SaldovoSpacing.sm),
          Text(
            '${l10n.importDateRangeLabel}: '
            '${importSummaryDateRange(summary.dateMin, summary.dateMax)}',
            style: SaldovoTypography.body.copyWith(color: colors.ink),
          ),
          const SizedBox(height: SaldovoSpacing.xxs),
          Text(
            l10n.importSumsValue(
              AppFormats.currencyCents(summary.sumExpenseCents),
              AppFormats.currencyCents(summary.sumIncomeCents),
            ),
            style: SaldovoTypography.body.copyWith(color: colors.ink),
          ),
        ],
      ),
    );
  }
}

class ImportLabeledDropdown<T> extends StatelessWidget {
  const ImportLabeledDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.dropdownKey,
  });

  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final Key? dropdownKey;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: SaldovoTypography.label.copyWith(color: colors.muted),
        ),
        const SizedBox(height: SaldovoSpacing.xxs),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: SaldovoSpacing.sm),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
            border: Border.all(color: colors.line),
          ),
          child: DropdownButton<T>(
            key: dropdownKey,
            value: value,
            isExpanded: true,
            underline: const SizedBox.shrink(),
            items: items,
            onChanged: onChanged,
            style: SaldovoTypography.body.copyWith(color: colors.ink),
          ),
        ),
      ],
    );
  }
}
