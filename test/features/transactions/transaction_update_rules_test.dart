import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_update_rules.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 24, 15, 30);

  Transaction expense({String title = 'Einkauf', int amountCents = 1000}) {
    return Transaction(
      id: 'tx',
      type: TransactionType.expense,
      amountCents: amountCents,
      occurredAt: '2026-12-10T10:00',
      accountId: 'a',
      title: title,
    );
  }

  void expectField(
    Transaction updated, {
    required String field,
    bool accountArchived = false,
    bool targetAccountArchived = false,
    bool categoryArchived = false,
  }) {
    expect(
      () => validateNormalTransactionUpdate(
        existing: expense(),
        updated: updated,
        now: now,
        accountArchived: accountArchived,
        targetAccountArchived: targetAccountArchived,
        categoryArchived: categoryArchived,
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (ValidationFailure failure) => failure.field,
          'field',
          field,
        ),
      ),
    );
  }

  test('rejects blank title, non-positive amount, future date and adjustment '
      'types', () {
    expectField(expense(title: '   '), field: 'title');
    expectField(expense(amountCents: 0), field: 'amount');
    expectField(
      expense().copyWith(occurredAt: '2026-12-24T15:31'),
      field: 'occurredAt',
    );
    expectField(
      expense().copyWith(type: TransactionType.adjustment),
      field: 'type',
    );
  });

  test('enforces transfer target/fields and rejects newly archived '
      'references', () {
    expectField(
      const Transaction(
        id: 'tx',
        type: TransactionType.transfer,
        amountCents: 1000,
        occurredAt: '2026-12-10T10:00',
        accountId: 'a',
        title: 'Umbuchung',
      ),
      field: 'targetAccount',
    );
    expectField(
      const Transaction(
        id: 'tx',
        type: TransactionType.transfer,
        amountCents: 1000,
        occurredAt: '2026-12-10T10:00',
        accountId: 'a',
        targetAccountId: 'a',
        title: 'Umbuchung',
      ),
      field: 'targetAccount',
    );
    expectField(
      const Transaction(
        id: 'tx',
        type: TransactionType.transfer,
        amountCents: 1000,
        occurredAt: '2026-12-10T10:00',
        accountId: 'a',
        targetAccountId: 'b',
        categoryId: 'c',
        title: 'Umbuchung',
      ),
      field: 'transferFields',
    );
    expectField(expense(), field: 'accountArchived', accountArchived: true);
    expectField(
      expense(),
      field: 'targetAccountArchived',
      targetAccountArchived: true,
    );
    expectField(expense(), field: 'categoryArchived', categoryArchived: true);
  });

  test('accepts valid edits including signed category/payee fields', () {
    expect(
      () => validateNormalTransactionUpdate(
        existing: expense(),
        updated: expense(
          title: 'Geändert',
          amountCents: 2500,
        ).copyWith(occurredAt: '2026-12-24T15:30', payee: 'Shop'),
        now: now,
        accountArchived: false,
        targetAccountArchived: false,
        categoryArchived: false,
      ),
      returnsNormally,
    );
  });
}
