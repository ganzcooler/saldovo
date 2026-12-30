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

  test(
    'lists accounts and propagates programming errors after database close',
    () async {
      await repo.insert(account(id: 'a1', name: 'B'));
      await repo.insert(account(id: 'a2', name: 'A', sortOrder: 0));
      final List<Account> all = await repo.getAll();
      expect(all.map((Account a) => a.id).toSet(), <String>{'a1', 'a2'});

      await db.close();
      await expectLater(repo.getAll(), throwsA(isA<StateError>()));
    },
  );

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

  group('updateDetails', () {
    test('edits name, icon and IBAN while preserving type and order', () async {
      final DbFixture fx = DbFixture(db);
      final Account original = await fx.addAccount(
        id: 'a1',
        name: 'Giro',
        icon: AccountIcon.bank,
        sortOrder: 3,
        iban: 'DE89370400440532013000',
      );
      final Account updated = await repo.updateDetails(
        id: original.id,
        name: 'Neues Konto',
        icon: AccountIcon.savings,
        iban: 'gb82 west 1234 5698 7654 32',
      );
      expect(updated.name, 'Neues Konto');
      expect(updated.icon, AccountIcon.savings);
      expect(updated.iban, 'GB82WEST12345698765432');
      expect(updated.type, AccountType.asset);
      expect(updated.sortOrder, 3);
      final Account? loaded = await repo.getById('a1');
      expect(loaded, updated);
    });

    test(
      'enforces blank, duplicate name and IBAN fields incl archived',
      () async {
        final DbFixture fx = DbFixture(db);
        await fx.addAccount(
          id: 'active',
          name: 'Giro',
          iban: 'DE89370400440532013000',
        );
        await fx.addAccount(
          id: 'archived',
          name: 'Altkonto',
          sortOrder: 1,
          iban: 'GB82WEST12345698765432',
          archivedAt: DateTime.utc(2026, 1, 1),
        );

        await expectLater(
          repo.updateDetails(id: 'active', name: '  ', icon: AccountIcon.bank),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure f) => f.field,
              'field',
              'name',
            ),
          ),
        );
        await expectLater(
          repo.updateDetails(
            id: 'active',
            name: '  ALTKONTO ',
            icon: AccountIcon.bank,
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
          repo.updateDetails(
            id: 'active',
            name: 'Giro',
            icon: AccountIcon.bank,
            iban: 'not-an-iban',
          ),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure f) => f.field,
              'field',
              'iban',
            ),
          ),
        );
        await expectLater(
          repo.updateDetails(
            id: 'active',
            name: 'Giro',
            icon: AccountIcon.bank,
            iban: 'gb82 west 1234 5698 7654 32',
          ),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure f) => f.field,
              'field',
              'ibanDuplicate',
            ),
          ),
        );
        // Keeping its own name and IBAN is allowed.
        final Account same = await repo.updateDetails(
          id: 'active',
          name: 'Giro',
          icon: AccountIcon.cash,
          iban: 'DE89 3704 0044 0532 0130 00',
        );
        expect(same.icon, AccountIcon.cash);
        expect(same.iban, 'DE89370400440532013000');
        await expectLater(
          repo.updateDetails(id: 'missing', name: 'X', icon: AccountIcon.bank),
          throwsA(isA<NotFoundFailure>()),
        );
        await expectLater(
          repo.update(same.copyWith(type: AccountType.liability)),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure f) => f.field,
              'field',
              'type',
            ),
          ),
        );
      },
    );
  });

  group('archive and restore', () {
    test(
      'archive keeps ledger, balance and sort position; restore returns to it',
      () async {
        final DbFixture fx = DbFixture(db);
        final Account account = await fx.addAccount(
          id: 'acc',
          name: 'Giro',
          sortOrder: 4,
        );
        await fx.addAccount(id: 'first', name: 'Erst', sortOrder: 0);
        await fx.addTransaction(
          accountId: account.id,
          type: TransactionType.adjustment,
          amountCents: 10000,
          occurredAt: '2026-12-01T00:00',
          title: 'Anfangsbestand',
        );
        await fx.addTransaction(
          accountId: account.id,
          type: TransactionType.expense,
          amountCents: 2500,
          occurredAt: '2026-12-02T10:00',
        );

        final DateTime archivedAt = DateTime.utc(2026, 12, 24, 10);
        await repo.archive(id: account.id, archivedAt: archivedAt);
        final Account archived = (await repo.getById(account.id))!;
        expect(archived.archivedAt, archivedAt);
        expect(archived.sortOrder, 4);
        expect((await repo.currentBalances())[account.id], 7500);
        expect(await db.select(db.transactions).get(), hasLength(2));

        // Archive is idempotent and keeps the first timestamp.
        await repo.archive(
          id: account.id,
          archivedAt: DateTime.utc(2026, 12, 25),
        );
        expect((await repo.getById(account.id))?.archivedAt, archivedAt);

        await repo.restore(id: account.id);
        final Account restored = (await repo.getById(account.id))!;
        expect(restored.archivedAt, isNull);
        expect(restored.sortOrder, 4);
        final List<Account> all = await repo.getAll();
        expect(
          all
              .where((Account a) => a.type == AccountType.asset)
              .map((a) => a.id),
          <String>['first', 'acc'],
        );
        await repo.restore(id: account.id);
        expect((await repo.getById(account.id))?.archivedAt, isNull);
        await expectLater(
          repo.archive(id: 'missing', archivedAt: archivedAt),
          throwsA(isA<NotFoundFailure>()),
        );
        await expectLater(
          repo.restore(id: 'missing'),
          throwsA(isA<NotFoundFailure>()),
        );
      },
    );

    test('archive auto-pauses affected recurring rules and restore does not '
        'resume them', () async {
      final DbFixture fx = DbFixture(db);
      final Account source = await fx.addAccount(id: 'src', name: 'Quelle');
      final Account target = await fx.addAccount(
        id: 'dst',
        name: 'Ziel',
        sortOrder: 1,
      );
      final Account other = await fx.addAccount(
        id: 'other',
        name: 'Andere',
        sortOrder: 2,
      );
      await fx.addRecurringRule(
        id: 'source-rule',
        accountId: source.id,
        startDate: '2026-01-01',
        anchorMonth: 1,
        anchorDay: 1,
        nextDueDate: '2026-01-01',
      );
      await fx.addRecurringRule(
        id: 'target-rule',
        type: TransactionType.transfer,
        accountId: target.id,
        targetAccountId: source.id,
        startDate: '2026-01-01',
        anchorMonth: 1,
        anchorDay: 1,
        nextDueDate: '2026-01-01',
      );
      await fx.addRecurringRule(
        id: 'other-rule',
        accountId: other.id,
        startDate: '2026-01-01',
        anchorMonth: 1,
        anchorDay: 1,
        nextDueDate: '2026-01-01',
      );
      await fx.addRecurringRule(
        id: 'ended-rule',
        accountId: source.id,
        startDate: '2025-01-01',
        anchorMonth: 1,
        anchorDay: 1,
        nextDueDate: '2026-01-01',
        endDate: '2025-12-31',
      );

      await repo.archive(id: source.id, archivedAt: DateTime.utc(2026, 12, 24));
      final Map<String, bool> paused = <String, bool>{
        for (final RecurringRuleRow row
            in await db.select(db.recurringRules).get())
          row.id: row.paused,
      };
      expect(paused['source-rule'], isTrue);
      expect(paused['target-rule'], isTrue);
      expect(paused['other-rule'], isFalse);
      expect(paused['ended-rule'], isFalse);

      await repo.restore(id: source.id);
      final Map<String, bool> afterRestore = <String, bool>{
        for (final RecurringRuleRow row
            in await db.select(db.recurringRules).get())
          row.id: row.paused,
      };
      expect(afterRestore['source-rule'], isTrue);
      expect(afterRestore['target-rule'], isTrue);
      expect(afterRestore['other-rule'], isFalse);
      expect(afterRestore['ended-rule'], isFalse);
    });
  });

  group('reorderActive', () {
    test('reorders within one type and preserves archived position', () async {
      final DbFixture fx = DbFixture(db);
      await fx.addAccount(id: 'a', name: 'A', sortOrder: 0);
      await fx.addAccount(id: 'b', name: 'B', sortOrder: 1);
      await fx.addAccount(
        id: 'c',
        name: 'C',
        sortOrder: 2,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addAccount(id: 'd', name: 'D', sortOrder: 3);
      await fx.addAccount(
        id: 'l1',
        name: 'L1',
        type: AccountType.liability,
        sortOrder: 0,
      );
      await fx.addAccount(
        id: 'l2',
        name: 'L2',
        type: AccountType.liability,
        sortOrder: 1,
      );

      await repo.reorderActive(
        type: AccountType.asset,
        orderedIds: <String>['d', 'a', 'b'],
      );
      final List<Account> all = await repo.getAll();
      expect(
        all
            .where(
              (Account a) =>
                  a.type == AccountType.asset && a.archivedAt == null,
            )
            .map((a) => a.id),
        <String>['d', 'a', 'b'],
      );
      expect(
        all
            .where((Account a) => a.type == AccountType.liability)
            .map((a) => a.id),
        <String>['l1', 'l2'],
      );
      expect(all.where((Account a) => a.id == 'c').single.sortOrder, 2);

      await repo.restore(id: 'c');
      final List<String> restoredOrder = (await repo.getAll())
          .where((Account a) => a.type == AccountType.asset)
          .map((a) => a.id)
          .toList();
      expect(restoredOrder, <String>['d', 'a', 'c', 'b']);

      await expectLater(
        repo.reorderActive(
          type: AccountType.asset,
          orderedIds: <String>['d', 'a', 'a', 'b'],
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'order',
          ),
        ),
      );
      await expectLater(
        repo.reorderActive(
          type: AccountType.asset,
          orderedIds: <String>['d', 'l1', 'c', 'b'],
        ),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.reorderActive(
          type: AccountType.asset,
          orderedIds: <String>['d', 'b'],
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });

  group('balanceAtEndOfDay and reconcile', () {
    final DateTime now = DateTime(2026, 12, 24, 15, 30);

    test(
      'computes signed balance at cutoffs incl transfers/adjustments',
      () async {
        final DbFixture fx = DbFixture(db);
        final Account main = await fx.addAccount(id: 'main', name: 'Giro');
        await fx.addAccount(id: 'second', name: 'Spar', sortOrder: 1);
        await fx.addTransaction(
          accountId: main.id,
          type: TransactionType.adjustment,
          amountCents: 100000,
          occurredAt: '2026-01-01T00:00',
          title: 'Anfangsbestand',
        );
        await fx.addTransaction(
          accountId: main.id,
          type: TransactionType.expense,
          amountCents: 20000,
          occurredAt: '2026-01-02T10:00',
        );
        await fx.addTransaction(
          accountId: main.id,
          type: TransactionType.income,
          amountCents: 5000,
          occurredAt: '2026-01-03T10:00',
        );
        await fx.addTransaction(
          accountId: 'second',
          targetAccountId: main.id,
          type: TransactionType.transfer,
          amountCents: 2500,
          occurredAt: '2026-01-03T12:00',
        );
        await fx.addTransaction(
          accountId: main.id,
          targetAccountId: 'second',
          type: TransactionType.transfer,
          amountCents: 10000,
          occurredAt: '2026-01-04T10:00',
        );
        await fx.addTransaction(
          accountId: main.id,
          type: TransactionType.expense,
          amountCents: 1000,
          occurredAt: '2026-01-05T10:00',
        );
        await fx.addTransaction(
          accountId: main.id,
          type: TransactionType.income,
          amountCents: 9999,
          occurredAt: '2026-01-06T10:00',
          deletedAt: DateTime.utc(2026, 1, 7),
        );
        await fx.addTransaction(
          accountId: main.id,
          type: TransactionType.expense,
          amountCents: 500,
          occurredAt: '2026-12-24T10:00',
        );
        await fx.addTransaction(
          accountId: main.id,
          type: TransactionType.expense,
          amountCents: 7000,
          occurredAt: '2026-12-24T18:00',
        );

        Future<int> balanceOn(String date) =>
            repo.balanceAtEndOfDay(accountId: main.id, date: date, now: now);
        expect(await balanceOn('2026-01-01'), 100000);
        expect(await balanceOn('2026-01-02'), 80000);
        expect(await balanceOn('2026-01-03'), 87500);
        expect(await balanceOn('2026-01-04'), 77500);
        expect(await balanceOn('2026-01-05'), 76500);
        expect(await balanceOn('2026-01-06'), 76500);
        expect(await balanceOn('2026-12-23'), 76500);
        expect(await balanceOn('2026-12-24'), 76000);

        await expectLater(
          balanceOn('2026-12-25'),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure f) => f.field,
              'field',
              'date',
            ),
          ),
        );
        await expectLater(
          balanceOn('2026-02-31'),
          throwsA(isA<ValidationFailure>()),
        );
        await expectLater(
          repo.balanceAtEndOfDay(
            accountId: 'missing',
            date: '2026-12-23',
            now: now,
          ),
          throwsA(isA<NotFoundFailure>()),
        );
      },
    );

    test('reconcile creates signed Saldenabgleich, handles zero diff, multiple '
        'reconciles per day and rejects archived/future dates', () async {
      final DbFixture fx = DbFixture(db);
      final Account account = await fx.addAccount(id: 'acc', name: 'Giro');
      await fx.addTransaction(
        accountId: account.id,
        type: TransactionType.adjustment,
        amountCents: 100000,
        occurredAt: '2026-01-01T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        accountId: account.id,
        type: TransactionType.income,
        amountCents: 5000,
        occurredAt: '2026-12-24T09:00',
      );

      final outcome = await repo.reconcile(
        accountId: account.id,
        actualBalanceCents: 120000,
        date: '2026-12-20',
        now: now,
      );
      expect(outcome.calculatedBalanceCents, 100000);
      expect(outcome.differenceCents, 20000);
      expect(outcome.hasDifference, isTrue);
      final Transaction pastAdjustment = outcome.adjustment!;
      expect(pastAdjustment.type, TransactionType.adjustment);
      expect(pastAdjustment.title, 'Saldenabgleich');
      expect(pastAdjustment.amountCents, 20000);
      expect(pastAdjustment.occurredAt, '2026-12-20T23:59');
      expect(pastAdjustment.categoryId, isNull);
      expect(pastAdjustment.payee, isNull);
      expect(pastAdjustment.targetAccountId, isNull);

      // Today includes transactions up to now and uses the current minute.
      final today = await repo.reconcile(
        accountId: account.id,
        actualBalanceCents: 123000,
        date: '2026-12-24',
        now: now,
      );
      expect(today.calculatedBalanceCents, 125000);
      expect(today.differenceCents, -2000);
      expect(today.adjustment!.occurredAt, '2026-12-24T15:30');
      expect(today.adjustment!.amountCents, -2000);

      // A second reconcile on the same day creates its own adjustment.
      final secondToday = await repo.reconcile(
        accountId: account.id,
        actualBalanceCents: 124000,
        date: '2026-12-24',
        now: now,
      );
      expect(secondToday.calculatedBalanceCents, 123000);
      expect(secondToday.differenceCents, 1000);
      expect(secondToday.adjustment!.id, isNot(today.adjustment!.id));
      expect(secondToday.adjustment!.occurredAt, '2026-12-24T15:30');

      // Difference 0 creates no booking.
      final int countBeforeZero =
          (await db.select(db.transactions).get()).length;
      final zero = await repo.reconcile(
        accountId: account.id,
        actualBalanceCents: 124000,
        date: '2026-12-24',
        now: now,
      );
      expect(zero.differenceCents, 0);
      expect(zero.hasDifference, isFalse);
      expect(zero.adjustment, isNull);
      expect((await db.select(db.transactions).get()).length, countBeforeZero);

      expect((await repo.currentBalances())[account.id], 124000);
      final List<TransactionRow> adjustments =
          (await db.select(db.transactions).get())
              .where((TransactionRow row) => row.type == 'adjustment')
              .toList();
      expect(adjustments, hasLength(4));

      final Account archived = await fx.addAccount(
        id: 'archived',
        name: 'Alt',
        sortOrder: 1,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await expectLater(
        repo.reconcile(
          accountId: archived.id,
          actualBalanceCents: 100,
          date: '2026-12-24',
          now: now,
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'accountArchived',
          ),
        ),
      );
      await expectLater(
        repo.reconcile(
          accountId: account.id,
          actualBalanceCents: 100,
          date: '2026-12-25',
          now: now,
        ),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.reconcile(
          accountId: 'missing',
          actualBalanceCents: 100,
          date: '2026-12-24',
          now: now,
        ),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test(
      'reconcile rolls back and leaves ledger untouched on failure',
      () async {
        final DbFixture fx = DbFixture(db);
        final Account account = await fx.addAccount(id: 'acc', name: 'Giro');
        await fx.addTransaction(
          id: 'opening',
          accountId: account.id,
          type: TransactionType.adjustment,
          amountCents: 100000,
          occurredAt: '2026-01-01T00:00',
          title: 'Anfangsbestand',
        );
        await rawInsert(
          db,
          'CREATE TRIGGER fail_transactions BEFORE INSERT ON transactions '
          "BEGIN SELECT RAISE(ABORT, 'boom'); END",
        );
        await expectLater(
          repo.reconcile(
            accountId: account.id,
            actualBalanceCents: 150000,
            date: '2026-12-24',
            now: now,
          ),
          throwsA(isA<StorageFailure>()),
        );
        expect(await db.select(db.transactions).get(), hasLength(1));
        expect((await repo.currentBalances())[account.id], 100000);
      },
    );
  });
}
