import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/transactions/domain/adjustment_rules.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 24, 15, 30);

  Transaction adjustment({
    int amountCents = -500,
    String occurredAt = '2026-12-10T00:00',
    String title = 'Anfangsbestand',
    String? categoryId,
    String? payee,
  }) {
    return Transaction(
      id: 'adj',
      type: TransactionType.adjustment,
      amountCents: amountCents,
      occurredAt: occurredAt,
      accountId: 'acc',
      title: title,
      categoryId: categoryId,
      payee: payee,
    );
  }

  Matcher validationFailure(String field) {
    return throwsA(
      isA<ValidationFailure>().having(
        (ValidationFailure failure) => failure.field,
        'field',
        field,
      ),
    );
  }

  test('editedAdjustmentOccurredAt keeps opening at 00:00 and maps '
      'reconciliation edits', () {
    expect(
      editedAdjustmentOccurredAt(
        existingOccurredAt: '2026-12-10T08:15',
        title: 'Saldenabgleich',
        date: '2026-12-10',
        now: now,
      ),
      '2026-12-10T08:15',
    );
    expect(
      editedAdjustmentOccurredAt(
        existingOccurredAt: '2026-12-10T08:15',
        title: 'Saldenabgleich',
        date: '2026-12-24',
        now: now,
      ),
      '2026-12-24T15:30',
    );
    expect(
      editedAdjustmentOccurredAt(
        existingOccurredAt: '2026-12-10T08:15',
        title: 'Saldenabgleich',
        date: '2026-12-20',
        now: now,
      ),
      '2026-12-20T23:59',
    );
    expect(
      editedAdjustmentOccurredAt(
        existingOccurredAt: '2026-12-10T00:00',
        title: 'Anfangsbestand',
        date: '2026-12-24',
        now: now,
      ),
      '2026-12-24T00:00',
    );
    expect(
      editedAdjustmentOccurredAt(
        existingOccurredAt: '2026-12-10T00:00',
        title: 'Anfangsbestand',
        date: '2026-12-20',
        now: now,
      ),
      '2026-12-20T00:00',
    );
    expect(
      () => editedAdjustmentOccurredAt(
        existingOccurredAt: '2026-12-10T08:15',
        title: 'Saldenabgleich',
        date: '2026-12-25',
        now: now,
      ),
      validationFailure('occurredAt'),
    );
  });

  test('validateAdjustmentInsert enforces adjustment rules', () {
    validateAdjustmentInsert(
      transaction: adjustment(),
      accountArchived: false,
      now: now,
    );
    expect(
      () => validateAdjustmentInsert(
        transaction: adjustment(),
        accountArchived: true,
        now: now,
      ),
      validationFailure('accountArchived'),
    );
    expect(
      () => validateAdjustmentInsert(
        transaction: adjustment(amountCents: 0),
        accountArchived: false,
        now: now,
      ),
      validationFailure('amount'),
    );
    expect(
      () => validateAdjustmentInsert(
        transaction: adjustment(occurredAt: '2026-12-24T15:31'),
        accountArchived: false,
        now: now,
      ),
      validationFailure('occurredAt'),
    );
    expect(
      () => validateAdjustmentInsert(
        transaction: adjustment(categoryId: 'cat'),
        accountArchived: false,
        now: now,
      ),
      validationFailure('adjustmentFields'),
    );
    expect(
      () => validateAdjustmentInsert(
        transaction: adjustment(payee: 'Shop'),
        accountArchived: false,
        now: now,
      ),
      validationFailure('adjustmentFields'),
    );
    expect(
      () => validateAdjustmentInsert(
        transaction: adjustment().copyWith(targetAccountId: 'other'),
        accountArchived: false,
        now: now,
      ),
      validationFailure('adjustmentFields'),
    );
  });

  test('validateAdjustmentUpdate allows amount/date/note and rejects fixed '
      'fields, zero and archived accounts', () {
    final Transaction existing = adjustment();
    final Transaction edited = existing.copyWith(
      amountCents: 750,
      occurredAt: '2026-12-20T23:59',
      note: 'Korrigiert',
    );
    validateAdjustmentUpdate(
      existing: existing,
      updated: edited,
      accountArchived: false,
      now: now,
    );
    expect(
      () => validateAdjustmentUpdate(
        existing: existing,
        updated: edited,
        accountArchived: true,
        now: now,
      ),
      validationFailure('accountArchived'),
    );
    expect(
      () => validateAdjustmentUpdate(
        existing: existing,
        updated: edited.copyWith(title: 'Saldenabgleich'),
        accountArchived: false,
        now: now,
      ),
      validationFailure('adjustment'),
    );
    expect(
      () => validateAdjustmentUpdate(
        existing: existing,
        updated: edited.copyWith(accountId: 'other'),
        accountArchived: false,
        now: now,
      ),
      validationFailure('adjustment'),
    );
    expect(
      () => validateAdjustmentUpdate(
        existing: existing,
        updated: edited.copyWith(type: TransactionType.expense),
        accountArchived: false,
        now: now,
      ),
      validationFailure('adjustment'),
    );
    expect(
      () => validateAdjustmentUpdate(
        existing: existing,
        updated: edited.copyWith(categoryId: 'cat'),
        accountArchived: false,
        now: now,
      ),
      validationFailure('adjustmentFields'),
    );
    expect(
      () => validateAdjustmentUpdate(
        existing: existing,
        updated: edited.copyWith(amountCents: 0),
        accountArchived: false,
        now: now,
      ),
      validationFailure('amount'),
    );
    expect(
      () => validateAdjustmentUpdate(
        existing: existing,
        updated: edited.copyWith(occurredAt: '2026-12-24T15:31'),
        accountArchived: false,
        now: now,
      ),
      validationFailure('occurredAt'),
    );
    expect(
      () => validateAdjustmentUpdate(
        existing: existing,
        updated: edited.copyWith(deletedAt: DateTime.utc(2026, 12, 24)),
        accountArchived: false,
        now: now,
      ),
      validationFailure('deletedAt'),
    );
  });
}
