import '../../transactions/domain/transaction.dart';
import 'import_models.dart';

abstract interface class ImportRepository {
  Future<bool> hasActiveDuplicate({
    required String accountId,
    required String importHash,
    required int occurrence,
  });

  Future<List<ImportMappingTemplate>> getMappingTemplates();

  Future<List<ImportBatch>> getBatches();

  Future<ImportBatch?> getBatch(String id);

  Future<List<ImportProblem>> getProblems(String importBatchId);

  Future<ImportBatch?> findCommittedBatchByFileHash(String fileSha256);

  Future<int> activeTransactionCountForBatch(String importBatchId);

  /// Active `(hash, occurrence)` slots for [accountId], encoded with
  /// `importSlotKey`.
  Future<Set<String>> activeImportSlots(String accountId);

  /// Latest active category suggestion per normalized payee/title key.
  Future<Map<String, String?>> lastUsedCategoryIdsByKey();

  /// Commits the batch, problems, transactions, optional template update and
  /// optional account IBAN atomically.
  Future<void> commitBatch({
    required ImportBatch batch,
    required List<ImportProblem> problems,
    required List<Transaction> transactions,
    ImportMappingTemplate? mappingTemplate,
    String? accountIban,
    DateTime? now,
    void Function(int processed, int total)? onProgress,
  });

  Future<void> undoBatch(String batchId, DateTime undoneAt);
}
