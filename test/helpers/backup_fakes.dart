import 'dart:async';
import 'dart:typed_data';

import 'package:saldovo/features/backup/data/backup_export_service.dart';
import 'package:saldovo/features/backup/domain/backup_app_info.dart';
import 'package:saldovo/features/backup/domain/backup_crypto_engine.dart';
import 'package:saldovo/features/backup/domain/backup_export_models.dart';
import 'package:saldovo/features/backup/domain/backup_file_actions.dart';
import 'package:saldovo/features/backup/domain/backup_format.dart';
import 'package:saldovo/features/backup/domain/backup_snapshot.dart';
import 'package:saldovo/features/backup/domain/backup_snapshot_reader.dart';
import 'package:saldovo/features/backup/domain/backup_status_repository.dart';
import 'package:saldovo/features/backup/domain/backup_storage_preflight.dart';
import 'package:saldovo/features/backup/domain/backup_temp_store.dart';

BackupSnapshot sampleBackupSnapshot() {
  return BackupSnapshot(
    tables: <String, List<Map<String, Object?>>>{
      'accounts': <Map<String, Object?>>[
        <String, Object?>{
          'id': '01900000-0000-7000-8000-000000000001',
          'name': 'Girokonto',
          'name_key': 'girokonto',
          'type': 'asset',
          'icon': 'bank',
          'sort_order': 0,
          'iban': null,
          'archived_at': null,
        },
      ],
      'categories': <Map<String, Object?>>[
        <String, Object?>{
          'id': '01900000-0000-7000-8000-000000000002',
          'name': 'Lebensmittel',
          'name_key': 'lebensmittel',
          'icon': 'shopping_cart',
          'color': '#1E5B45',
          'archived_at': null,
        },
      ],
      'transactions': <Map<String, Object?>>[
        <String, Object?>{
          'id': '01900000-0000-7000-8000-000000000003',
          'type': 'expense',
          'amount_cents': 1250,
          'occurred_at': '2026-12-10T10:00',
          'account_id': '01900000-0000-7000-8000-000000000001',
          'target_account_id': null,
          'category_id': '01900000-0000-7000-8000-000000000002',
          'title': 'Wocheneinkauf',
          'payee': null,
          'note': null,
          'import_batch_id': null,
          'import_hash': null,
          'import_occurrence': null,
          'recurring_rule_id': null,
          'occurrence_date': null,
          'deleted_at': null,
        },
      ],
    },
  );
}

class FakeBackupSnapshotReader implements BackupSnapshotReader {
  FakeBackupSnapshotReader({
    BackupSnapshot? snapshot,
    this.databaseBytes = 1024 * 1024,
  }) : snapshot = snapshot ?? sampleBackupSnapshot();

  BackupSnapshot snapshot;
  int databaseBytes;
  int reads = 0;
  Object? readError;
  Completer<void>? readGate;

  @override
  Future<int> estimatedDatabaseBytes() async {
    if (readError != null) {
      throw readError!;
    }
    return databaseBytes;
  }

  @override
  Future<BackupSnapshot> readSnapshot() async {
    reads++;
    final Completer<void>? gate = readGate;
    if (gate != null) {
      await gate.future;
    }
    if (readError != null) {
      throw readError!;
    }
    return snapshot;
  }
}

class FakeBackupCryptoEngine implements BackupCryptoEngine {
  final List<BackupEncryptionRequest> requests = <BackupEncryptionRequest>[];
  Object? failWith;
  int calls = 0;
  Completer<void>? gate;
  String fileName = 'saldovo-backup-20261225-101500.saldovo';
  Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
  bool respectCancellation = true;
  ValueChanged<BackupEncryptionRequest>? onRequest;

  @override
  Future<EncryptedBackupFile> encrypt(
    BackupEncryptionRequest request, {
    BackupCancelToken? cancelToken,
  }) async {
    calls++;
    requests.add(request);
    onRequest?.call(request);
    if (!respectCancellation) {
      final Completer<void>? block = gate;
      if (block != null) {
        await block.future;
      }
      if (failWith != null) {
        throw failWith!;
      }
      return EncryptedBackupFile(bytes: bytes, fileName: fileName);
    }
    final Completer<void> result = Completer<void>();
    void cancelled() {
      if (!result.isCompleted) {
        result.completeError(const BackupExportCancelled());
      }
    }

    cancelToken?.addListener(cancelled);
    try {
      cancelToken?.throwIfCancelled();
      final Completer<void>? block = gate;
      if (block != null) {
        await Future.any<void>(<Future<void>>[block.future, result.future]);
      }
      cancelToken?.throwIfCancelled();
      if (failWith != null) {
        throw failWith!;
      }
      return EncryptedBackupFile(bytes: bytes, fileName: fileName);
    } finally {
      cancelToken?.removeListener(cancelled);
    }
  }
}

class FakeBackupTempStore implements BackupTempStore {
  final List<PreparedBackupFile> written = <PreparedBackupFile>[];
  final List<Uint8List> writtenBytes = <Uint8List>[];
  final List<String> deleted = <String>[];
  int cleanupCalls = 0;
  Object? writeError;
  Completer<void>? writeGate;
  Object? deleteError;

