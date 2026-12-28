import 'package:freezed_annotation/freezed_annotation.dart';

part 'import_models.freezed.dart';

enum ImportBatchStatus { committed, undone, failed }

enum ImportProblemSeverity { error, warning, duplicate, skipped }

@freezed
abstract class ImportBatch with _$ImportBatch {
  const factory ImportBatch({
    required String id,
    required String accountId,
    required String fileName,
    required String fileSha256,
    required int fileSize,
    required DateTime importedAt,
    required ImportBatchStatus status,
    required String mappingSnapshot,
    required int rowsTotal,
    required int rowsImported,
    required int rowsDuplicate,
    required int rowsSkipped,
    required int rowsWarning,
    required int rowsError,
    String? dateMin,
    String? dateMax,
    required int sumExpenseCents,
    required int sumIncomeCents,
    DateTime? undoneAt,
  }) = _ImportBatch;
}

@freezed
abstract class ImportProblem with _$ImportProblem {
  const factory ImportProblem({
    required String id,
    required String importBatchId,
    int? rowNumber,
    required ImportProblemSeverity severity,
    required String code,
    required String message,
    String? rawExcerpt,
  }) = _ImportProblem;
}

@freezed
abstract class ImportMappingTemplate with _$ImportMappingTemplate {
  const factory ImportMappingTemplate({
    required String id,
    required String headerSignature,
    required String mappingSnapshot,
    String? fallbackCategoryId,
  }) = _ImportMappingTemplate;
}
