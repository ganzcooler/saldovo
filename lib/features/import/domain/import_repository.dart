import '../../transactions/domain/transaction.dart';
import 'import_models.dart';

abstract interface class ImportRepository {
  Future<bool> hasActiveDuplicate({
    required String accountId,
    required String importHash,
    required int occurrence,
  });

  Future<ImportBatch?> getBatch(String id);

  Future<void> commitBatch({
    required ImportBatch batch,
    required List<ImportProblem> problems,
    required List<Transaction> transactions,
  });

  Future<void> undoBatch(String batchId, DateTime undoneAt);
}
