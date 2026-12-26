import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/time/wall_clock.dart';
import '../../domain/import_models.dart';

ImportBatchStatus _batchStatus(String value) {
  return switch (value) {
    'committed' => ImportBatchStatus.committed,
    'undone' => ImportBatchStatus.undone,
    'failed' => ImportBatchStatus.failed,
    _ => throw const StorageFailure(kind: StorageFailureKind.corrupt),
  };
}

ImportProblemSeverity _problemSeverity(String value) {
  return switch (value) {
    'error' => ImportProblemSeverity.error,
    'warning' => ImportProblemSeverity.warning,
    'duplicate' => ImportProblemSeverity.duplicate,
    'skipped' => ImportProblemSeverity.skipped,
    _ => throw const StorageFailure(kind: StorageFailureKind.corrupt),
  };
}

extension ImportBatchRowMapper on ImportBatchRow {
  ImportBatch toDomain() {
    return ImportBatch(
      id: id,
      accountId: accountId,
      fileName: fileName,
      fileSha256: fileSha256,
      fileSize: fileSize,
      importedAt: WallClock.parseUtc(importedAt),
      status: _batchStatus(status),
      mappingSnapshot: mappingSnapshot,
      rowsTotal: rowsTotal,
      rowsImported: rowsImported,
      rowsDuplicate: rowsDuplicate,
      rowsSkipped: rowsSkipped,
      rowsWarning: rowsWarning,
      rowsError: rowsError,
      dateMin: dateMin,
      dateMax: dateMax,
      sumExpenseCents: sumExpenseCents,
      sumIncomeCents: sumIncomeCents,
      undoneAt: undoneAt == null ? null : WallClock.parseUtc(undoneAt!),
    );
  }
}

extension ImportBatchDomainMapper on ImportBatch {
  ImportBatchesCompanion toCompanion() {
    return ImportBatchesCompanion(
      id: Value(id),
      accountId: Value(accountId),
      fileName: Value(fileName),
      fileSha256: Value(fileSha256),
      fileSize: Value(fileSize),
      importedAt: Value(WallClock.formatUtc(importedAt)),
      status: Value(status.name),
      mappingSnapshot: Value(mappingSnapshot),
      rowsTotal: Value(rowsTotal),
      rowsImported: Value(rowsImported),
      rowsDuplicate: Value(rowsDuplicate),
      rowsSkipped: Value(rowsSkipped),
      rowsWarning: Value(rowsWarning),
      rowsError: Value(rowsError),
      dateMin: Value(dateMin),
      dateMax: Value(dateMax),
      sumExpenseCents: Value(sumExpenseCents),
      sumIncomeCents: Value(sumIncomeCents),
      undoneAt: Value(undoneAt == null ? null : WallClock.formatUtc(undoneAt!)),
    );
  }
}

extension ImportProblemRowMapper on ImportProblemRow {
  ImportProblem toDomain() {
    return ImportProblem(
      id: id,
      importBatchId: importBatchId,
      rowNumber: rowNumber,
      severity: _problemSeverity(severity),
      code: code,
      message: message,
      rawExcerpt: rawExcerpt,
    );
  }
}

extension ImportProblemDomainMapper on ImportProblem {
  ImportProblemsCompanion toCompanion() {
    return ImportProblemsCompanion(
      id: Value(id),
      importBatchId: Value(importBatchId),
      rowNumber: Value(rowNumber),
      severity: Value(severity.name),
      code: Value(code),
      message: Value(message),
      rawExcerpt: Value(rawExcerpt),
    );
  }
}

extension ImportMappingTemplateRowMapper on ImportMappingTemplateRow {
  ImportMappingTemplate toDomain() {
    return ImportMappingTemplate(
      id: id,
      headerSignature: headerSignature,
      mappingSnapshot: mappingSnapshot,
      fallbackCategoryId: fallbackCategoryId,
    );
  }
}

extension ImportMappingTemplateDomainMapper on ImportMappingTemplate {
  ImportMappingTemplatesCompanion toCompanion() {
    return ImportMappingTemplatesCompanion(
      id: Value(id),
      headerSignature: Value(headerSignature),
      mappingSnapshot: Value(mappingSnapshot),
      fallbackCategoryId: Value(fallbackCategoryId),
    );
  }
}
