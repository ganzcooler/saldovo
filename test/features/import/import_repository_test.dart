import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/import/data/drift_import_repository.dart';
import 'package:saldovo/features/import/domain/import_hash.dart';
import 'package:saldovo/features/import/domain/import_templates.dart';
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
    String batchId = 'batch-1',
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
      importBatchId: batchId,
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

  test('failing transaction rolls back and records a failed batch', () async {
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
    final ImportBatch? failed = await repo.getBatch('batch-fail');
    expect(failed?.status, ImportBatchStatus.failed);
    expect(failed?.rowsImported, 0);
    expect(failed?.sumExpenseCents, 0);
    expect((await repo.getProblems('batch-fail')).map((p) => p.id), <String>[
      'problem-fail',
    ]);
    expect(await db.select(db.transactions).get(), isEmpty);
  });

  test('lists batches and problems, finds committed duplicate files and counts active rows', () async {
    await repo.commitBatch(
      batch: batch(id: 'batch-1', account: accountId),
      problems: <ImportProblem>[problem()],
      transactions: <Transaction>[imported()],
    );
    await repo.commitBatch(
      batch: batch(id: 'batch-2', account: accountId).copyWith(
        importedAt: DateTime.utc(2026, 12, 2, 12),
        fileSha256: 'b' * 64,
      ),
      problems: const <ImportProblem>[],
      transactions: <Transaction>[
        Transaction(
          id: 'tx-2',
          type: TransactionType.expense,
          amountCents: 2000,
          occurredAt: '2026-12-02T00:00',
          accountId: accountId,
          title: 'Import 2',
          importBatchId: 'batch-2',
          importHash: 'b' * 64,
          importOccurrence: 0,
        ),
      ],
    );
    final List<ImportBatch> batches = await repo.getBatches();
    expect(batches.map((b) => b.id), <String>['batch-2', 'batch-1']);
    expect((await repo.getProblems('batch-1')).single.rowNumber, 2);
    expect((await repo.findCommittedBatchByFileHash(hash))?.id, 'batch-1');
    expect(await repo.findCommittedBatchByFileHash('c' * 64), isNull);
    expect(await repo.activeTransactionCountForBatch('batch-1'), 1);
    expect(await repo.activeImportSlots(accountId), <String>{
      importSlotKey(hash, 0),
      importSlotKey('b' * 64, 0),
    });
    await repo.undoBatch('batch-1', DateTime.utc(2026, 12, 3));
    expect(await repo.findCommittedBatchByFileHash(hash), isNull);
    expect(await repo.activeTransactionCountForBatch('batch-1'), 0);
    expect(await repo.activeImportSlots(accountId), <String>{
      importSlotKey('b' * 64, 0),
    });
  });

  test(
    'suggests last-used categories from active non-deleted bookings',
    () async {
      final String activeCat = (await fx.addCategory(
        id: 'cat-active',
        name: 'Lebensmittel',
      )).id;
      final String archivedCat = (await fx.addCategory(
        id: 'cat-archived',
        name: 'Alt',
        archivedAt: DateTime.utc(2026, 1, 1),
      )).id;
      await fx.addTransaction(
        id: 'old',
        accountId: accountId,
        categoryId: activeCat,
        title: 'Rewe',
        payee: 'REWE GmbH',
        occurredAt: '2026-11-01T10:00',
      );
      await fx.addTransaction(
        id: 'latest',
        accountId: accountId,
        categoryId: activeCat,
        title: 'Kaffee',
        payee: 'Rewe   GmbH!',
        occurredAt: '2026-12-01T10:00',
      );
      await fx.addTransaction(
        id: 'deleted',
        accountId: accountId,
        categoryId: activeCat,
        title: 'Tank',
        payee: 'Aral',
        occurredAt: '2026-12-02T10:00',
        deletedAt: DateTime.utc(2026, 12, 3),
      );
      await fx.addTransaction(
        id: 'archived-cat',
        accountId: accountId,
        categoryId: archivedCat,
        title: 'Alt',
        payee: 'ADAC',
        occurredAt: '2026-12-01T10:00',
      );
      final Map<String, String?> result = await repo.lastUsedCategoryIdsByKey();
      expect(result['rewe gmbh'], activeCat);
      expect(result.containsKey('aral'), isFalse);
      expect(result['adac'], isNull);
    },
  );

  test('reports commit progress in chunks and supports 1000 rows', () async {
    final List<int> progress = <int>[];
    await repo.commitBatch(
      batch: batch(id: 'batch-chunks')
          .copyWith(rowsTotal: 1000, rowsImported: 1000),
      problems: const <ImportProblem>[],
      transactions: <Transaction>[
        for (int i = 0; i < 1000; i++)
          Transaction(
            id: 'tx-$i',
            type: TransactionType.expense,
            amountCents: 100 + i,
            occurredAt: '2026-12-01T00:00',
            accountId: accountId,
            title: 'Import $i',
            importBatchId: 'batch-chunks',
            importHash: hash,
            importOccurrence: i,
          ),
      ],
      onProgress: (int processed, int total) => progress.add(processed),
    );
    expect(progress, <int>[0, 500, 1000]);
    expect((await db.select(db.transactions).get()).length, 1000);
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

  ImportMappingTemplate template({
    required String id,
    required List<String> normalizedHeaders,
    required String snapshot,
    String? fallbackCategoryId,
  }) {
    return ImportMappingTemplate(
      id: id,
      headerSignature: encodeHeaderSignature(normalizedHeaders),
      mappingSnapshot: snapshot,
      fallbackCategoryId: fallbackCategoryId,
    );
  }

  test('commits templates and account IBAN atomically; updates exact signature '
      'and preserves shorter prefix templates', () async {
    const String shortId = 'tpl-short';
    const String fullId = 'tpl-full';
    await repo.commitBatch(
      batch: batch(id: 'batch-short'),
      problems: const <ImportProblem>[],
      transactions: const <Transaction>[],
      mappingTemplate: template(
        id: shortId,
        normalizedHeaders: <String>['datum'],
        snapshot: '{"v":1}',
      ),
    );
    expect((await repo.getMappingTemplates()).map((t) => t.id), <String>[
      shortId,
    ]);

    await repo.commitBatch(
      batch: batch(id: 'batch-full'),
      problems: const <ImportProblem>[],
      transactions: const <Transaction>[],
      mappingTemplate: template(
        id: fullId,
        normalizedHeaders: <String>['datum', 'betrag'],
        snapshot: '{"v":1}',
      ),
      accountIban: 'de89 3704 0044 0532 0130 00',
    );
    List<ImportMappingTemplate> templates = await repo.getMappingTemplates();
    expect(templates.length, 2);
    expect(templates.map((t) => t.id).toSet(), <String>{shortId, fullId});
    AccountRow accountRow = (await db.select(db.accounts).get()).firstWhere(
      (AccountRow row) => row.id == accountId,
    );
    expect(accountRow.iban, 'DE89370400440532013000');

    // Importing again with the full signature updates that template only.
    await repo.commitBatch(
      batch: batch(id: 'batch-full-2'),
      problems: const <ImportProblem>[],
      transactions: const <Transaction>[],
      mappingTemplate: template(
        id: 'tpl-full-new-id',
        normalizedHeaders: <String>['datum', 'betrag'],
        snapshot: '{"v":2}',
      ),
    );
    templates = await repo.getMappingTemplates();
    expect(templates.length, 2);
    final ImportMappingTemplate short = templates.singleWhere(
      (ImportMappingTemplate t) => t.id == shortId,
    );
    expect(short.mappingSnapshot, '{"v":1}');
    final ImportMappingTemplate full = templates.singleWhere(
      (ImportMappingTemplate t) => t.id == fullId,
    );
    expect(full.mappingSnapshot, '{"v":2}');
  });

  test('failed commit rolls back template and account IBAN changes', () async {
    await fx.addImportBatch(id: 'batch-rollback', accountId: accountId);
    await expectLater(
      repo.commitBatch(
        batch: batch(id: 'batch-rollback'),
        problems: const <ImportProblem>[],
        transactions: <Transaction>[imported(batchId: 'batch-rollback')],
        mappingTemplate: template(
          id: 'tpl-rollback',
          normalizedHeaders: <String>['datum'],
          snapshot: '{"v":1}',
        ),
        accountIban: 'DE89370400440532013000',
      ),
      throwsA(isA<StorageFailure>()),
    );
    final AccountRow accountRow = (await db.select(db.accounts).get())
        .firstWhere((AccountRow row) => row.id == accountId);
    expect(accountRow.iban, isNull);
    expect(await repo.getMappingTemplates(), isEmpty);
    expect(await db.select(db.transactions).get(), isEmpty);
  });

  test('rejects invalid, duplicate and conflicting account IBAN without partial commit', () async {
    await fx.addAccount(
      id: 'iban-other',
      name: 'Anderes',
      iban: 'GB82WEST12345698765432',
    );
    await expectLater(
      repo.commitBatch(
        batch: batch(id: 'batch-invalid'),
        problems: const <ImportProblem>[],
        transactions: <Transaction>[imported(batchId: 'batch-invalid')],
        mappingTemplate: template(
          id: 'tpl-invalid',
          normalizedHeaders: <String>['datum'],
          snapshot: '{}',
        ),
        accountIban: 'not-an-iban',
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
      repo.commitBatch(
        batch: batch(id: 'batch-duplicate'),
        problems: const <ImportProblem>[],
        transactions: <Transaction>[imported(batchId: 'batch-duplicate')],
        accountIban: 'GB82WEST12345698765432',
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (ValidationFailure f) => f.field,
          'field',
          'ibanDuplicate',
        ),
      ),
    );
    await rawInsert(
      db,
      "UPDATE accounts SET iban = 'DE89370400440532013000' "
      "WHERE id = '$accountId'",
    );
    await expectLater(
      repo.commitBatch(
        batch: batch(id: 'batch-conflict'),
        problems: const <ImportProblem>[],
        transactions: <Transaction>[imported(batchId: 'batch-conflict')],
        accountIban: 'FR1420041010050500013M02606',
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (ValidationFailure f) => f.field,
          'field',
          'ibanConflict',
        ),
      ),
    );
    expect(await repo.getMappingTemplates(), isEmpty);
    expect(await db.select(db.transactions).get(), isEmpty);
    expect(await repo.getBatch('batch-invalid'), isNull);
    expect(await repo.getBatch('batch-duplicate'), isNull);
    expect(await repo.getBatch('batch-conflict'), isNull);
  });
}
