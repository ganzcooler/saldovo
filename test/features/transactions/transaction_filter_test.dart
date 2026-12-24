import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_filter.dart';

void main() {
  group('TransactionPeriod', () {
    final DateTime now = DateTime(2026, 12, 18, 12, 0);

    test('resolves this month and last month to inclusive local bounds', () {
      final TransactionDateBounds? current = const TransactionPeriod.thisMonth()
          .resolve(now);
      expect(current?.fromDate, '2026-12-01');
      expect(current?.toDate, '2026-12-31');

      final TransactionDateBounds? previous =
          const TransactionPeriod.lastMonth().resolve(now);
      expect(previous?.fromDate, '2026-11-01');
      expect(previous?.toDate, '2026-11-30');
    });

    test('resolves year boundaries and full custom months', () {
      final TransactionDateBounds? januaryLast =
          const TransactionPeriod.lastMonth().resolve(DateTime(2026, 1, 5, 9));
      expect(januaryLast?.fromDate, '2025-12-01');
      expect(januaryLast?.toDate, '2025-12-31');

      final TransactionPeriod fullMonth = TransactionPeriod.fullMonth(
        DateTime(2026, 2, 14),
      );
      expect(fullMonth.preset, TransactionPeriodPreset.custom);
      final TransactionDateBounds? february = fullMonth.resolve(now);
      expect(february?.fromDate, '2026-02-01');
      expect(february?.toDate, '2026-02-28');
    });

    test('detects full months, single days and cross-month ranges', () {
      expect(
        TransactionDateBounds(
          from: DateTime(2026, 1, 1),
          to: DateTime(2026, 3, 31),
        ).isFullMonth,
        isFalse,
      );
      final TransactionDateBounds january = TransactionDateBounds.fullMonth(
        DateTime(2026, 1, 15),
      );
      expect(january.isFullMonth, isTrue);
      expect(january.isSingleDay, isFalse);
      final TransactionDateBounds oneDay = TransactionDateBounds(
        from: DateTime(2026, 1, 5),
        to: DateTime(2026, 1, 5),
      );
      expect(oneDay.isSingleDay, isTrue);
      expect(oneDay.isFullMonth, isFalse);
    });

    test('all resolves to no bounds and equality compares dates', () {
      expect(const TransactionPeriod.all().resolve(now), isNull);
      expect(
        TransactionPeriod.custom(
          from: DateTime(2026, 12, 1),
          to: DateTime(2026, 12, 31),
        ),
        TransactionPeriod.fullMonth(DateTime(2026, 12, 1)),
      );
      expect(
        const TransactionPeriod.thisMonth(),
        const TransactionPeriod.thisMonth(),
      );
      expect(
        const TransactionPeriod.thisMonth(),
        isNot(const TransactionPeriod.lastMonth()),
      );
    });
  });

  group('custom range validation', () {
    final DateTime now = DateTime(2026, 12, 18, 12, 0);

    test('accepts inclusive ranges up to today', () {
      expect(
        validateTransactionCustomRange(
          from: DateTime(2026, 12, 18),
          to: DateTime(2026, 12, 18),
          now: now,
        ),
        isNull,
      );
      expect(
        validateTransactionCustomRange(
          from: DateTime(2026, 12, 1),
          to: DateTime(2026, 12, 18),
          now: now,
        ),
        isNull,
      );
    });

    test('rejects reversed and future ranges', () {
      expect(
        validateTransactionCustomRange(
          from: DateTime(2026, 12, 10),
          to: DateTime(2026, 12, 9),
          now: now,
        ),
        TransactionPeriodError.fromAfterTo,
      );
      expect(
        validateTransactionCustomRange(
          from: DateTime(2026, 12, 1),
          to: DateTime(2026, 12, 19),
          now: now,
        ),
        TransactionPeriodError.futureDate,
      );
    });
  });

  group('TransactionListFilter', () {
    test('counts active dimensions with single selection per dimension', () {
      expect(const TransactionListFilter().hasActiveFilters, isFalse);
      expect(const TransactionListFilter().activeDimensionCount, 0);

      const TransactionListFilter filter = TransactionListFilter(
        period: TransactionPeriod.thisMonth(),
        accountId: 'account',
        categoryId: 'category',
        type: TransactionType.expense,
      );
      expect(filter.hasActiveFilters, isTrue);
      expect(filter.activeDimensionCount, 4);
      expect(
        const TransactionListFilter(uncategorized: true).activeDimensionCount,
        1,
      );
    });

    test('resolve produces query bounds without losing the period', () {
      final DateTime now = DateTime(2026, 12, 18, 12, 0);
      final TransactionListFilter filter = const TransactionListFilter(
        period: TransactionPeriod.lastMonth(),
        categoryId: 'category',
      ).resolve(now);
      expect(filter.period, const TransactionPeriod.lastMonth());
      expect(filter.categoryId, 'category');
      expect(filter.resolvedDateFrom, '2026-11-01');
      expect(filter.resolvedDateTo, '2026-11-30');
      expect(filter.activeDimensionCount, 2);
    });

    test('selection helpers replace and clear single dimensions', () {
      const TransactionListFilter base = TransactionListFilter(
        accountId: 'account',
        categoryId: 'category',
      );
      final TransactionListFilter withType = base.withType(
        TransactionType.income,
      );
      expect(withType.accountId, 'account');
      expect(withType.categoryId, 'category');
      expect(withType.type, TransactionType.income);

      final TransactionListFilter withoutCategory = withType.withCategory();
      expect(withoutCategory.categoryId, isNull);
      expect(withoutCategory.uncategorized, isFalse);
      expect(withoutCategory.accountId, 'account');

      final TransactionListFilter withoutAccount = withoutCategory.withAccount(
        null,
      );
      expect(withoutAccount.accountId, isNull);
      expect(withoutAccount.type, TransactionType.income);

      final TransactionListFilter cleared = withType.clearFilters();
      expect(cleared.hasActiveFilters, isFalse);
      expect(cleared.activeDimensionCount, 0);
    });

    test('equality compares selection fields but not derived bounds', () {
      const TransactionListFilter a = TransactionListFilter(
        period: TransactionPeriod.thisMonth(),
        categoryId: 'c',
      );
      final TransactionListFilter b = a.resolve(DateTime(2026, 12, 18));
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(a.withCategory(categoryId: 'other')));
    });
  });
}
