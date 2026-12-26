import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/capture_suggestions.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../helpers/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late DriftTransactionRepository repo;
  late String accountA;
  late String accountB;
  late String categoryA;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    repo = DriftTransactionRepository(db);
    accountA = (await fx.addAccount(name: 'A', sortOrder: 0)).id;
    accountB = (await fx.addAccount(name: 'B', sortOrder: 1)).id;
    categoryA = (await fx.addCategory(name: 'Lebensmittel')).id;
  });

  tearDown(() => db.close());

  group('capture history', () {
    test('aggregates active non-adjustment bookings by type and title with '
        'latest values', () async {
      await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000001',
        accountId: accountA,
        categoryId: categoryA,
        title: 'Rewe',
        amountCents: 100,
        occurredAt: '2026-12-01T10:00',
      );
      await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000002',
        accountId: accountB,
        categoryId: null,
        title: 'Rewe',
        amountCents: 200,
        occurredAt: '2026-12-05T10:00',
      );
      await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000003',
        accountId: accountA,
        title: 'Rewe',
        type: TransactionType.income,
        amountCents: 300,
        occurredAt: '2026-12-03T10:00',
      );
      await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000004',
        accountId: accountA,
        targetAccountId: accountB,
        title: 'Umbuchung',
        type: TransactionType.transfer,
        amountCents: 400,
        occurredAt: '2026-12-04T10:00',
      );
      await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000005',
        accountId: accountA,
        title: 'Gelöscht',
        amountCents: 500,
        occurredAt: '2026-12-06T10:00',
        deletedAt: DateTime.utc(2026, 12, 6),
      );
      await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000006',
        accountId: accountA,
        title: 'Saldenabgleich',
        type: TransactionType.adjustment,
        amountCents: 600,
        occurredAt: '2026-12-07T10:00',
      );

      final List<CaptureHistoryEntry> history = await repo.captureHistory();
      CaptureHistoryEntry find(TransactionType type, String title) {
        return history.singleWhere(
          (CaptureHistoryEntry e) => e.type == type && e.title == title,
        );
      }

      expect(history, hasLength(3));
      final CaptureHistoryEntry expense = find(TransactionType.expense, 'Rewe');
      expect(expense.count, 2);
      expect(expense.accountId, accountB);
      expect(expense.categoryId, isNull);
      expect(expense.occurredAt, '2026-12-05T10:00');
      expect(expense.transactionId, '00000000-0000-7000-8000-000000000002');

      final CaptureHistoryEntry income = find(TransactionType.income, 'Rewe');
      expect(income.count, 1);
      expect(income.accountId, accountA);

      final CaptureHistoryEntry transfer = find(
        TransactionType.transfer,
        'Umbuchung',
      );
      expect(transfer.targetAccountId, accountB);
      expect(transfer.categoryId, isNull);
    });

    test('changes after soft delete and undo restore', () async {
      final Transaction first = await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000011',
        accountId: accountA,
        categoryId: categoryA,
        title: 'Alt',
        amountCents: 100,
        occurredAt: '2026-12-01T10:00',
      );
      await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000012',
        accountId: accountB,
        title: 'Neu',
        amountCents: 200,
        occurredAt: '2026-12-02T10:00',
      );
      await repo.softDelete(first.id, DateTime.utc(2026, 12, 3));
      List<CaptureHistoryEntry> history = await repo.captureHistory();
      expect(history.map((CaptureHistoryEntry e) => e.title), <String>['Neu']);

      await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000013',
        accountId: accountA,
        title: 'Gerade',
        amountCents: 300,
        occurredAt: '2026-12-03T10:00',
      );
      await repo.softDelete(
        '00000000-0000-7000-8000-000000000013',
        DateTime.utc(2026, 12, 4),
      );
      history = await repo.captureHistory();
      expect(history.map((CaptureHistoryEntry e) => e.title), <String>['Neu']);
    });
  });

  group('potential duplicate', () {
    test('matches same type, normalized title, amount and date '
        'account-independently', () async {
      await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000101',
        accountId: accountA,
        type: TransactionType.expense,
        title: 'Bäckerei',
        amountCents: 480,
        occurredAt: '2026-12-10T08:00',
      );
      expect(
        await repo.hasPotentialDuplicate(
          type: TransactionType.expense,
          title: '  BACKEREI ',
          amountCents: 480,
          occurredAt: '2026-12-10T22:00',
        ),
        isTrue,
      );
      expect(
        await repo.hasPotentialDuplicate(
          type: TransactionType.expense,
          title: 'Bäckerei',
          amountCents: 480,
          occurredAt: '2026-12-11T08:00',
        ),
        isFalse,
      );
      expect(
        await repo.hasPotentialDuplicate(
          type: TransactionType.income,
          title: 'Bäckerei',
          amountCents: 480,
          occurredAt: '2026-12-10T08:00',
        ),
        isFalse,
      );
      expect(
        await repo.hasPotentialDuplicate(
          type: TransactionType.expense,
          title: 'Bäckerei',
          amountCents: 481,
          occurredAt: '2026-12-10T08:00',
        ),
        isFalse,
      );
    });

    test('excludes deleted bookings and excluded id', () async {
      await fx.addTransaction(
        id: '00000000-0000-7000-8000-000000000102',
        accountId: accountA,
        title: 'Rewe',
        amountCents: 100,
        occurredAt: '2026-12-10T08:00',
      );
      expect(
        await repo.hasPotentialDuplicate(
          type: TransactionType.expense,
          title: 'Rewe',
          amountCents: 100,
          occurredAt: '2026-12-10T12:00',
          excludeId: '00000000-0000-7000-8000-000000000102',
        ),
        isFalse,
      );
      await repo.softDelete(
        '00000000-0000-7000-8000-000000000102',
        DateTime.utc(2026, 12, 11),
      );
      expect(
        await repo.hasPotentialDuplicate(
          type: TransactionType.expense,
          title: 'Rewe',
          amountCents: 100,
          occurredAt: '2026-12-10T12:00',
        ),
        isFalse,
      );
    });
  });
}
