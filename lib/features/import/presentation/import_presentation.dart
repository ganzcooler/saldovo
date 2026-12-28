import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/csv_validation.dart';
import '../domain/import_models.dart';

String importBatchStatusLabel(ImportBatchStatus status, AppLocalizations l10n) {
  return switch (status) {
    ImportBatchStatus.committed => l10n.importStatusCommitted,
    ImportBatchStatus.undone => l10n.importStatusUndone,
    ImportBatchStatus.failed => l10n.importStatusFailed,
  };
}

IconData importBatchStatusIcon(ImportBatchStatus status) {
  return switch (status) {
    ImportBatchStatus.committed => Icons.check_circle_outline,
    ImportBatchStatus.undone => Icons.undo,
    ImportBatchStatus.failed => Icons.error_outline,
  };
}

Color importBatchStatusColor(ImportBatchStatus status, SaldovoColors colors) {
  return switch (status) {
    ImportBatchStatus.committed => colors.primary,
    ImportBatchStatus.undone => colors.muted,
    ImportBatchStatus.failed => colors.negative,
  };
}

String importProblemSeverityLabel(
  ImportProblemSeverity severity,
  AppLocalizations l10n,
) {
  return switch (severity) {
    ImportProblemSeverity.error => l10n.importFilterError,
    ImportProblemSeverity.warning => l10n.importFilterWarning,
    ImportProblemSeverity.duplicate => l10n.importFilterDuplicate,
    ImportProblemSeverity.skipped => l10n.importFilterSkipped,
  };
}

IconData importProblemSeverityIcon(ImportProblemSeverity severity) {
  return switch (severity) {
    ImportProblemSeverity.error => Icons.error_outline,
    ImportProblemSeverity.warning => Icons.warning_amber_rounded,
    ImportProblemSeverity.duplicate => Icons.content_copy,
    ImportProblemSeverity.skipped => Icons.remove_circle_outline,
  };
}

String importRowStateLabel(CsvRowState state, AppLocalizations l10n) {
  return switch (state) {
    CsvRowState.valid => l10n.importFilterValid,
    CsvRowState.warning => l10n.importFilterWarning,
    CsvRowState.duplicate => l10n.importFilterDuplicate,
    CsvRowState.skipped => l10n.importFilterSkipped,
    CsvRowState.error => l10n.importFilterError,
  };
}

IconData importRowStateIcon(CsvRowState state) {
  return switch (state) {
    CsvRowState.valid => Icons.check_circle_outline,
    CsvRowState.warning => Icons.warning_amber_rounded,
    CsvRowState.duplicate => Icons.content_copy,
    CsvRowState.skipped => Icons.remove_circle_outline,
    CsvRowState.error => Icons.error_outline,
  };
}

Color importRowStateColor(CsvRowState state, SaldovoColors colors) {
  return switch (state) {
    CsvRowState.valid => colors.primary,
    CsvRowState.warning => colors.accentText,
    CsvRowState.duplicate => colors.muted,
    CsvRowState.skipped => colors.muted,
    CsvRowState.error => colors.negative,
  };
}

CsvRowState importRowStateForSeverity(ImportProblemSeverity severity) {
  return switch (severity) {
    ImportProblemSeverity.error => CsvRowState.error,
    ImportProblemSeverity.warning => CsvRowState.warning,
    ImportProblemSeverity.duplicate => CsvRowState.duplicate,
    ImportProblemSeverity.skipped => CsvRowState.skipped,
  };
}

Color importProblemSeverityColor(
  ImportProblemSeverity severity,
  SaldovoColors colors,
) {
  return importRowStateColor(importRowStateForSeverity(severity), colors);
}

String importTypeShortLabel(TransactionType? type, AppLocalizations l10n) {
  return switch (type) {
    TransactionType.expense => l10n.transactionTypeExpense,
    TransactionType.income => l10n.transactionTypeIncome,
    TransactionType.transfer => l10n.transactionTypeTransfer,
    TransactionType.adjustment => l10n.adjustmentBadge,
    null => '—',
  };
}

String importSignedAmount(CsvValidatedRow row) {
  if (row.amountCents == null || row.type == null) {
    return '—';
  }
  return AppFormats.currencyCents(row.signedAmountCents);
}

String importSummaryDateRange(String? dateMin, String? dateMax) {
  String format(String value) {
    final DateTime? parsed = DateTime.tryParse(value);
    return parsed == null ? value : AppFormats.date(parsed);
  }

  if (dateMin == null || dateMax == null) {
    return '—';
  }
  if (dateMin == dateMax) {
    return format(dateMin);
  }
  return '${format(dateMin)} – ${format(dateMax)}';
}
