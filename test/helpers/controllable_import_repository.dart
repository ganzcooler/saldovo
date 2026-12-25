import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/import/domain/import_models.dart';
import 'package:saldovo/features/import/domain/import_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

class ControllableImportRepository implements ImportRepository {
  ControllableImportRepository(this.inner);

  final ImportRepository inner;
  bool failGetMappingTemplates = false;
  bool failGetBatches = false;
  bool failGetBatch = false;
  bool failGetProblems = false;
  bool failCommit = false;
  bool failUndo = false;
  bool failActiveSlots = false;
  bool failLastUsed = false;

  @override
  Future<bool> hasActiveDuplicate({
    required String accountId,
    required String importHash,
    required int occurrence,
  }) {
    return inner.hasActiveDuplicate(
      accountId: accountId,
      importHash: importHash,
      occurrence: occurrence,
    );
  }

  @override
  Future<List<ImportMappingTemplate>> getMappingTemplates() async {
    if (failGetMappingTemplates) {
      throw const StorageFailure();
    }
    return inner.getMappingTemplates();
  }

  @override
  Future<List<ImportBatch>> getBatches() async {
    if (failGetBatches) {
      throw const StorageFailure();
    }
    return inner.getBatches();
  }

  @override
  Future<ImportBatch?> getBatch(String id) async {
    if (failGetBatch) {
      throw const StorageFailure();
    }
    return inner.getBatch(id);
  }

  @override
  Future<List<ImportProblem>> getProblems(String importBatchId) async {
    if (failGetProblems) {
      throw const StorageFailure();
    }
    return inner.getProblems(importBatchId);
  }

  @override
  Future<ImportBatch?> findCommittedBatchByFileHash(String fileSha256) {
    return inner.findCommittedBatchByFileHash(fileSha256);
  }

  @override
  Future<int> activeTransactionCountForBatch(String importBatchId) {
    return inner.activeTransactionCountForBatch(importBatchId);
  }

  @override
  Future<Set<String>> activeImportSlots(String accountId) async {
    if (failActiveSlots) {
      throw const StorageFailure();
    }
    return inner.activeImportSlots(accountId);
  }

  @override
  Future<Map<String, String?>> lastUsedCategoryIdsByKey() async {
    if (failLastUsed) {
      throw const StorageFailure();
    }
    return inner.lastUsedCategoryIdsByKey();
  }

  @override
  Future<void> commitBatch({
    required ImportBatch batch,
    required List<ImportProblem> problems,
    required List<Transaction> transactions,
    ImportMappingTemplate? mappingTemplate,
    String? accountIban,
    DateTime? now,
    void Function(int processed, int total)? onProgress,
  }) async {
    if (failCommit) {
      throw const StorageFailure();
    }
    await inner.commitBatch(
      batch: batch,
      problems: problems,
      transactions: transactions,
      mappingTemplate: mappingTemplate,
      accountIban: accountIban,
      now: now,
      onProgress: onProgress,
    );
  }

  @override
  Future<void> undoBatch(String batchId, DateTime undoneAt) async {
    if (failUndo) {
      throw const StorageFailure();
    }
    await inner.undoBatch(batchId, undoneAt);
  }
}
