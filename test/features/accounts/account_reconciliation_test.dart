import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/accounts/domain/account_reconciliation.dart';
import 'package:saldovo/features/accounts/domain/account_form_validation.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 24, 15, 30);

  test('reconciliationCutoff uses now today and 23:59 for past days', () {
    expect(
      reconciliationCutoff(date: '2026-12-24', now: now),
      '2026-12-24T15:30',
    );
    expect(
      reconciliationCutoff(date: '2026-12-23', now: now),
      '2026-12-23T23:59',
    );
    for (final String invalid in <String>[
      '2026-12-25',
      '2026-02-31',
      '24.12.2026',
    ]) {
      expect(
        () => reconciliationCutoff(date: invalid, now: now),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'date',
          ),
        ),
      );
    }
  });

  test(
    'buildReconciliationAdjustment computes signed difference and title',
    () {
      expect(
        buildReconciliationAdjustment(
          id: 'a',
          accountId: 'acc',
          actualBalanceCents: 100000,
          calculatedBalanceCents: 100000,
          date: '2026-12-24',
          now: now,
        ),
        isNull,
      );
      final Transaction? today = buildReconciliationAdjustment(
        id: 'a',
        accountId: 'acc',
        actualBalanceCents: 100000,
        calculatedBalanceCents: 90000,
        date: '2026-12-24',
        now: now,
      );
      expect(today, isNotNull);
      expect(today!.type, TransactionType.adjustment);
      expect(today.title, 'Saldenabgleich');
      expect(today.amountCents, 10000);
      expect(today.occurredAt, '2026-12-24T15:30');
      expect(today.accountId, 'acc');
      expect(today.categoryId, isNull);
      expect(today.payee, isNull);

      final Transaction? past = buildReconciliationAdjustment(
        id: 'b',
        accountId: 'acc',
        actualBalanceCents: 50000,
        calculatedBalanceCents: 70000,
        date: '2026-12-20',
        now: now,
      );
      expect(past!.amountCents, -20000);
      expect(past.occurredAt, '2026-12-20T23:59');
    },
  );

  test('formatAccountAmountInput renders editable absolute cents', () {
    expect(formatAccountAmountInput(123456), '1234,56');
    expect(formatAccountAmountInput(-500), '5,00');
    expect(formatAccountAmountInput(0), '0,00');
  });
}
