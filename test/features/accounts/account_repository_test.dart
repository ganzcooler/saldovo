import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/accounts/domain/account_opening.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../helpers/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DriftAccountRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    repo = DriftAccountRepository(db);
  });

  tearDown(() => db.close());

  Account account({
    String id = 'account-1',
    String name = 'Girokonto',
    AccountType type = AccountType.asset,
    int sortOrder = 0,
    String? iban,
  }) {
    return Account(
      id: id,
      name: name,
      type: type,
      icon: AccountIcon.bank,
      sortOrder: sortOrder,
      iban: iban,
    );
  }

  test('computes normalized name_key on insert and rename', () async {
    await repo.insert(account(name: '  Giro   Konto  '));
    Account? loaded = await repo.getById('account-1');
    expect(loaded?.name, '  Giro   Konto  ');

    await repo.update(loaded!.copyWith(name: 'Mu\u0308ller   Konto'));
    loaded = await repo.getById('account-1');
  });

  test('enforces case-insensitive uniqueness through computed keys', () async {
    await repo.insert(account(id: 'a1', name: 'Girokonto'));
    await expectLater(
      repo.insert(account(id: 'a2', name: '  GIROKONTO  ')),
      throwsA(isA<StorageFailure>()),
    );
    await repo.insert(account(id: 'a3', name: 'Sparkonto', sortOrder: 1));
    final Account sparkonto = (await repo.getById('a3'))!;
    await expectLater(
      repo.update(sparkonto.copyWith(name: 'girokonto')),
      throwsA(isA<StorageFailure>()),
    );
    expect((await repo.getById('a3'))?.name, 'Sparkonto');
  });

  test('normalizes and validates IBAN with mod-97 checksum', () async {
    await repo.insert(
      account(id: 'a-iban', name: 'Bank', iban: 'de89 3704 0044 0532 0130 00'),
    );
    expect((await repo.getById('a-iban'))?.iban, 'DE89370400440532013000');
    await expectLater(
      repo.insert(
        account(id: 'a-bad', name: 'Bad', iban: 'DE00370400440532013000'),
      ),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      repo.insert(account(id: 'a-empty', name: '   ')),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('lists accounts and maps read failures to StorageFailure', () async {
    await repo.insert(account(id: 'a1', name: 'B'));
    await repo.insert(account(id: 'a2', name: 'A', sortOrder: 0));
    final List<Account> all = await repo.getAll();
    expect(all.map((Account a) => a.id).toSet(), <String>{'a1', 'a2'});

    await db.close();
    await expectLater(repo.getAll(), throwsA(isA<StorageFailure>()));
  });

  group('createWithOpeningBalance', () {
    test(
      'creates account and opening balance transaction atomically, appending '
      'to the type group',
      () async {
        final DbFixture fx = DbFixture(db);
        await fx.addAccount(name: 'Alt', sortOrder: 0);
        await fx.addAccount(name: 'Alt 2', sortOrder: 1);
        await fx.addAccount(
          name: 'Karte',
          type: AccountType.liability,
          sortOrder: 0,
        );

        final Account created = await repo.createWithOpeningBalance(
          const AccountOpening(
            name: 'Neues Konto',
            type: AccountType.asset,
            icon: AccountIcon.savings,
            iban: 'de89 3704 0044 0532 0130 00',
            openingBalanceCents: 250050,
            openingBalanceDate: '2026-12-10',
          ),
        );
        expect(created.name, 'Neues Konto');
        expect(created.type, AccountType.asset);
        expect(created.icon, AccountIcon.savings);
        expect(created.sortOrder, 2);
        expect(created.iban, 'DE89370400440532013000');

        final List<Transaction> rows = await db
            .select(db.transactions)
            .get()
            .then(
              (List<TransactionRow> rows) => rows
                  .map(
                    (TransactionRow row) => Transaction(
                      id: row.id,
                      type: TransactionType.values.byName(row.type),
                      amountCents: row.amountCents,
                      occurredAt: row.occurredAt,
                      accountId: row.accountId,
                      title: row.title,
                    ),
                  )
                  .toList(),
            );
        expect(rows, hasLength(1));
        expect(rows.single.type, TransactionType.adjustment);
        expect(rows.single.amountCents, 250050);
        expect(rows.single.occurredAt, '2026-12-10T00:00');
        expect(rows.single.title, 'Anfangsbestand');

        final Account liability = await repo.createWithOpeningBalance(
          const AccountOpening(
            name: 'Neue Karte',
            type: AccountType.liability,
            icon: AccountIcon.card,
            openingBalanceCents: -1000,
            openingBalanceDate: '2026-12-01',
          ),
        );
        expect(liability.sortOrder, 1);
        expect(await db.select(db.transactions).get(), hasLength(2));
      },
    );

    test('zero balance creates no transaction and needs no date', () async {
      final Account created = await repo.createWithOpeningBalance(
        const AccountOpening(
          name: 'Bargeld',
          type: AccountType.asset,
          icon: AccountIcon.cash,
          openingBalanceCents: 0,
        ),
      );
      expect(created.sortOrder, 0);
      expect(await db.select(db.transactions).get(), isEmpty);

      await repo.createWithOpeningBalance(
        const AccountOpening(
          name: 'Zweitkonto',
          type: AccountType.asset,
          icon: AccountIcon.bank,
        ),
      );
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    test(
      'rejects blank names, duplicate names and IBANs incl archived',
      () async {
        await repo.insert(
          account(
            id: 'archived',
            name: 'Altes Konto',
            iban: 'DE89370400440532013000',
          ),
        );
        await (db.update(
          db.accounts,
        )..where((Accounts table) => table.id.equals('archived'))).write(
          const AccountsCompanion(
            archivedAt: Value('2026-12-01T10:00:00.000Z'),
          ),
        );

        await expectLater(
          repo.createWithOpeningBalance(
            const AccountOpening(
              name: '   ',
              type: AccountType.asset,
              icon: AccountIcon.bank,
            ),
          ),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure f) => f.field,
              'field',
              'name',
            ),
          ),
        );
        await expectLater(
          repo.createWithOpeningBalance(
            const AccountOpening(
              name: '  ALTES   KONTO  ',
              type: AccountType.asset,
              icon: AccountIcon.bank,
            ),
          ),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure f) => f.field,
              'field',
              'nameDuplicate',
            ),
          ),
        );
        await expectLater(
          repo.createWithOpeningBalance(
            const AccountOpening(
              name: 'Andere Bank',
              type: AccountType.asset,
              icon: AccountIcon.bank,
              iban: 'de89 3704 0044 0532 0130 00',
            ),
          ),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure f) => f.field,
              'field',
              'ibanDuplicate',
            ),
          ),
        );
        await expectLater(
          repo.createWithOpeningBalance(
            const AccountOpening(
              name: 'Kaputte IBAN',
              type: AccountType.asset,
              icon: AccountIcon.bank,
              iban: 'DE00370400440532013000',
            ),
          ),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure f) => f.field,
              'field',
              'iban',
            ),
          ),
        );
        expect(await db.select(db.accounts).get(), hasLength(1));
      },
    );

    test('rejects invalid or future opening dates', () async {
      for (final String? date in <String?>[
        null,
        '2026-02-31',
        '10.12.2026',
        '2999-01-01',
      ]) {
        await expectLater(
          repo.createWithOpeningBalance(
            AccountOpening(
              name: 'Konto $date',
              type: AccountType.asset,
              icon: AccountIcon.bank,
              openingBalanceCents: 1000,
              openingBalanceDate: date,
            ),
          ),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure f) => f.field,
              'field',
              'openingBalanceDate',
            ),
          ),
        );
      }
      expect(await db.select(db.accounts).get(), isEmpty);
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    test('rolls back the account when the opening transaction fails', () async {
      await rawInsert(
        db,
        'CREATE TRIGGER fail_transactions BEFORE INSERT ON transactions '
        "BEGIN SELECT RAISE(ABORT, 'boom'); END",
      );
      await expectLater(
        repo.createWithOpeningBalance(
          const AccountOpening(
            name: 'Girokonto',
            type: AccountType.asset,
            icon: AccountIcon.bank,
            openingBalanceCents: 1000,
            openingBalanceDate: '2026-12-10',
          ),
        ),
        throwsA(isA<StorageFailure>()),
      );
      expect(await db.select(db.accounts).get(), isEmpty);
      expect(await db.select(db.transactions).get(), isEmpty);
    });
  });

  group('currentBalances', () {
    test(
      'computes signed balances for all accounts from active ledger rows only, '
      'including transfers, adjustments and archived accounts',
      () async {
        final DbFixture fx = DbFixture(db);
        final Account asset = await fx.addAccount(
          id: 'asset',
          name: 'Giro',
          sortOrder: 0,
        );
        final Account second = await fx.addAccount(
          id: 'second',
          name: 'Spar',
          sortOrder: 1,
        );
        final Account liability = await fx.addAccount(
          id: 'liability',
          name: 'Karte',
          type: AccountType.liability,
          icon: AccountIcon.card,
          sortOrder: 0,
          archivedAt: DateTime.utc(2026, 1, 1),
        );
        final Account empty = await fx.addAccount(
          id: 'empty',
          name: 'Leer',
          sortOrder: 2,
        );

        await fx.addTransaction(
          accountId: asset.id,
          type: TransactionType.income,
          amountCents: 10000,
        );
        await fx.addTransaction(
          accountId: asset.id,
          type: TransactionType.expense,
          amountCents: 2500,
        );
        await fx.addTransaction(
          accountId: asset.id,
          targetAccountId: second.id,
          type: TransactionType.transfer,
          amountCents: 1500,
        );
        await fx.addTransaction(
          accountId: liability.id,
          type: TransactionType.expense,
          amountCents: 3000,
        );
        await fx.addTransaction(
          accountId: asset.id,
          type: TransactionType.adjustment,
          amountCents: -500,
        );
        await fx.addTransaction(
          accountId: asset.id,
          type: TransactionType.income,
          amountCents: 9999,
          deletedAt: DateTime.utc(2026, 12, 1),
        );

        final Map<String, int> balances = await repo.currentBalances();
        expect(balances['asset'], 10000 - 2500 - 1500 - 500);
        expect(balances['second'], 1500);
        expect(balances['liability'], -3000);
        expect(balances[empty.id] ?? 0, 0);
      },
    );
  });
}
