import '../../../core/time/wall_clock.dart';
import 'transaction.dart';

enum TransactionPeriodPreset { all, thisMonth, lastMonth, custom }

/// Inclusive local calendar bounds (`YYYY-MM-DD`) for a transaction query.
final class TransactionDateBounds {
  const TransactionDateBounds({required this.from, required this.to});

  factory TransactionDateBounds.fullMonth(DateTime month) {
    final DateTime local = WallClock.dateOnly(month);
    return TransactionDateBounds(
      from: DateTime(local.year, local.month, 1),
      to: DateTime(local.year, local.month + 1, 0),
    );
  }

  final DateTime from;
  final DateTime to;

  String get fromDate => WallClock.formatDate(from);
  String get toDate => WallClock.formatDate(to);

  bool get isSingleDay => _sameDate(from, to);

  bool get isFullMonth {
    final DateTime lastDay = DateTime(from.year, from.month + 1, 0);
    return from.day == 1 && _sameMonth(from, to) && to.day == lastDay.day;
  }

  @override
  bool operator ==(Object other) {
    return other is TransactionDateBounds &&
        _sameDate(from, other.from) &&
        _sameDate(to, other.to);
  }

  @override
  int get hashCode =>
      Object.hash(from.year, from.month, from.day, to.year, to.month, to.day);
}

bool _sameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool _sameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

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

  final TransactionPeriodPreset preset;
  final DateTime? from;
  final DateTime? to;

  bool get isAll => preset == TransactionPeriodPreset.all;

  bool get isActive => !isAll;

  /// The full calendar month containing [month], as a custom range.
  factory TransactionPeriod.fullMonth(DateTime month) {
    final TransactionDateBounds bounds = TransactionDateBounds.fullMonth(month);
    return TransactionPeriod.custom(from: bounds.from, to: bounds.to);
  }

  /// Resolves this period against the local clock [now].
  TransactionDateBounds? resolve(DateTime now) {
    final DateTime today = WallClock.dateOnly(now);
    switch (preset) {
      case TransactionPeriodPreset.all:
        return null;
      case TransactionPeriodPreset.thisMonth:
        return TransactionDateBounds.fullMonth(today);
      case TransactionPeriodPreset.lastMonth:
        return TransactionDateBounds.fullMonth(
          DateTime(today.year, today.month - 1, 1),
        );
      case TransactionPeriodPreset.custom:
        return TransactionDateBounds(
          from: WallClock.dateOnly(from!),
          to: WallClock.dateOnly(to!),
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
        _sameNullableDate(from, other.from) &&
        _sameNullableDate(to, other.to);
  }

  @override
  int get hashCode =>
      Object.hash(preset, _nullableDateHash(from), _nullableDateHash(to));

  static bool _sameNullableDate(DateTime? a, DateTime? b) {
    if (a == null || b == null) {
      return a == b;
    }
    return _sameDate(a, b);
  }

  static int? _nullableDateHash(DateTime? value) {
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
  final DateTime today = WallClock.dateOnly(now);
  final DateTime fromDate = WallClock.dateOnly(from);
  final DateTime toDate = WallClock.dateOnly(to);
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
    this.resolvedBounds,
  });

  static const Object _unset = Object();

  final TransactionPeriod period;
  final String? accountId;
  final String? categoryId;
  final bool uncategorized;
  final TransactionType? type;

  /// Inclusive query bounds derived from [period] against a clock.
  final TransactionDateBounds? resolvedBounds;

  String? get resolvedDateFrom => resolvedBounds?.fromDate;

  String? get resolvedDateTo => resolvedBounds?.toDate;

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
      return _copy();
    }
    return TransactionListFilter(
      period: period,
      accountId: accountId,
      categoryId: categoryId,
      uncategorized: uncategorized,
      type: type,
      resolvedBounds: period.resolve(now),
    );
  }

  /// Resolves relative periods only when no concrete bounds were supplied.
  TransactionListFilter resolvedForQuery(DateTime now) {
    if (period.isAll || resolvedBounds != null) {
      return this;
    }
    return resolve(now);
  }

  TransactionListFilter withPeriod(TransactionPeriod period) =>
      _copy(period: period);

  TransactionListFilter withAccount(String? accountId) =>
      _copy(accountId: accountId);

  TransactionListFilter withCategory({
    String? categoryId,
    bool uncategorized = false,
  }) => _copy(categoryId: categoryId, uncategorized: uncategorized);

  TransactionListFilter withType(TransactionType? type) => _copy(type: type);

  /// Clears all filter dimensions without touching the search text.
  TransactionListFilter clearFilters() => const TransactionListFilter();

  TransactionListFilter _copy({
    TransactionPeriod? period,
    Object? accountId = _unset,
    Object? categoryId = _unset,
    bool? uncategorized,
    Object? type = _unset,
  }) {
    return TransactionListFilter(
      period: period ?? this.period,
      accountId: identical(accountId, _unset)
          ? this.accountId
          : accountId as String?,
      categoryId: identical(categoryId, _unset)
          ? this.categoryId
          : categoryId as String?,
      uncategorized: uncategorized ?? this.uncategorized,
      type: identical(type, _unset) ? this.type : type as TransactionType?,
    );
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
