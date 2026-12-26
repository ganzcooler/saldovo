import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/transactions/domain/capture_rules.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 24, 15, 30);
  const String today = '2026-12-24';

  group('normalization', () {
    test('trims, lowercases, collapses whitespace and strips diacritics', () {
      expect(normalizeCaptureMatchText('  Café   MÜLLER  '), 'cafe muller');
      expect(normalizeCaptureMatchText('Döner'), 'doner');
      expect(normalizeCaptureMatchText('Bäckerei'), 'backerei');
      expect(normalizeCaptureMatchText('Straße'), 'straße');
    });
  });

  group('validation', () {
    Map<CaptureField, CaptureError> validate({
      String amount = '12,50',
      String title = 'Rewe',
      TransactionType type = TransactionType.expense,
      String? accountId = 'a1',
      String? targetAccountId,
      String date = today,
    }) {
      return validateCaptureDraft(
        amountText: amount,
        title: title,
        type: type,
        accountId: accountId,
        targetAccountId: targetAccountId,
        date: date,
        now: now,
      );
    }

    test('rejects empty, zero and unparseable amounts', () {
      expect(validate(amount: ''), contains(CaptureField.amount));
      expect(validate(amount: '0'), contains(CaptureField.amount));
      expect(validate(amount: '0,00'), contains(CaptureField.amount));
      expect(validate(amount: 'kein betrag'), contains(CaptureField.amount));
      expect(validate(amount: '1,234'), contains(CaptureField.amount));
      expect(validate(amount: '-12,50'), contains(CaptureField.amount));
      expect(validate(amount: '12,50'), isNot(contains(CaptureField.amount)));
    });

    test('rejects whitespace-only titles and missing accounts', () {
      expect(
        validate(title: '   ')[CaptureField.title],
        CaptureError.titleRequired,
      );
      expect(
        validate(accountId: null)[CaptureField.account],
        CaptureError.accountRequired,
      );
    });

    test('transfer requires target different from source', () {
      expect(
        validate(
          type: TransactionType.transfer,
          targetAccountId: null,
        )[CaptureField.targetAccount],
        CaptureError.targetRequired,
      );
      expect(
        validate(
          type: TransactionType.transfer,
          accountId: 'a1',
          targetAccountId: 'a1',
        )[CaptureField.targetAccount],
        CaptureError.targetSameAsSource,
      );
      expect(
        validate(
          type: TransactionType.transfer,
          accountId: 'a1',
          targetAccountId: 'a2',
        ),
        isEmpty,
      );
    });

    test('rejects future dates', () {
      expect(
        validate(date: '2026-12-25')[CaptureField.date],
        CaptureError.dateFuture,
      );
      expect(validate(date: '2026-12-24'), isEmpty);
    });

    test('reports issues in validation order amount, title, account, '
        'target, date', () {
      final Map<CaptureField, CaptureError> errors = validate(
        amount: '',
        title: ' ',
        type: TransactionType.transfer,
        accountId: null,
        targetAccountId: null,
        date: '2026-12-25',
      );
      expect(errors.keys.toList(), <CaptureField>[
        CaptureField.amount,
        CaptureField.title,
        CaptureField.account,
        CaptureField.targetAccount,
        CaptureField.date,
      ]);
    });
  });

  group('occurredAt mapping', () {
    test('new booking today uses current minute and past uses T00:00', () {
      expect(
        captureOccurredAt(date: '2026-12-24', now: now),
        '2026-12-24T15:30',
      );
      expect(
        captureOccurredAt(date: '2026-12-20', now: now),
        '2026-12-20T00:00',
      );
    });

    test('editing keeps time on same date and remaps on date change', () {
      expect(
        captureOccurredAt(
          date: '2026-12-10',
          now: now,
          existingOccurredAt: '2026-12-10T08:15',
        ),
        '2026-12-10T08:15',
      );
      expect(
        captureOccurredAt(
          date: '2026-12-24',
          now: now,
          existingOccurredAt: '2026-12-10T08:15',
        ),
        '2026-12-24T15:30',
      );
      expect(
        captureOccurredAt(
          date: '2026-12-20',
          now: now,
          existingOccurredAt: '2026-12-10T08:15',
        ),
        '2026-12-20T00:00',
      );
    });
  });

  group('transfer title', () {
    test('builds automatic title from localized prefix and account names', () {
      expect(
        captureTransferTitle(
          prefix: 'Umbuchung',
          source: 'Girokonto',
          target: 'Tagesgeld',
        ),
        'Umbuchung Girokonto → Tagesgeld',
      );
    });
  });

  group('duplicate heuristic', () {
    Transaction tx({
      String id = 't1',
      TransactionType type = TransactionType.expense,
      String title = 'Rewe',
      int amountCents = 1250,
      String occurredAt = '2026-12-24T10:00',
      String accountId = 'a1',
      DateTime? deletedAt,
    }) {
      return Transaction(
        id: id,
        type: type,
        amountCents: amountCents,
        occurredAt: occurredAt,
        accountId: accountId,
        title: title,
        deletedAt: deletedAt,
      );
    }

    test(
      'matches type, normalized title, amount and date account-independent',
      () {
        final Transaction candidate = tx();
        expect(
          isPotentialDuplicate(
            candidate: candidate,
            existing: <Transaction>[
              tx(
                id: 't2',
                title: '  REWE ',
                occurredAt: '2026-12-24T23:59',
                accountId: 'a2',
              ),
            ],
          ),
          isTrue,
        );
        expect(
          isPotentialDuplicate(
            candidate: candidate,
            existing: <Transaction>[
              tx(
                id: 't2',
                title: 'Rewe',
                occurredAt: '2026-12-23T23:59',
                accountId: 'a2',
              ),
            ],
          ),
          isFalse,
        );
        expect(
          isPotentialDuplicate(
            candidate: candidate,
            existing: <Transaction>[tx(id: 't2', title: 'Rwe')],
          ),
          isFalse,
        );
        expect(
          isPotentialDuplicate(
            candidate: candidate,
            existing: <Transaction>[
              tx(
                id: 't2',
                title: 'Rewe',
                deletedAt: DateTime.utc(2026, 12, 24),
              ),
            ],
          ),
          isFalse,
        );
        expect(
          isPotentialDuplicate(
            candidate: candidate,
            existing: <Transaction>[
              tx(id: 't2', title: 'Rewe', type: TransactionType.income),
            ],
          ),
          isFalse,
        );
      },
    );
  });
}
