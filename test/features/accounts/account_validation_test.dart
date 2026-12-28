import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/accounts/domain/account_validation.dart';
import 'package:saldovo/features/start/domain/start_overview.dart';

void main() {
  test('normalizes and validates IBAN shape and mod-97 checksum', () {
    expect(
      normalizeIban(' de89 3704 0044 0532 0130 00 '),
      'DE89370400440532013000',
    );
    expect(normalizeIban('   '), isNull);
    expect(isValidIban('DE89370400440532013000'), isTrue);
    expect(isValidIban('DE00370400440532013000'), isFalse);
  });

  test('normalizeAndValidateAccount rejects blank names and invalid IBANs', () {
    Account account({String name = 'Girokonto', String? iban}) {
      return Account(
        id: 'id',
        name: name,
        type: AccountType.asset,
        icon: AccountIcon.bank,
        sortOrder: 0,
        iban: iban,
      );
    }

    expect(
      () => normalizeAndValidateAccount(account(name: '   ')),
      throwsA(
        isA<ValidationFailure>().having(
          (ValidationFailure failure) => failure.field,
          'field',
          'name',
        ),
      ),
    );
    expect(
      () =>
          normalizeAndValidateAccount(account(iban: 'DE00370400440532013000')),
      throwsA(
        isA<ValidationFailure>().having(
          (ValidationFailure failure) => failure.field,
          'field',
          'iban',
        ),
      ),
    );
    expect(
      normalizeAndValidateAccount(account(iban: 'de89 3704 0044 0532 0130 00'))
          .iban,
      'DE89370400440532013000',
    );
  });

  test('validates opening balance dates without the database', () {
    final DateTime now = DateTime(2026, 12, 24, 15, 30);
    expect(isValidOpeningBalanceDate('2026-12-24', now), isTrue);
    expect(isValidOpeningBalanceDate('2024-02-29', now), isTrue);
    expect(isValidOpeningBalanceDate('2026-02-29', now), isFalse);
    expect(isValidOpeningBalanceDate('2026-12-25', now), isFalse);
    expect(isValidOpeningBalanceDate('24.12.2026', now), isFalse);
  });

  test(
    'buildStartOverview excludes archived accounts from grid but includes them '
    'in net worth',
    () {
      const Account active = Account(
        id: 'a',
        name: 'Giro',
        type: AccountType.asset,
        icon: AccountIcon.bank,
        sortOrder: 0,
      );
      final Account archived = Account(
        id: 'b',
        name: 'Alt',
        type: AccountType.liability,
        icon: AccountIcon.card,
        sortOrder: 0,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      final StartOverview overview = buildStartOverview(
        accounts: <Account>[active, archived],
        balances: const <String, int>{'a': 10000, 'b': -3000},
      );
      expect(overview.activeAccounts, hasLength(1));
      expect(overview.activeAccounts.single.account.id, 'a');
      expect(overview.activeAccounts.single.balanceCents, 10000);
      expect(overview.netWorthCents, 7000);
      expect(overview.hasAccounts, isTrue);

      final StartOverview empty = buildStartOverview(
        accounts: const <Account>[],
        balances: const <String, int>{},
      );
      expect(empty.hasAccounts, isFalse);
      expect(empty.netWorthCents, 0);
      expect(empty.activeAccounts, isEmpty);
    },
  );
}
