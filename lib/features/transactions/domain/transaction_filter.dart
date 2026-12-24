import '../../../core/time/wall_clock.dart';
import 'transaction.dart';

enum TransactionPeriodPreset { all, thisMonth, lastMonth, custom }

/// Inclusive local calendar bounds (`YYYY-MM-DD`) for a transaction query.
final class TransactionDateBounds {
  const TransactionDateBounds({required this.from, required this.to});

  final DateTime from;
  final DateTime to;

  String get fromDate => WallClock.formatDate(from);
  String get toDate => WallClock.formatDate(to);
}

/// One selection for the period filter dimension.
final class TransactionPeriod {
  const TransactionPeriod.all()
    : preset = TransactionPeriodPreset.all,
      from = null,
      to = null;

  const TransactionPeriod.thisMonth()
    : preset = TransactionPeriodPreset.thisMonth,
      from = null,
      to = null;

  const TransactionPeriod.lastMonth()
    : preset = TransactionPeriodPreset.lastMonth,
      from = null,
      to = null;

  const TransactionPeriod.custom({required this.from, required this.to})
    : preset = TransactionPeriodPreset.custom;

  /// The full calendar month containing [month], as a custom range.
  factory TransactionPeriod.fullMonth(DateTime month) {
    final DateTime local = month.isUtc ? month.toLocal() : month;
    return TransactionPeriod.custom(
      from: DateTime(local.year, local.month, 1),
      to: DateTime(local.year, local.month + 1, 0),
    );
  }

  final TransactionPeriodPreset preset;
  final DateTime? from;
  final DateTime? to;

  bool get isAll => preset == TransactionPeriodPreset.all;

  bool get isActive => !isAll;

  /// Resolves this period against the local clock [now].
  TransactionDateBounds? resolve(DateTime now) {
    final DateTime localNow = now.isUtc ? now.toLocal() : now;
    final DateTime today = DateTime(
      localNow.year,
      localNow.month,
      localNow.day,
    );
    switch (preset) {
      case TransactionPeriodPreset.all:
        return null;
      case TransactionPeriodPreset.thisMonth:
        return TransactionDateBounds(
          from: DateTime(today.year, today.month, 1),
          to: DateTime(today.year, today.month + 1, 0),
        );
      case TransactionPeriodPreset.lastMonth:
        return TransactionDateBounds(
          from: DateTime(today.year, today.month - 1, 1),
          to: DateTime(today.year, today.month, 0),
        );
      case TransactionPeriodPreset.custom:
        final DateTime rawFrom = from!;
        final DateTime rawTo = to!;
        return TransactionDateBounds(
          from: DateTime(rawFrom.year, rawFrom.month, rawFrom.day),
          to: DateTime(rawTo.year, rawTo.month, rawTo.day),
        );
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is TransactionPeriod &&
        preset == other.preset &&
        _sameDate(from, other.from) &&
        _sameDate(to, other.to);
  }

  @override
  int get hashCode => Object.hash(preset, _dateHash(from), _dateHash(to));

  static bool _sameDate(DateTime? a, DateTime? b) {
    if (a == null || b == null) {
      return a == b;
    }
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static int? _dateHash(DateTime? value) {
    if (value == null) {
      return null;
    }
    return Object.hash(value.year, value.month, value.day);
  }
}

enum TransactionPeriodError { fromAfterTo, futureDate }

/// Validates an inclusive custom range: `from <= to` and no future date.
TransactionPeriodError? validateTransactionCustomRange({
  required DateTime from,
  required DateTime to,
  required DateTime now,
}) {
  final DateTime localNow = now.isUtc ? now.toLocal() : now;
  final DateTime today = DateTime(localNow.year, localNow.month, localNow.day);
  final DateTime fromDate = DateTime(from.year, from.month, from.day);
  final DateTime toDate = DateTime(to.year, to.month, to.day);
  if (fromDate.isAfter(today) || toDate.isAfter(today)) {
    return TransactionPeriodError.futureDate;
  }
  if (fromDate.isAfter(toDate)) {
    return TransactionPeriodError.fromAfterTo;
  }
  return null;
}

/// Typed transaction list filter: one selection per dimension, AND combined.
final class TransactionListFilter {
  const TransactionListFilter({
    this.period = const TransactionPeriod.all(),
    this.accountId,
    this.categoryId,
    this.uncategorized = false,
    this.type,
    this.resolvedDateFrom,
    this.resolvedDateTo,
  });

  final TransactionPeriod period;
  final String? accountId;
  final String? categoryId;
  final bool uncategorized;
  final TransactionType? type;

  /// Inclusive `YYYY-MM-DD` query bounds derived from [period] for a clock.
  final String? resolvedDateFrom;
  final String? resolvedDateTo;

  bool get hasActiveFilters =>
      period.isActive ||
      accountId != null ||
      categoryId != null ||
      uncategorized ||
      type != null;

  int get activeDimensionCount =>
      (period.isActive ? 1 : 0) +
      (accountId != null ? 1 : 0) +
      (categoryId != null || uncategorized ? 1 : 0) +
      (type != null ? 1 : 0);

  /// Materializes the inclusive date bounds of [period] against [now].
  TransactionListFilter resolve(DateTime now) {
    if (period.isAll) {
      return TransactionListFilter(
        period: period,
        accountId: accountId,
        categoryId: categoryId,
        uncategorized: uncategorized,
        type: type,
      );
    }
    final TransactionDateBounds bounds = period.resolve(now)!;
    return TransactionListFilter(
      period: period,
      accountId: accountId,
      categoryId: categoryId,
      uncategorized: uncategorized,
      type: type,
      resolvedDateFrom: bounds.fromDate,
      resolvedDateTo: bounds.toDate,
    );
  }

  /// Resolves relative periods only when no concrete bounds were supplied.
  TransactionListFilter resolvedForQuery(DateTime now) {
    if (period.isAll || (resolvedDateFrom != null && resolvedDateTo != null)) {
      return this;
    }
    return resolve(now);
  }

  TransactionListFilter withPeriod(TransactionPeriod period) {
    return TransactionListFilter(
      period: period,
      accountId: accountId,
      categoryId: categoryId,
      uncategorized: uncategorized,
      type: type,
    );
  }

  TransactionListFilter withAccount(String? accountId) {
    return TransactionListFilter(
      period: period,
      accountId: accountId,
      categoryId: categoryId,
      uncategorized: uncategorized,
      type: type,
    );
  }

  TransactionListFilter withCategory({
    String? categoryId,
    bool uncategorized = false,
  }) {
    return TransactionListFilter(
      period: period,
      accountId: accountId,
      categoryId: categoryId,
      uncategorized: uncategorized,
      type: type,
    );
  }

  TransactionListFilter withType(TransactionType? type) {
    return TransactionListFilter(
      period: period,
      accountId: accountId,
      categoryId: categoryId,
      uncategorized: uncategorized,
      type: type,
    );
  }

  /// Clears all filter dimensions without touching the search text.
  TransactionListFilter clearFilters() {
    return const TransactionListFilter();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is TransactionListFilter &&
        period == other.period &&
        accountId == other.accountId &&
        categoryId == other.categoryId &&
        uncategorized == other.uncategorized &&
        type == other.type;
  }

  @override
  int get hashCode =>
      Object.hash(period, accountId, categoryId, uncategorized, type);
}
