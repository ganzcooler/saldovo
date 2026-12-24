import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/fts_query.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';

import '../../helpers/database_fixture.dart';

void main() {
  group('buildFtsMatchQuery', () {
    test('tokenizes Unicode letters and digits into lower-case AND terms', () {
      expect(buildFtsMatchQuery('  Müller   Straße  '), 'müller* AND straße*');
      expect(buildFtsMatchQuery('foo-bar 2'), 'foo* AND bar* AND 2*');
      expect(buildFtsMatchQuery('a1'), 'a1*');
    });

    test('drops FTS operators and punctuation and rejects tiny input', () {
      expect(buildFtsMatchQuery('AND OR NOT'), isNull);
      expect(buildFtsMatchQuery('"Wochen*" OR :'), 'wochen*');
      expect(
        buildFtsMatchQuery('foo AND "bar" OR baz:*'),
        'foo* AND bar* AND baz*',
      );
      expect(buildFtsMatchQuery('a'), isNull);
      expect(buildFtsMatchQuery('!?'), isNull);
      expect(buildFtsMatchQuery('   '), isNull);
      expect(buildFtsMatchQuery(''), isNull);
      expect(buildFtsMatchQuery('a b'), 'a* AND b*');
    });
  });

  group('FTS5 search', () {
    late AppDatabase db;
    late DbFixture fx;
    late DriftTransactionRepository transactions;

    late String account1;
    late String account2;
    late String category;
    late String expenseId;
    late String transferId;
    late String adjustmentId;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.ensureReady();
      fx = DbFixture(db);
      transactions = DriftTransactionRepository(db);
      account1 = (await fx.addAccount(name: 'Girokonto')).id;
      account2 = (await fx.addAccount(name: 'Sparbuch')).id;
      category = (await fx.addCategory(name: 'Lebensmittel')).id;
      expenseId = (await fx.addTransaction(
        accountId: account1,
        categoryId: category,
        title: 'Wocheneinkauf',
        payee: 'Supermarkt Müller',
        note: 'Bio Gemüse',
        occurredAt: '2026-12-10T10:00',
      )).id;
      transferId = (await fx.addTransaction(
        type: TransactionType.transfer,
        accountId: account1,
        targetAccountId: account2,
        title: 'Sparen',
        note: 'Monatsnotiz',
        occurredAt: '2026-12-11T10:00',
      )).id;
      adjustmentId = (await fx.addTransaction(
        type: TransactionType.adjustment,
        amountCents: 5000,
        accountId: account2,
        title: 'Anfangsbestand',
        occurredAt: '2026-12-01T00:00',
      )).id;
    });

    tearDown(() => db.close());

    Future<List<Transaction>> search(String query) async {
      final TransactionPage page = await transactions.listPage(
        search: query,
        limit: 50,
      );
      return page.items;
    }

    test(
      'searches title, payee, note, category, account and target account',
      () async {
        expect((await search('woch')).map((tx) => tx.id), <String>[expenseId]);
        expect((await search('Wocheneinkauf')).map((tx) => tx.id), <String>[
          expenseId,
        ]);
        expect((await search('Supermarkt')).map((tx) => tx.id), <String>[
          expenseId,
        ]);
        expect((await search('Muller')).map((tx) => tx.id), <String>[
          expenseId,
        ]);
        expect((await search('Müller')).map((tx) => tx.id), <String>[
          expenseId,
        ]);
        expect((await search('gemuse')).map((tx) => tx.id), <String>[
          expenseId,
        ]);
        expect((await search('mueller')), isEmpty);
        expect((await search('mittel')), isEmpty);
        expect((await search('Girokonto Müller')).map((tx) => tx.id), <String>[
          expenseId,
        ]);
        expect((await search('Lebensmittel')).map((tx) => tx.id), <String>[
          expenseId,
        ]);
        expect((await search('Girokonto')).map((tx) => tx.id).toSet(), <String>{
          expenseId,
          transferId,
        });
        expect((await search('Sparbuch')).map((tx) => tx.id).toSet(), <String>{
          transferId,
          adjustmentId,
        });
        expect((await search('Monatsnotiz')).map((tx) => tx.id), <String>[
          transferId,
        ]);
      },
    );

    test('searches "Ohne Kategorie" only for expense and income', () async {
      final String uncategorizedExpense = (await fx.addTransaction(
        accountId: account1,
        title: 'Sonstiges',
        occurredAt: '2026-12-12T10:00',
      )).id;
      final String uncategorizedIncome = (await fx.addTransaction(
        type: TransactionType.income,
        accountId: account1,
        title: 'Erstattung',
        occurredAt: '2026-12-13T10:00',
      )).id;
      final Set<String> ids = (await search('ohne kategorie'))
          .map((tx) => tx.id)
          .toSet();
      expect(ids, <String>{uncategorizedExpense, uncategorizedIncome});
      expect(ids, isNot(contains(transferId)));
      expect(ids, isNot(contains(adjustmentId)));
    });

    test(
      'category and account renames update all affected FTS entries',
      () async {
        await rawInsert(
          db,
          'UPDATE categories SET name = ?, name_key = ? WHERE id = ?',
          <Object?>['Haushalt', 'haushalt', category],
        );
        expect(await search('Lebensmittel'), isEmpty);
        expect((await search('Haushalt')).map((tx) => tx.id), <String>[
          expenseId,
        ]);

        await rawInsert(
          db,
          'UPDATE accounts SET name = ?, name_key = ? WHERE id = ?',
          <Object?>['Hauptkonto', 'hauptkonto', account1],
        );
        expect(await search('Girokonto'), isEmpty);
        expect(
          (await search('Hauptkonto')).map((tx) => tx.id).toSet(),
          <String>{expenseId, transferId},
        );

        await rawInsert(
          db,
          'UPDATE accounts SET name = ?, name_key = ? WHERE id = ?',
          <Object?>['Reserve', 'reserve', account2],
        );
        expect(await search('Sparbuch'), isEmpty);
        expect((await search('Reserve')).map((tx) => tx.id).toSet(), <String>{
          transferId,
          adjustmentId,
        });
        await db.checkFtsIntegrity();
      },
    );

    test(
      'transaction updates, soft delete and undelete stay in sync',
      () async {
        final Transaction original = (await transactions.getById(expenseId))!;
        await transactions.update(
          original.copyWith(title: 'Neuer Titel', categoryId: null),
        );
        expect(await search('Wocheneinkauf'), isEmpty);
        expect((await search('Neuer Titel')).map((tx) => tx.id), <String>[
          expenseId,
        ]);
        expect((await search('Lebensmittel')), isEmpty);
        expect((await search('Ohne Kategorie')).map((tx) => tx.id), <String>[
          expenseId,
        ]);

        await transactions.softDelete(expenseId, DateTime.utc(2026, 12, 20));
        expect(await search('Neuer Titel'), isEmpty);
        // Soft delete must not touch the FTS index itself.
        expect((await search('Supermarkt')).isEmpty, isTrue);
        await db.checkFtsIntegrity();

        await rawInsert(
          db,
          'UPDATE transactions SET deleted_at = NULL WHERE id = ?',
          <Object?>[expenseId],
        );
        expect((await search('Neuer Titel')).map((tx) => tx.id), <String>[
          expenseId,
        ]);
      },
    );

    test(
      'hard delete removes FTS entries and rebuild restores the index',
      () async {
        await rawInsert(db, 'DELETE FROM transactions WHERE id = ?', <Object?>[
          transferId,
        ]);
        expect(await search('Monatsnotiz'), isEmpty);
        await db.checkFtsIntegrity();

        await db.customStatement(
          "INSERT INTO transactions_fts(transactions_fts) VALUES('delete-all')",
        );
        expect(await search('Wocheneinkauf'), isEmpty);
        await db.rebuildFts();
        expect((await search('Wocheneinkauf')).map((tx) => tx.id), <String>[
          expenseId,
        ]);
        await db.checkFtsIntegrity();
      },
    );

    test('invalid one-character and operator-only searches fall back to the '
        'unfiltered list', () async {
      final TransactionPage shortInput = await transactions.listPage(
        search: 'a',
      );
      expect(shortInput.items.length, 3);
      final TransactionPage operators = await transactions.listPage(
        search: 'AND OR NOT "?',
      );
      expect(operators.items.length, 3);
    });

    test('combines FTS search with filters and keyset pagination', () async {
      final TransactionPage first = await transactions.listPage(
        search: 'Girokonto',
        limit: 1,
      );
      expect(first.items.map((tx) => tx.id), <String>[transferId]);
      expect(first.hasMore, isTrue);
      final TransactionPage next = await transactions.listPage(
        search: 'Girokonto',
        limit: 1,
        cursor: first.nextCursor,
      );
      expect(next.items.map((tx) => tx.id), <String>[expenseId]);
      expect(next.hasMore, isFalse);

      final TransactionPage typed = await transactions.listPage(
        search: 'Girokonto',
        filter: const TransactionListFilter(type: TransactionType.expense),
      );
      expect(typed.items.map((tx) => tx.id), <String>[expenseId]);

      final TransactionPage accountFiltered = await transactions.listPage(
        search: 'Girokonto',
        filter: TransactionListFilter(accountId: account1),
      );
      expect(accountFiltered.items.map((tx) => tx.id), <String>[
        transferId,
        expenseId,
      ]);
      final TransactionPage targetFiltered = await transactions.listPage(
        search: 'Girokonto',
        filter: TransactionListFilter(accountId: account2),
      );
      expect(targetFiltered.items.map((tx) => tx.id), <String>[transferId]);
    });
  });
}
