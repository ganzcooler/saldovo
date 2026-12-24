import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/import/data/drift_import_repository.dart';
import 'package:saldovo/features/import/domain/import_models.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../helpers/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late DriftImportRepository repo;
  late DriftTransactionRepository transactionRepo;
  late String accountId;
  late String otherAccountId;

  const String hash =
      '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    transactionRepo = DriftTransactionRepository(db);
    repo = DriftImportRepository(db, transactionRepo);
    accountId = (await fx.addAccount(name: 'Girokonto')).id;
    otherAccountId = (await fx.addAccount(name: 'Zweitkonto')).id;
  });

  tearDown(() => db.close());

  ImportBatch batch({
    String id = 'batch-1',
    String account = '',
    DateTime? undoneAt,
  }) {
    return ImportBatch(
      id: id,
      accountId: account.isEmpty ? accountId : account,
      fileName: 'umsatz.csv',
      fileSha256: hash,
      fileSize: 1024,
      importedAt: DateTime.utc(2026, 12, 1, 12),
      status: undoneAt == null
          ? ImportBatchStatus.committed
          : ImportBatchStatus.undone,
      mappingSnapshot: '{"formatVersion":1}',
      rowsTotal: 1,
      rowsImported: 1,
      rowsDuplicate: 0,
      rowsSkipped: 0,
      rowsWarning: 0,
      rowsError: 0,
      dateMin: '2026-12-01',
      dateMax: '2026-12-01',
      sumExpenseCents: 1000,
      sumIncomeCents: 0,
      undoneAt: undoneAt,
    );
  }

  Transaction imported({
    String id = 'tx-1',
    String account = '',
    int occurrence = 0,
    int amountCents = 1000,
  }) {
    return Transaction(
      id: id,
      type: TransactionType.expense,
      amountCents: amountCents,
      occurredAt: '2026-12-01T00:00',
      accountId: account.isEmpty ? accountId : account,
      title: 'Import',
      importBatchId: 'batch-1',
      importHash: hash,
      importOccurrence: occurrence,
    );
  }

  ImportProblem problem() {
    return const ImportProblem(
      id: 'problem-1',
      importBatchId: 'batch-1',
      rowNumber: 2,
      severity: ImportProblemSeverity.warning,
      code: 'W001',
      message: 'Hinweis',
      rawExcerpt: 'raw',
    );
  }

  test('commits batch, problems and transactions atomically', () async {
    await repo.commitBatch(
      batch: batch(),
      problems: <ImportProblem>[problem()],
      transactions: <Transaction>[
        Transaction(
          id: 'tx-1',
          type: TransactionType.expense,
          amountCents: 1000,
          occurredAt: '2026-12-01T00:00',
          accountId: accountId,
          title: 'Import',
          importBatchId: 'batch-1',
          importHash: hash,
          importOccurrence: 0,
        ),
      ],
    );
    expect((await repo.getBatch('batch-1'))?.fileName, 'umsatz.csv');
    expect((await transactionRepo.getById('tx-1'))?.title, 'Import');
    expect(
      (await db.select(db.importProblems).get()).map((p) => p.id),
      <String>['problem-1'],
    );
  });

  test('failing transaction rolls back batch and problems', () async {
    await expectLater(
      repo.commitBatch(
        batch: batch(id: 'batch-fail'),
        problems: <ImportProblem>[
          const ImportProblem(
            id: 'problem-fail',
            importBatchId: 'batch-fail',
            severity: ImportProblemSeverity.error,
            code: 'E1',
            message: 'Fehler',
          ),
        ],
        transactions: <Transaction>[
          Transaction(
            id: 'tx-fail',
            type: TransactionType.expense,
            amountCents: 0,
            occurredAt: '2026-12-01T00:00',
            accountId: accountId,
            title: 'Bad',
            importBatchId: 'batch-fail',
            importHash: hash,
            importOccurrence: 0,
          ),
        ],
      ),
      throwsA(isA<StorageFailure>()),
    );
    expect(await repo.getBatch('batch-fail'), isNull);
    expect(await db.select(db.importProblems).get(), isEmpty);
    expect(await db.select(db.transactions).get(), isEmpty);
  });

  test(
    'rejects committing a batch into an archived account without partial rows',
    () async {
      await rawInsert(
        db,
        "UPDATE accounts SET archived_at = '2026-12-24T10:00:00.000Z' "
        "WHERE id = '$accountId'",
      );
      await expectLater(
        repo.commitBatch(
          batch: batch(id: 'batch-archived'),
          problems: <ImportProblem>[problem()],
          transactions: <Transaction>[imported()],
        ),
        throwsA(isA<ValidationFailure>()),
      );
      expect(await repo.getBatch('batch-archived'), isNull);
      expect(await db.select(db.importProblems).get(), isEmpty);
      expect(await db.select(db.transactions).get(), isEmpty);
    },
  );

  test(
    'detects active duplicates, undoes a batch and allows re-import',
    () async {
      await repo.commitBatch(
        batch: batch(),
        problems: <ImportProblem>[problem()],
        transactions: <Transaction>[imported()],
      );
      expect(
        await repo.hasActiveDuplicate(
          accountId: accountId,
          importHash: hash,
          occurrence: 0,
        ),
        isTrue,
      );
      expect(
        await repo.hasActiveDuplicate(
          accountId: otherAccountId,
          importHash: hash,
          occurrence: 0,
        ),
        isFalse,
      );
      await expectLater(
        fx.addTransaction(
          id: 'duplicate-active',
          accountId: accountId,
          title: 'Duplicate',
          importBatchId: 'batch-1',
          importHash: hash,
          importOccurrence: 0,
        ),
        throwsA(isA<SqliteException>()),
      );

      final DateTime undoneAt = DateTime.utc(2026, 12, 2, 10);
      await repo.undoBatch('batch-1', undoneAt);
      final ImportBatch? undone = await repo.getBatch('batch-1');
      expect(undone?.status, ImportBatchStatus.undone);
      expect(undone?.undoneAt, undoneAt);
      expect(await transactionRepo.getById('tx-1'), isNull);
      expect(
        await repo.hasActiveDuplicate(
          accountId: accountId,
          importHash: hash,
          occurrence: 0,
        ),
        isFalse,
      );
      // Undo is idempotent.
      await repo.undoBatch('batch-1', DateTime.utc(2026, 12, 3));
      expect((await repo.getBatch('batch-1'))?.undoneAt, undoneAt);

      // Re-import same hash/occurrence after undo is allowed.
      await repo.commitBatch(
        batch: batch(id: 'batch-2'),
        problems: const <ImportProblem>[],
        transactions: <Transaction>[
          Transaction(
            id: 'tx-2',
            type: TransactionType.expense,
            amountCents: 1200,
            occurredAt: '2026-12-01T00:00',
            accountId: accountId,
            title: 'Reimport',
            importBatchId: 'batch-2',
            importHash: hash,
            importOccurrence: 0,
          ),
        ],
      );
      expect(
        await repo.hasActiveDuplicate(
          accountId: accountId,
          importHash: hash,
          occurrence: 0,
        ),
        isTrue,
      );
      await expectLater(
        repo.undoBatch('missing', DateTime.utc(2026, 12, 4)),
        throwsA(isA<NotFoundFailure>()),
      );
      final failedBatch = batch(
        id: 'batch-failed',
        undoneAt: null,
      ).copyWith(status: ImportBatchStatus.failed);
      await fx.addImportBatch(
        id: failedBatch.id,
        accountId: accountId,
        status: ImportBatchStatus.failed,
      );
      await expectLater(
        repo.undoBatch(failedBatch.id, DateTime.utc(2026, 12, 4)),
        throwsA(isA<ValidationFailure>()),
      );
    },
  );
}
