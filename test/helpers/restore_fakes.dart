import 'dart:async';
import 'dart:typed_data';

import 'package:saldovo/features/backup/data/backup_restore_service.dart';
import 'package:saldovo/features/backup/domain/backup_file_picker.dart';
import 'package:saldovo/features/backup/domain/backup_restore_crypto_engine.dart';
import 'package:saldovo/features/backup/domain/backup_restore_models.dart';
import 'package:saldovo/features/backup/domain/backup_restore_storage_preflight.dart';
import 'package:saldovo/features/backup/domain/backup_restore_store.dart';
import 'package:saldovo/features/backup/domain/backup_format.dart';

class FakeBackupFilePicker implements BackupFilePicker {
  final List<Object?> pickResults = <Object?>[];
  Object? lostResult;
  Object? lostError;
  int pickCalls = 0;
  int lostCalls = 0;

  @override
  Future<PickedBackupFile?> pickBackupFile() async {
    pickCalls++;
    if (pickResults.isEmpty) {
      return null;
    }
    final Object? result = pickResults.removeAt(0);
    if (result is PickedBackupFile) {
      return result;
    }
    if (result == null) {
      return null;
    }
    throw result;
  }

  @override
  Future<PickedBackupFile?> retrieveLostBackupFile() async {
    lostCalls++;
    if (lostError != null) {
      throw lostError!;
    }
    if (lostResult is PickedBackupFile) {
      return lostResult! as PickedBackupFile;
    }
    return null;
  }
}

class FakeBackupRestoreCryptoEngine implements BackupRestoreCryptoEngine {
  final List<BackupRestoreCryptoRequest> requests =
      <BackupRestoreCryptoRequest>[];
  BackupRestoreCryptoResult? result;
  Object? error;
  Completer<void>? gate;
  bool honorCancellation = true;

  @override
  Future<BackupRestoreCryptoResult> verify(
    BackupRestoreCryptoRequest request, {
    BackupRestoreCancelToken? cancelToken,
  }) async {
    requests.add(request);
    if (!honorCancellation) {
      if (gate != null) {
        await gate!.future;
      }
      if (error != null) {
        throw error!;
      }
      return result!;
    }
    final Completer<void> done = Completer<void>();
    void cancelled() {
      if (!done.isCompleted) {
        done.completeError(const BackupRestoreCancelled());
      }
    }

    cancelToken?.addListener(cancelled);
    try {
      if (gate != null) {
        await Future.any<void>(<Future<void>>[gate!.future, done.future]);
      }
      cancelToken?.throwIfCancelled();
      if (error != null) {
        throw error!;
      }
      return result!;
    } finally {
      cancelToken?.removeListener(cancelled);
    }
  }
}

class FakeBackupRestoreStore implements BackupRestoreStore {
  bool existingData = false;
  int databaseBytes = 1024 * 1024;
  final List<RestorePlan> plans = <RestorePlan>[];
  final List<RestorePhase> phases = <RestorePhase>[];
  Object? restoreError;
  Completer<void>? restoreGate;
  Future<RestoreExecutionOutcome> Function(
    RestorePlan plan,
    BackupRestoreCancelToken token,
    void Function(RestorePhase) onPhase,
  )?
  onRestore;
  bool honorCancellation = true;

  @override
  Future<bool> hasExistingData() async => existingData;

  @override
  Future<int> estimatedDatabaseBytes() async => databaseBytes;

  @override
  Future<RestoreExecutionOutcome> restore(
    RestorePlan plan, {
    required BackupRestoreCancelToken cancelToken,
    required void Function(RestorePhase phase) onPhase,
  }) async {
    plans.add(plan);
    if (onRestore != null) {
      return onRestore!(plan, cancelToken, onPhase);
    }
    onPhase(RestorePhase.staging);
    phases.add(RestorePhase.staging);
    if (honorCancellation) {
      cancelToken.throwIfCancelled();
    }
    if (restoreGate != null) {
      await restoreGate!.future;
    }
    if (honorCancellation) {
      cancelToken.throwIfCancelled();
    }
    if (restoreError != null) {
      throw restoreError!;
    }
    for (final RestorePhase phase in <RestorePhase>[
      RestorePhase.swapping,
      RestorePhase.verifying,
      RestorePhase.finishing,
    ]) {
      onPhase(phase);
      phases.add(phase);
    }
    return RestoreExecutionOutcome(counts: plan.counts);
  }
}

