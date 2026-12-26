import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/ids/uuid_v7.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';

import '../../helpers/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late DriftTransactionRepository repo;
  late String accountA;
  late String accountB;
  late String category1;
  late String category2;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    repo = DriftTransactionRepository(db);
    accountA = (await fx.addAccount(name: 'A')).id;
    accountB = (await fx.addAccount(name: 'B')).id;
    category1 = (await fx.addCategory(name: 'C1')).id;
    category2 = (await fx.addCategory(name: 'C2')).id;
  });

  tearDown(() => db.close());

  group('keyset list', () {
    test(
      'orders by occurred_at DESC, id DESC and paginates without gaps',
      () async {
        const String idA = '00000000-0000-7000-8000-00000000000a';
        const String idB = '00000000-0000-7000-8000-00000000000b';
        const String idC = '00000000-0000-7000-8000-00000000000c';
        await fx.addTransaction(
          id: idA,
          accountId: accountA,
          title: 'A',
          occurredAt: '2026-12-10T10:00',
        );
        await fx.addTransaction(
          id: idB,
          accountId: accountA,
          title: 'B',
          occurredAt: '2026-12-10T10:00',
        );
        await fx.addTransaction(
          id: idC,
          accountId: accountA,
          title: 'C',
          occurredAt: '2026-12-11T10:00',
        );
        await fx.addTransaction(
          id: 'deleted',
          accountId: accountA,
          title: 'Deleted',
          occurredAt: '2026-12-12T10:00',
          deletedAt: DateTime.utc(2026, 12, 12),
        );

        final List<String> seen = <String>[];
        TransactionCursor? cursor;
        bool hasMore = true;
        int pages = 0;
        while (hasMore) {
          final TransactionPage page = await repo.listPage(
            cursor: cursor,
            limit: 2,
          );
          seen.addAll(page.items.map((Transaction tx) => tx.id));
          hasMore = page.hasMore;
          cursor = page.nextCursor;
          pages++;
          if (pages > 4) {
            fail('pagination did not terminate');
          }
        }
        expect(seen, <String>[idC, idB, idA]);
        expect(pages, 2);
      },
    );

    test('account filter paginates with the same keyset order', () async {
      final List<String> ids = <String>[];
      for (int i = 0; i < 5; i++) {
        final bool asTarget = i.isOdd;
        final String id =
            '00000000-0000-7000-8000-0000000001${i.toString().padLeft(2, '0')}';
        await fx.addTransaction(
          id: id,
          type: asTarget ? TransactionType.transfer : TransactionType.expense,
          accountId: asTarget ? accountB : accountA,
          targetAccountId: asTarget ? accountA : null,
          title: 'A$i',
          occurredAt: '2026-12-1${i}T10:00',
        );
        ids.add(id);
      }
      final List<String> seen = <String>[];
      TransactionCursor? cursor;
      bool hasMore = true;
      while (hasMore) {
        final TransactionPage page = await repo.listPage(
          cursor: cursor,
          limit: 2,
          filter: TransactionListFilter(accountId: accountA),
        );
        seen.addAll(page.items.map((Transaction tx) => tx.id));
        hasMore = page.hasMore;
        cursor = page.nextCursor;
      }
      expect(seen, ids.reversed.toList());
    });

    test('filters by account (source and target), category, uncategorized '
        'and type', () async {
      final String expense = (await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000001',
        accountId: accountA,
        categoryId: category1,
        title: 'Expense',
        occurredAt: '2026-12-10T10:00',
      )).id;
      final String incomeUncategorized = (await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000002',
        type: TransactionType.income,
        accountId: accountA,
        title: 'Income',
        occurredAt: '2026-12-11T10:00',
      )).id;
      final String transfer = (await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000003',
        type: TransactionType.transfer,
        accountId: accountA,
        targetAccountId: accountB,
        title: 'Transfer',
        occurredAt: '2026-12-12T10:00',
      )).id;
      final String adjustment = (await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000004',
        type: TransactionType.adjustment,
        amountCents: 500,
        accountId: accountB,
        title: 'Adjustment',
        occurredAt: '2026-12-13T10:00',
      )).id;

      Future<List<String>> ids(TransactionListFilter filter) async {
        final TransactionPage page = await repo.listPage(filter: filter);
        return page.items.map((Transaction tx) => tx.id).toList();
      }

      expect(await ids(TransactionListFilter(accountId: accountA)), <String>[
        transfer,
        incomeUncategorized,
        expense,
      ]);
      expect(await ids(TransactionListFilter(accountId: accountB)), <String>[
        adjustment,
        transfer,
      ]);
      expect(await ids(TransactionListFilter(categoryId: category1)), <String>[
        expense,
      ]);
      expect(
        await ids(const TransactionListFilter(uncategorized: true)),
        <String>[incomeUncategorized],
      );
      expect(
        await ids(const TransactionListFilter(type: TransactionType.transfer)),
        <String>[transfer],
      );
      expect(
        await ids(
          const TransactionListFilter(
            accountId: '',
            type: TransactionType.expense,
          ),
        ),
        isEmpty,
      );
    });

    test(
      'filters by inclusive custom, this-month and last-month ranges',
      () async {
        Future<List<String>> ids(TransactionListFilter filter) async {
          final TransactionPage page = await repo.listPage(filter: filter);
          return page.items.map((Transaction tx) => tx.id).toList();
        }

        final String november = (await fx.addTransaction(
          id: '00000000-0000-7000-8000-000000000011',
          accountId: accountA,
          categoryId: category1,
          title: 'November',
          occurredAt: '2026-11-30T23:59',
        )).id;
        final String decemberStart = (await fx.addTransaction(
          id: '00000000-0000-7000-8000-000000000012',
          accountId: accountA,
          categoryId: category1,
          title: 'Dezember Start',
          occurredAt: '2026-12-01T00:00',
        )).id;
        final String decemberEnd = (await fx.addTransaction(
          id: '00000000-0000-7000-8000-000000000013',
          accountId: accountA,
          categoryId: category1,
          title: 'Dezember Ende',
          occurredAt: '2026-12-31T23:59',
        )).id;
        final String january = (await fx.addTransaction(
          id: '00000000-0000-7000-8000-000000000014',
          accountId: accountA,
          categoryId: category1,
          title: 'Januar',
          occurredAt: '2027-01-01T00:00',
        )).id;

        final TransactionListFilter december = TransactionListFilter(
          period: TransactionPeriod.fullMonth(DateTime(2026, 12, 18)),
        );
        expect(await ids(december), <String>[decemberEnd, decemberStart]);

        final DateTime now = DateTime(2026, 12, 18, 12);
        expect(
          await ids(
            const TransactionListFilter(period: TransactionPeriod.thisMonth())
                .resolve(now),
          ),
          <String>[decemberEnd, decemberStart],
        );
        expect(
          await ids(
            const TransactionListFilter(period: TransactionPeriod.lastMonth())
                .resolve(now),
          ),
          <String>[november],
        );
        expect(
          await ids(
            TransactionListFilter(
              period: TransactionPeriod.custom(
                from: DateTime(2026, 12, 2),
                to: DateTime(2026, 12, 30),
              ),
              accountId: accountA,
              categoryId: category1,
            ),
          ),
          isEmpty,
        );
        expect(
          await ids(
            TransactionListFilter(
              period: TransactionPeriod.custom(
                from: DateTime(2026, 11, 30),
                to: DateTime(2027, 1, 1),
              ),
              accountId: accountA,
              categoryId: category1,
              type: TransactionType.expense,
            ),
          ),
          <String>[january, decemberEnd, decemberStart, november],
        );
      },
    );

    test('date filter combines with keyset pagination without gaps', () async {
      final List<String> expected = <String>[];
      for (int day = 1; day <= 5; day++) {
        final String id =
            '00000000-0000-7000-8000-0000000002${day.toString().padLeft(2, '0')}';
        await fx.addTransaction(
          id: id,
          accountId: accountA,
          title: 'Tag $day',
          occurredAt: '2026-12-0${day}T10:00',
        );
        expected.add(id);
      }
      final TransactionListFilter filter = TransactionListFilter(
        period: TransactionPeriod.custom(
          from: DateTime(2026, 12, 2),
          to: DateTime(2026, 12, 4),
        ),
      );
      final List<String> seen = <String>[];
      TransactionCursor? cursor;
      bool hasMore = true;
      while (hasMore) {
        final TransactionPage page = await repo.listPage(
          cursor: cursor,
          limit: 2,
          filter: filter,
        );
        seen.addAll(page.items.map((Transaction tx) => tx.id));
        hasMore = page.hasMore;
        cursor = page.nextCursor;
      }
      expect(seen, <String>[expected[3], expected[2], expected[1]]);
    });
  });

  group('running balances', () {
    late String openingA;
    late String expenseA;
    late String incomeA;
    late String transfer;
    late String laterExpense;

    setUp(() async {
      openingA = (await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000101',
        type: TransactionType.adjustment,
        amountCents: 100000,
        accountId: accountA,
        title: 'Anfangsbestand',
        occurredAt: '2026-01-01T00:00',
      )).id;
      await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000102',
        type: TransactionType.adjustment,
        amountCents: 50000,
        accountId: accountB,
        title: 'Anfangsbestand',
        occurredAt: '2026-01-01T00:00',
      );
      expenseA = (await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000103',
        accountId: accountA,
        categoryId: category1,
        amountCents: 20000,
        title: 'Ausgabe',
        occurredAt: '2026-01-02T10:00',
      )).id;
      incomeA = (await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000104',
        type: TransactionType.income,
        accountId: accountA,
        amountCents: 5000,
        title: 'Einnahme',
        occurredAt: '2026-01-03T10:00',
      )).id;
      transfer = (await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000105',
        type: TransactionType.transfer,
        accountId: accountA,
        targetAccountId: accountB,
        amountCents: 10000,
        title: 'Umbuchung',
        occurredAt: '2026-01-04T10:00',
      )).id;
      laterExpense = (await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000106',
        accountId: accountA,
        amountCents: 1000,
        title: 'Später',
        occurredAt: '2026-01-05T10:00',
      )).id;
    });

    test(
      'computes bulk running balances across accounts and transfers',
      () async {
        final List<RunningBalance> balances = await repo.runningBalancesForPage(
          <String>[openingA, expenseA, incomeA, transfer],
        );
        Map<String, int> byKey() => <String, int>{
          for (final RunningBalance b in balances)
            '${b.transactionId}|${b.accountId}': b.balanceCents,
        };
        expect(byKey(), <String, int>{
          '$openingA|$accountA': 100000,
          '$expenseA|$accountA': 80000,
          '$incomeA|$accountA': 85000,
          '$transfer|$accountA': 75000,
          '$transfer|$accountB': 60000,
        });
        // Later transactions do not change the balance shown on earlier rows.
        expect(byKey()['$incomeA|$accountA'], 85000);

        final List<RunningBalance> filtered = await repo.runningBalancesForPage(
          <String>[transfer],
          accountFilter: accountB,
        );
        expect(filtered.length, 1);
        expect(filtered.single.accountId, accountB);
        expect(filtered.single.balanceCents, 60000);
      },
    );

    test('recomputes after soft delete and handles missing ids', () async {
      await repo.softDelete(expenseA, DateTime.utc(2026, 1, 10));
      final List<RunningBalance> balances = await repo.runningBalancesForPage(
        <String>[incomeA, transfer],
      );
      final Map<String, int> byKey = <String, int>{
        for (final RunningBalance b in balances)
          '${b.transactionId}|${b.accountId}': b.balanceCents,
      };
      expect(byKey['$incomeA|$accountA'], 105000);
      expect(byKey['$transfer|$accountA'], 95000);
      expect(byKey['$transfer|$accountB'], 60000);

      expect(await repo.runningBalancesForPage(const <String>[]), isEmpty);
      expect(await repo.runningBalancesForPage(<String>['missing']), isEmpty);
      expect((await repo.getById(laterExpense))!.id, laterExpense);
    });
  });

  group('transaction mutations', () {
    test('insert, update, soft delete and adjustment protection', () async {
      final Transaction created = Transaction(
        id: '00000000-0000-7000-8000-000000000201',
        type: TransactionType.expense,
        amountCents: 1234,
        occurredAt: '2026-12-10T10:00',
        accountId: accountA,
        categoryId: category2,
        title: 'Test',
        payee: 'Shop',
        note: 'Notiz',
      );
      await repo.insert(created);
      expect(await repo.getById(created.id), created);

      final Transaction updated = created.copyWith(
        amountCents: 2345,
        title: 'Geändert',
        categoryId: null,
      );
      await repo.update(updated);
      expect(await repo.getById(created.id), updated);

      await repo.softDelete(created.id, DateTime.utc(2026, 12, 11, 12));
      expect(await repo.getById(created.id), isNull);
      expect(
        () => repo.softDelete('missing', DateTime.utc(2026, 12, 11)),
        throwsA(isA<NotFoundFailure>()),
      );

      final Transaction adjustment = Transaction(
        id: '00000000-0000-7000-8000-000000000202',
        type: TransactionType.adjustment,
        amountCents: -500,
        occurredAt: '2026-12-10T00:00',
        accountId: accountA,
        title: 'Anfangsbestand',
      );
      await repo.insert(adjustment);
      expect(
        () => repo.softDelete(adjustment.id, DateTime.utc(2026, 12, 11)),
        throwsA(isA<ValidationFailure>()),
      );
      expect(await repo.getById(adjustment.id), adjustment);
      await repo.update(
        adjustment.copyWith(amountCents: 700, note: 'Korrigiert'),
      );
      expect((await repo.getById(adjustment.id))?.amountCents, 700);
      await expectLater(
        repo.update(adjustment.copyWith(title: 'Anderer Titel')),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.update(adjustment.copyWith(accountId: accountB)),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.update(adjustment.copyWith(type: TransactionType.expense)),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('adjustment edits enforce zero, future, category/payee and archived '
        'lock rules', () async {
      final DateTime now = DateTime(2026, 12, 24, 15, 30);
      final Transaction adjustment = Transaction(
        id: '00000000-0000-7000-8000-000000000203',
        type: TransactionType.adjustment,
        amountCents: 500,
        occurredAt: '2026-12-10T10:00',
        accountId: accountA,
        title: 'Saldenabgleich',
      );
      await repo.insert(adjustment, now: now);
      await expectLater(
        repo.update(adjustment.copyWith(amountCents: 0), now: now),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.update(
          adjustment.copyWith(occurredAt: '2026-12-24T15:31'),
          now: now,
        ),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.update(adjustment.copyWith(categoryId: category1), now: now),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.update(adjustment.copyWith(payee: 'Shop'), now: now),
        throwsA(isA<ValidationFailure>()),
      );
      await repo.update(
        adjustment.copyWith(
          amountCents: -750,
          occurredAt: '2026-12-20T23:59',
          note: 'Notiz',
        ),
        now: now,
      );
      expect((await repo.getById(adjustment.id))?.amountCents, -750);

      await rawInsert(
        db,
        "UPDATE accounts SET archived_at = '2026-12-24T10:00:00.000Z' "
        "WHERE id = '$accountA'",
      );
      await expectLater(
        repo.update(adjustment.copyWith(amountCents: 100), now: now),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'accountArchived',
          ),
        ),
      );
      await rawInsert(
        db,
        "UPDATE accounts SET archived_at = NULL WHERE id = '$accountA'",
      );
      await repo.update(adjustment.copyWith(amountCents: 100), now: now);
      expect((await repo.getById(adjustment.id))?.amountCents, 100);
    });

    test(
      'rejects new bookings on archived accounts and future dates',
      () async {
        final DateTime now = DateTime(2026, 12, 24, 15, 30);
        final String archived = (await fx.addAccount(
          name: 'Archiv',
          sortOrder: 1,
          archivedAt: DateTime.utc(2026, 1, 1),
        )).id;
        Future<Transaction> booking({
          required String accountId,
          String? targetAccountId,
          TransactionType type = TransactionType.expense,
          int amountCents = 1000,
          String occurredAt = '2026-12-10T10:00',
        }) async {
          return Transaction(
            id: generateUuidV7(),
            type: type,
            amountCents: amountCents,
            occurredAt: occurredAt,
            accountId: accountId,
            targetAccountId: targetAccountId,
            title: 'Buchung',
          );
        }

        await expectLater(
          repo.insert(await booking(accountId: archived), now: now),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure f) => f.field,
              'field',
              'accountArchived',
            ),
          ),
        );
        await expectLater(
          repo.insert(
            await booking(
              accountId: accountA,
              targetAccountId: archived,
              type: TransactionType.transfer,
            ),
            now: now,
          ),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure f) => f.field,
              'field',
              'targetAccountArchived',
            ),
          ),
        );
        await expectLater(
          repo.insert(
            await booking(accountId: accountA, occurredAt: '2026-12-24T15:31'),
            now: now,
          ),
          throwsA(isA<ValidationFailure>()),
        );
        await expectLater(
          repo.insert(
            Transaction(
              id: generateUuidV7(),
              type: TransactionType.adjustment,
              amountCents: 100,
              occurredAt: '2026-12-24T10:00',
              accountId: archived,
              title: 'Anfangsbestand',
            ),
            now: now,
          ),
          throwsA(isA<ValidationFailure>()),
        );
      },
    );

    test(
      'restores a soft-deleted booking and recomputes running balances',
      () async {
        final String account = accountA;
        final String opening = (await fx.addTransaction(
          id: '00000000-0000-7000-8000-000000000301',
          type: TransactionType.adjustment,
          amountCents: 10000,
          accountId: account,
          title: 'Anfangsbestand',
          occurredAt: '2026-12-01T00:00',
        )).id;
        final String deleted = (await fx.addTransaction(
          id: '00000000-0000-7000-8000-000000000302',
          amountCents: 2500,
          accountId: account,
          title: 'Gelöscht',
          occurredAt: '2026-12-02T10:00',
        )).id;
        final String later = (await fx.addTransaction(
          id: '00000000-0000-7000-8000-000000000303',
          amountCents: 1000,
          accountId: account,
          title: 'Danach',
          occurredAt: '2026-12-03T10:00',
        )).id;
        await repo.softDelete(deleted, DateTime.utc(2026, 12, 4));
        expect(await repo.getById(deleted), isNull);
        expect(
          (await repo.listPage()).items.map((Transaction t) => t.id),
          <String>[later, opening],
        );
        expect(
          (await repo.runningBalancesForPage(<String>[later]))
              .single
              .balanceCents,
          9000,
        );

        await repo.restore(deleted);
        expect((await repo.getById(deleted))?.id, deleted);
        expect(
          (await repo.listPage()).items.map((Transaction t) => t.id),
          <String>[later, deleted, opening],
        );
        expect(
          Map<String, int>.fromEntries(
            (await repo.runningBalancesForPage(<String>[deleted, later])).map(
              (RunningBalance b) =>
                  MapEntry<String, int>(b.transactionId, b.balanceCents),
            ),
          ),
          <String, int>{deleted: 7500, later: 6500},
        );
        // Restoring an already active booking is idempotent.
        await repo.restore(deleted);
        await expectLater(
          repo.restore('missing'),
          throwsA(isA<NotFoundFailure>()),
        );
      },
    );

    test('rejects moving a booking to an archived category but keeps an '
        'existing archived category editable', () async {
      final String archivedCategory = (await fx.addCategory(
        name: 'Alt',
        archivedAt: DateTime.utc(2026, 1, 1),
      )).id;
      final DateTime now = DateTime(2026, 12, 24, 15, 30);
      final Transaction activeBooking = await fx.addTransaction(
        id: 'category-active',
        accountId: accountA,
        categoryId: category1,
        amountCents: 1000,
        occurredAt: '2026-12-10T10:00',
        title: 'Offen',
      );
      await expectLater(
        repo.update(
          activeBooking.copyWith(categoryId: archivedCategory),
          now: now,
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'categoryArchived',
          ),
        ),
      );
      final Transaction archivedBooking = await fx.addTransaction(
        id: 'category-archived',
        accountId: accountA,
        categoryId: archivedCategory,
        amountCents: 500,
        occurredAt: '2026-12-09T10:00',
        title: 'Alt',
      );
      await repo.update(
        archivedBooking.copyWith(title: 'Alt geändert'),
        now: now,
      );
      expect((await repo.getById(archivedBooking.id))?.title, 'Alt geändert');
    });

    test('rejects moving bookings onto archived accounts but keeps existing '
        'archived bookings editable', () async {
      final DateTime now = DateTime(2026, 12, 24, 15, 30);
      final String archived = (await fx.addAccount(
        name: 'Archiv',
        sortOrder: 1,
        archivedAt: DateTime.utc(2026, 1, 1),
      )).id;
      final Transaction activeBooking = await fx.addTransaction(
        id: 'active-booking',
        accountId: accountA,
        type: TransactionType.expense,
        amountCents: 1000,
        occurredAt: '2026-12-10T10:00',
        title: 'Offen',
      );
      await expectLater(
        repo.update(activeBooking.copyWith(accountId: archived), now: now),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'accountArchived',
          ),
        ),
      );
      await expectLater(
        repo.update(
          activeBooking.copyWith(
            type: TransactionType.transfer,
            targetAccountId: archived,
          ),
          now: now,
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'targetAccountArchived',
          ),
        ),
      );
      expect((await repo.getById(activeBooking.id))?.accountId, accountA);

      final Transaction archivedBooking = await fx.addTransaction(
        id: 'archived-booking',
        accountId: archived,
        type: TransactionType.expense,
        amountCents: 500,
        occurredAt: '2026-12-09T10:00',
        title: 'Alt',
      );
      await repo.update(archivedBooking.copyWith(note: 'Korrigiert'), now: now);
      expect((await repo.getById(archivedBooking.id))?.note, 'Korrigiert');
    });
  });
}