  @override
  Future<PreparedBackupFile> write(String fileName, Uint8List bytes) async {
    final Completer<void>? gate = writeGate;
    if (gate != null) {
      await gate.future;
    }
    if (writeError != null) {
      throw writeError!;
    }
    final PreparedBackupFile file = PreparedBackupFile(
      path: '/cache/backups/$fileName',
      fileName: fileName,
    );
    written.add(file);
    writtenBytes.add(bytes);
    return file;
  }

  @override
  Future<void> delete(String path) async {
    deleted.add(path);
    if (deleteError != null) {
      throw deleteError!;
    }
  }

  @override
  Future<void> cleanupStale() async {
    cleanupCalls++;
  }
}

class FakeBackupFileActions implements BackupFileActions {
  final List<BackupFileOutcome> shareOutcomes = <BackupFileOutcome>[];
  final List<BackupFileOutcome> saveOutcomes = <BackupFileOutcome>[];
  final List<String> sharedPaths = <String>[];
  final List<String> savedPaths = <String>[];
  final List<String> fileNames = <String>[];
  final List<String> titles = <String>[];
  Object? shareError;
  Object? saveError;
  Completer<void>? shareGate;
  Completer<void>? saveGate;

  BackupFileOutcome _take(List<BackupFileOutcome> queue) {
    if (queue.isEmpty) {
      return BackupFileOutcome.success;
    }
    return queue.removeAt(0);
  }

  @override
  Future<BackupFileOutcome> share({
    required String path,
    required String fileName,
    required String title,
  }) async {
    sharedPaths.add(path);
    fileNames.add(fileName);
    titles.add(title);
    final Completer<void>? gate = shareGate;
    if (gate != null) {
      await gate.future;
    }
    if (shareError != null) {
      throw shareError!;
    }
    return _take(shareOutcomes);
  }

  @override
  Future<BackupFileOutcome> saveToFile({
    required String path,
    required String fileName,
    required Uint8List bytes,
    required String title,
  }) async {
    savedPaths.add(path);
    fileNames.add(fileName);
    titles.add(title);
    final Completer<void>? gate = saveGate;
    if (gate != null) {
      await gate.future;
    }
    if (saveError != null) {
      throw saveError!;
    }
    return _take(saveOutcomes);
  }
}

class FakeBackupStatusRepository implements BackupStatusRepository {
  DateTime? stored;
  int writes = 0;
  Object? writeError;

  @override
  Future<DateTime?> readLastBackupAt() async => stored;

  @override
  Future<void> writeLastBackupAt(DateTime value) async {
    writes++;
    if (writeError != null) {
      throw writeError!;
    }
    stored = value;
  }
}

class FakeBackupStoragePreflight implements BackupStoragePreflight {
  bool allowed = true;
  int? lastEstimatedBytes;
  int calls = 0;
  Object? error;

  @override
  Future<BackupStoragePreflightResult> check({
    required int estimatedBytes,
  }) async {
    calls++;
    lastEstimatedBytes = estimatedBytes;
    if (error != null) {
      throw error!;
    }
    return BackupStoragePreflightResult(allowed: allowed);
  }
}

class FakeBackupAppInfoReader implements BackupAppInfoReader {
  FakeBackupAppInfoReader({
    this.info = const BackupAppInfo(version: '1.0.0', buildNumber: 1),
  });

  BackupAppInfo info;
  Object? error;

  @override
  Future<BackupAppInfo> read() async {
    if (error != null) {
      throw error!;
    }
    return info;
  }
}

BackupMetadata sampleBackupMetadata({
  DateTime? at,
  int schemaVersion = BackupFormat.schemaVersion,
}) {
  final DateTime timestamp = at ?? DateTime.utc(2026, 12, 22, 20, 15);
  return BackupMetadata(
    createdAt: timestamp,
    exportedAt: timestamp,
    appVersion: '1.0.0',
    buildNumber: 1,
    schemaVersion: schemaVersion,
  );
}

class BackupServiceHarness {
  BackupServiceHarness({DateTime? now})
    : now = now ?? DateTime.utc(2026, 12, 25, 10, 15, 30) {
    service = BackupExportService(
      snapshotReader: reader,
      cryptoEngine: engine,
      tempStore: tempStore,
      fileActions: actions,
      statusRepository: status,
      storagePreflight: preflight,
      appInfoReader: appInfo,
      clock: () => this.now,
    );
  }

  final FakeBackupSnapshotReader reader = FakeBackupSnapshotReader();
  final FakeBackupCryptoEngine engine = FakeBackupCryptoEngine();
  final FakeBackupTempStore tempStore = FakeBackupTempStore();
  final FakeBackupFileActions actions = FakeBackupFileActions();
  final FakeBackupStatusRepository status = FakeBackupStatusRepository();
  final FakeBackupStoragePreflight preflight = FakeBackupStoragePreflight();
  final FakeBackupAppInfoReader appInfo = FakeBackupAppInfoReader();
  DateTime now;
  late final BackupExportService service;
}

typedef ValueChanged<T> = void Function(T value);