class FakeBackupRestoreStoragePreflight
    implements BackupRestoreStoragePreflight {
  bool allowed = true;
  Object? error;
  int calls = 0;
  int? lastEstimatedBytes;

  @override
  Future<BackupRestoreStoragePreflightResult> check({
    required int estimatedBytes,
  }) async {
    calls++;
    lastEstimatedBytes = estimatedBytes;
    if (error != null) {
      throw error!;
    }
    return BackupRestoreStoragePreflightResult(
      allowed: allowed,
      availableBytes: allowed ? estimatedBytes : estimatedBytes - 1,
      requiredBytes: estimatedBytes,
    );
  }
}

PickedBackupFile fakePickedFile({
  String fileName = 'saldovo-backup-20261225-101500.saldovo',
  int length = 2048,
}) {
  return PickedBackupFile(
    fileName: fileName,
    bytes: Uint8List(length)..fillRange(0, length, 7),
  );
}

BackupHeaderPreview sampleHeaderPreview({
  DateTime? createdAt,
  String appVersion = '1.0.0',
  int buildNumber = 1,
  int schemaVersion = BackupFormat.schemaVersion,
  int formatVersion = BackupFormat.formatVersion,
  String kdfProfileLabel = 'minimum',
  int kdfMemoryKiB = 19456,
  int kdfIterations = 2,
  int kdfParallelism = 1,
}) {
  return BackupHeaderPreview(
    createdAt: createdAt ?? DateTime.utc(2026, 12, 22, 20, 15),
    appVersion: appVersion,
    buildNumber: buildNumber,
    schemaVersion: schemaVersion,
    formatVersion: formatVersion,
    kdfProfileLabel: kdfProfileLabel,
    kdfMemoryKiB: kdfMemoryKiB,
    kdfIterations: kdfIterations,
    kdfParallelism: kdfParallelism,
  );
}

RestorePlan sampleRestorePlan({
  BackupHeaderPreview? preview,
  Map<String, int>? counts,
  int sourceBytes = 2048,
}) {
  final Map<String, int> effectiveCounts = <String, int>{
    'accounts': 1,
    'categories': 2,
    'transactions': 3,
    'budgets': 4,
    'recurringRules': 5,
    'importBatches': 6,
    'importProblems': 0,
    'importMappingTemplates': 0,
    'userPreferences': 1,
    ...?counts,
  };
  return RestorePlan(
    preview: preview ?? sampleHeaderPreview(),
    tables: const <String, List<Map<String, Object?>>>{},
    counts: effectiveCounts,
    sourceFileName: 'saldovo-backup-20261225-101500.saldovo',
    sourceBytes: sourceBytes,
  );
}

/// Configurable service double for widget tests.
class FakeBackupRestoreService extends BackupRestoreService {
  FakeBackupRestoreService()
    : super(
        picker: FakeBackupFilePicker(),
        cryptoEngine: FakeBackupRestoreCryptoEngine(),
        store: FakeBackupRestoreStore(),
        storagePreflight: FakeBackupRestoreStoragePreflight(),
      );

  Object? pickNext;
  Object? pickError;
  int pickCalls = 0;
  Object? lostError;
  int lostCalls = 0;

  BackupHeaderPreview preview = sampleHeaderPreview();
  Object? previewError;

  Object? verifyError;
  RestorePlan? verifyPlan;
  Completer<void>? verifyGate;
  bool honorVerifyCancel = true;
  final List<String> verifyPassphrases = <String>[];
  final List<RestorePhase> verifyPhases = <RestorePhase>[];
  int verifyCalls = 0;

  bool hasData = false;
  Object? hasDataError;

