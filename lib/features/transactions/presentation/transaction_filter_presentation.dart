import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../domain/transaction.dart';
import '../domain/transaction_filter.dart';

String transactionTypePluralLabel(TransactionType type, AppLocalizations l10n) {
  return switch (type) {
    TransactionType.expense => l10n.transactionsFilterTypeExpense,
    TransactionType.income => l10n.transactionsFilterTypeIncome,
    TransactionType.transfer => l10n.transactionsFilterTypeTransfer,
    TransactionType.adjustment => l10n.transactionsFilterTypeAdjustment,
  };
}

/// Chip label for the active period; a full custom month shows the month name.
String transactionPeriodChipLabel(
  TransactionPeriod period,
  DateTime now,
  AppLocalizations l10n,
) {
  final DateTime localNow = now.isUtc ? now.toLocal() : now;
  switch (period.preset) {
    case TransactionPeriodPreset.all:
      return '';
    case TransactionPeriodPreset.thisMonth:
      return AppFormats.monthYear(DateTime(localNow.year, localNow.month));
    case TransactionPeriodPreset.lastMonth:
      return AppFormats.monthYear(
        DateTime(localNow.year, localNow.month - 1, 1),
      );
    case TransactionPeriodPreset.custom:
      final DateTime? from = period.from;
      final DateTime? to = period.to;
      if (from == null || to == null) {
        return l10n.transactionsFilterPeriodCustom;
      }
      final DateTime fromDate = DateTime(from.year, from.month, from.day);
      final DateTime toDate = DateTime(to.year, to.month, to.day);
      if (fromDate.isAfter(toDate)) {
        return l10n.transactionsFilterFromAfterTo;
      }
      final bool isFullMonth =
          fromDate.day == 1 &&
          toDate.year == fromDate.year &&
          toDate.month == fromDate.month &&
          toDate.day == DateTime(fromDate.year, fromDate.month + 1, 0).day;
      if (isFullMonth) {
        return AppFormats.monthYear(fromDate);
      }
      if (fromDate == toDate) {
        return AppFormats.date(fromDate);
      }
      return '${AppFormats.date(fromDate)} – ${AppFormats.date(toDate)}';
  }
}

String transactionPeriodErrorText(
  TransactionPeriodError error,
  AppLocalizations l10n,
) {
  return switch (error) {
    TransactionPeriodError.fromAfterTo => l10n.transactionsFilterFromAfterTo,
    TransactionPeriodError.futureDate => l10n.transactionsFilterFutureDate,
  };
}
