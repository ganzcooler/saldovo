import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/transactions/domain/capture_suggestions.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 24, 15, 30);

  CaptureHistoryEntry entry(
    String title, {
    String id = 'id',
    TransactionType type = TransactionType.expense,
    int count = 1,
    String occurredAt = '2026-12-10T10:00',
    String accountId = 'a1',
    String? categoryId = 'c1',
    String? targetAccountId,
  }) {
    return CaptureHistoryEntry(
      transactionId: id,
      type: type,
      title: title,
      occurredAt: occurredAt,
      accountId: accountId,
      categoryId: categoryId,
      targetAccountId: targetAccountId,
      count: count,
    );
  }

  group('suggestion ranking', () {
    test('returns two most frequent plus one recent, deduplicated, max 3', () {
      final List<CaptureSuggestion> result = buildCaptureSuggestions(
        history: <CaptureHistoryEntry>[
          entry('A', count: 10, occurredAt: '2026-12-20T10:00'),
          entry('B', count: 8, occurredAt: '2026-12-02T10:00'),
          entry('C', count: 7, occurredAt: '2026-12-05T10:00'),
          entry('D', count: 5, occurredAt: '2026-12-06T10:00'),
        ],
        currentType: TransactionType.expense,
        now: now,
      );
      expect(result.map((CaptureSuggestion s) => s.title), <String>[
        'A',
        'B',
        'D',
      ]);
    });

    test('is type-biased with current type first and not type-filtered', () {
      final List<CaptureHistoryEntry> history = <CaptureHistoryEntry>[
        entry(
          'Gehalt',
          type: TransactionType.income,
          count: 100,
          occurredAt: '2026-12-23T10:00',
          id: 'income',
        ),
        entry('Rewe', count: 2, occurredAt: '2026-12-01T10:00', id: 'expense'),
      ];
      expect(
        buildCaptureSuggestions(
          history: history,
          currentType: TransactionType.expense,
          now: now,
        ).map((CaptureSuggestion s) => s.title),
        <String>['Rewe', 'Gehalt'],
      );
      expect(
        buildCaptureSuggestions(
          history: history,
          currentType: TransactionType.income,
          now: now,
        ).map((CaptureSuggestion s) => s.title),
        <String>['Gehalt', 'Rewe'],
      );
    });

    test('normalizes matching including diacritics and ranks startsWith '
        'before includes', () {
      final List<CaptureSuggestion> result = buildCaptureSuggestions(
        history: <CaptureHistoryEntry>[
          entry('Zur Bäckerei', count: 20, id: 'includes'),
          entry('Bäckerei Müller', count: 3, id: 'starts'),
          entry('Bäckerei Müller', count: 2, id: 'starts2'),
        ],
        currentType: TransactionType.expense,
        query: '  BACK ',
        now: now,
      );
      expect(result.map((CaptureSuggestion s) => s.title), <String>[
        'Bäckerei Müller',
        'Zur Bäckerei',
      ]);
    });

    test('keeps original spelling and deduplicates normalized variants', () {
      final List<CaptureSuggestion> result = buildCaptureSuggestions(
        history: <CaptureHistoryEntry>[
          entry('REWE', count: 1, occurredAt: '2026-12-01T10:00', id: 'old'),
          entry('Rewe', count: 2, occurredAt: '2026-12-10T10:00', id: 'new'),
        ],
        currentType: TransactionType.expense,
        now: now,
      );
      expect(result, hasLength(1));
      expect(result.single.title, 'Rewe');
      expect(result.single.count, 3);
    });

    test('excludes adjustments and deleted bookings from history', () {
      final List<Transaction> transactions = <Transaction>[
        const Transaction(
          id: '00000000-0000-7000-8000-000000000001',
          type: TransactionType.expense,
          amountCents: 100,
          occurredAt: '2026-12-10T10:00',
          accountId: 'a1',
          categoryId: 'c1',
          title: 'Rewe',
        ),
        Transaction(
          id: '00000000-0000-7000-8000-000000000002',
          type: TransactionType.expense,
          amountCents: 100,
          occurredAt: '2026-12-11T10:00',
          accountId: 'a1',
          title: 'Gelöscht',
          deletedAt: DateTime.utc(2026, 12, 11),
        ),
        const Transaction(
          id: '00000000-0000-7000-8000-000000000003',
          type: TransactionType.adjustment,
          amountCents: 100,
          occurredAt: '2026-12-12T10:00',
          accountId: 'a1',
          title: 'Saldenabgleich',
        ),
      ];
      final List<CaptureHistoryEntry> entries = <CaptureHistoryEntry>[
        for (final Transaction transaction in transactions)
          if (transaction.deletedAt == null &&
              transaction.type != TransactionType.adjustment)
            CaptureHistoryEntry(
              transactionId: transaction.id,
              type: transaction.type,
              title: transaction.title,
              occurredAt: transaction.occurredAt,
              accountId: transaction.accountId,
              categoryId: transaction.categoryId,
              targetAccountId: transaction.targetAccountId,
            ),
      ];
      final List<CaptureSuggestion> result = buildCaptureSuggestions(
        history: entries,
        currentType: TransactionType.expense,
        now: now,
      );
      expect(result.map((CaptureSuggestion s) => s.title), <String>['Rewe']);
    });
  });

  group('last-used defaults', () {
    final List<CaptureHistoryEntry> history = <CaptureHistoryEntry>[
      entry(
        'Rewe',
        type: TransactionType.expense,
        occurredAt: '2026-12-10T10:00',
        accountId: 'A',
        categoryId: 'C1',
        id: 'e1',
      ),
      entry(
        'Miete',
        type: TransactionType.expense,
        occurredAt: '2026-12-12T10:00',
        accountId: 'B',
        categoryId: 'C2',
        id: 'e2',
      ),
      entry(
        'Gehalt',
        type: TransactionType.income,
        occurredAt: '2026-12-11T10:00',
        accountId: 'B',
        categoryId: 'C3',
        id: 'i1',
      ),
      entry(
        'Umbuchung',
        type: TransactionType.transfer,
        occurredAt: '2026-12-09T10:00',
        accountId: 'A',
        categoryId: null,
        targetAccountId: 'B',
        id: 't1',
      ),
    ];

    test('resolves separate defaults per type', () {
      final CaptureDefaults expense = resolveCaptureDefaults(
        history: history,
        type: TransactionType.expense,
        activeAccountIds: <String>['A', 'B'],
        activeCategoryIds: <String>{'C1', 'C2', 'C3'},
      );
      expect(expense.accountId, 'B');
      expect(expense.categoryId, 'C2');
      expect(expense.targetAccountId, isNull);

      final CaptureDefaults income = resolveCaptureDefaults(
        history: history,
        type: TransactionType.income,
        activeAccountIds: <String>['A', 'B'],
        activeCategoryIds: <String>{'C1', 'C2', 'C3'},
      );
      expect(income.accountId, 'B');
      expect(income.categoryId, 'C3');

      final CaptureDefaults transfer = resolveCaptureDefaults(
        history: history,
        type: TransactionType.transfer,
        activeAccountIds: <String>['A', 'B'],
        activeCategoryIds: <String>{'C1', 'C2', 'C3'},
      );
      expect(transfer.accountId, 'A');
      expect(transfer.categoryId, isNull);
      expect(transfer.targetAccountId, 'B');
    });

    test('skips archived accounts and categories', () {
      final CaptureDefaults defaults = resolveCaptureDefaults(
        history: history,
        type: TransactionType.expense,
        activeAccountIds: <String>['A'],
        activeCategoryIds: <String>{'C1'},
      );
      expect(defaults.accountId, 'A');
      expect(defaults.categoryId, 'C1');
    });

    test(
      'falls back to last used active account overall then first active',
      () {
        final CaptureDefaults fallbackOverall = resolveCaptureDefaults(
          history: history,
          type: TransactionType.expense,
          activeAccountIds: <String>['A'],
          activeCategoryIds: <String>{'C1', 'C2'},
        );
        expect(fallbackOverall.accountId, 'A');
        expect(fallbackOverall.categoryId, 'C2');

        final CaptureDefaults firstActive = resolveCaptureDefaults(
          history: const <CaptureHistoryEntry>[],
          type: TransactionType.expense,
          activeAccountIds: <String>['A', 'B'],
          activeCategoryIds: <String>{'C1'},
        );
        expect(firstActive.accountId, 'A');
        expect(firstActive.categoryId, isNull);
      },
    );

    test('falls back transfer target to first other active account', () {
      final CaptureDefaults noHistory = resolveCaptureDefaults(
        history: const <CaptureHistoryEntry>[],
        type: TransactionType.transfer,
        activeAccountIds: <String>['A', 'B'],
        activeCategoryIds: const <String>{},
      );
      expect(noHistory.accountId, 'A');
      expect(noHistory.targetAccountId, 'B');

      final CaptureDefaults onlyOneAccount = resolveCaptureDefaults(
        history: const <CaptureHistoryEntry>[],
        type: TransactionType.transfer,
        activeAccountIds: <String>['A'],
        activeCategoryIds: const <String>{},
      );
      expect(onlyOneAccount.accountId, 'A');
      expect(onlyOneAccount.targetAccountId, isNull);
    });
  });
}