  Object? executeError;
  RestoreExecutionOutcome? executeOutcome;
  Completer<void>? executeGate;
  RestorePhase? blockingPhase;
  Completer<void>? blockingGate;
  bool honorExecuteCancel = true;
  final List<RestorePlan> executedPlans = <RestorePlan>[];
  final List<RestorePhase> executePhases = <RestorePhase>[];
  int executeCalls = 0;

  RestorePlan planForVerify() =>
      verifyPlan ?? sampleRestorePlan(preview: preview);

  @override
  Future<PickedBackupFile?> pickBackupFile() async {
    pickCalls++;
    if (pickError != null) {
      final Object error = pickError!;
      pickError = null;
      throw error;
    }
    final Object? result = pickNext;
    pickNext = null;
    if (result is PickedBackupFile) {
      return result;
    }
    if (result == null) {
      return null;
    }
    throw result;
  }

  @override
  Future<PickedBackupFile?> retrieveLostBackupFile() async {
    lostCalls++;
    if (lostError != null) {
      throw lostError!;
    }
    return null;
  }

  @override
  BackupHeaderPreview previewFile(PickedBackupFile file) {
    if (previewError != null) {
      throw previewError!;
    }
    return preview;
  }

  @override
  Future<bool> hasExistingData() async {
    if (hasDataError != null) {
      throw hasDataError!;
    }
    return hasData;
  }

  @override
  Future<RestorePlan> verify({
    required PickedBackupFile file,
    required String passphrase,
    required BackupRestoreCancelToken cancelToken,
    void Function(RestorePhase phase)? onPhase,
  }) async {
    verifyCalls++;
    verifyPassphrases.add(passphrase);
    onPhase?.call(RestorePhase.decrypting);
    if (honorVerifyCancel) {
      final Completer<void> cancelled = Completer<void>();
      void onCancel() {
        if (!cancelled.isCompleted) {
          cancelled.completeError(const BackupRestoreCancelled());
        }
      }

      cancelToken.addListener(onCancel);
      try {
        if (verifyGate != null) {
          await Future.any<void>(<Future<void>>[
            verifyGate!.future,
            cancelled.future,
          ]);
        }
        cancelToken.throwIfCancelled();
        if (verifyError != null) {
          throw verifyError!;
        }
        return planForVerify();
      } finally {
        cancelToken.removeListener(onCancel);
      }
    }
    if (verifyGate != null) {
      await verifyGate!.future;
    }
    if (verifyError != null) {
      throw verifyError!;
    }
    return planForVerify();
  }

  @override
  Future<RestoreExecutionOutcome> execute({
    required RestorePlan plan,
    required BackupRestoreCancelToken cancelToken,
    void Function(RestorePhase phase)? onPhase,
  }) async {
    executeCalls++;
    executedPlans.add(plan);
    onPhase?.call(RestorePhase.staging);
    executePhases.add(RestorePhase.staging);
    if (honorExecuteCancel) {
      cancelToken.throwIfCancelled();
    }
    if (executeGate != null) {
      final Completer<void> cancelled = Completer<void>();
      void onCancel() {
        if (!cancelled.isCompleted) {
          cancelled.completeError(const BackupRestoreCancelled());
        }
      }

      cancelToken.addListener(onCancel);
      try {
        if (honorExecuteCancel) {
          await Future.any<void>(<Future<void>>[
            executeGate!.future,
            cancelled.future,
          ]);
        } else {
          await executeGate!.future;
        }
      } finally {
        cancelToken.removeListener(onCancel);
      }
    }
    if (honorExecuteCancel) {
      cancelToken.throwIfCancelled();
    }
    if (executeError != null) {
      throw executeError!;
    }
    for (final RestorePhase phase in <RestorePhase>[
      RestorePhase.swapping,
      RestorePhase.verifying,
      RestorePhase.finishing,
    ]) {
      onPhase?.call(phase);
      executePhases.add(phase);
      if (phase == blockingPhase && blockingGate != null) {
        await blockingGate!.future;
      }
    }
    return executeOutcome ??
        RestoreExecutionOutcome(counts: Map<String, int>.of(plan.counts));
  }
}
