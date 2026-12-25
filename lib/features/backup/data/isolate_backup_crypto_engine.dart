import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import '../../../core/errors/app_failure.dart';
import '../domain/backup_crypto.dart';
import '../domain/backup_crypto_engine.dart';
import '../domain/backup_export_models.dart';
import '../domain/backup_format.dart';
import '../domain/backup_snapshot.dart';

void _encryptIsolateEntry(List<Object?> message) async {
  final SendPort replyPort = message[0]! as SendPort;
  try {
    final String passphrase = message[1]! as String;
    final Map<String, Object?> rawTables = message[2]! as Map<String, Object?>;
    final Map<String, List<Map<String, Object?>>> tables =
        <String, List<Map<String, Object?>>>{
          for (final String key in backupPayloadTableKeys)
            key: <Map<String, Object?>>[
              for (final Object? row
                  in (rawTables[key] as List<Object?>? ?? const <Object?>[]))
                <String, Object?>{
                  for (final MapEntry<Object?, Object?> entry
                      in (row! as Map<Object?, Object?>).entries)
                    entry.key! as String: entry.value,
                },
            ],
        };
    final BackupMetadata metadata = BackupMetadata(
      createdAt: DateTime.fromMicrosecondsSinceEpoch(
        message[3]! as int,
        isUtc: true,
      ),
      exportedAt: DateTime.fromMicrosecondsSinceEpoch(
        message[4]! as int,
        isUtc: true,
      ),
      appVersion: message[5]! as String,
      buildNumber: message[6]! as int,
      schemaVersion: message[7]! as int,
      platform: message[8]! as String,
    );
    final BackupKdfProfile profile = BackupKdfProfile(
      label: 'isolate',
      memoryKiB: message[9]! as int,
      iterations: message[10]! as int,
      parallelism: message[11]! as int,
    );
    final EncryptedBackup encrypted = await encryptBackupFile(
      snapshot: BackupSnapshot(tables: tables),
      metadata: metadata,
      passphrase: passphrase,
      profile: profile,
    );
    replyPort.send(<Object?>[1, encrypted.bytes, encrypted.fileName]);
  } on CryptoFailure catch (error) {
    replyPort.send(<Object?>[2, error.kind.name]);
  } on Object {
    replyPort.send(<Object?>[2, CryptoFailureKind.generic.name]);
  }
}

class IsolateBackupCryptoEngine implements BackupCryptoEngine {
  const IsolateBackupCryptoEngine();

  @override
  Future<EncryptedBackupFile> encrypt(
    BackupEncryptionRequest request, {
    BackupCancelToken? cancelToken,
  }) async {
    if (cancelToken?.isCancelled ?? false) {
      throw const BackupExportCancelled();
    }
    final ReceivePort replyPort = ReceivePort();
    final Completer<EncryptedBackupFile> completer =
        Completer<EncryptedBackupFile>();
    Isolate? isolate;

    void finishError(Object error, StackTrace stackTrace) {
      if (!completer.isCompleted) {
        completer.completeError(error, stackTrace);
      }
    }

    void onCancel() {
      isolate?.kill(priority: Isolate.immediate);
      finishError(const BackupExportCancelled(), StackTrace.current);
    }

    final StreamSubscription<dynamic> subscription = replyPort.listen((
      dynamic message,
    ) {
      if (message is! List || message.isEmpty) {
        return;
      }
      if (message[0] == 1) {
        if (!completer.isCompleted) {
          completer.complete(
            EncryptedBackupFile(
              bytes: message[1]! as Uint8List,
              fileName: message[2]! as String,
            ),
          );
        }
        return;
      }
      if (message[0] == 2) {
        final String kindName = message[1] as String;
        final CryptoFailureKind kind = CryptoFailureKind.values.firstWhere(
          (CryptoFailureKind value) => value.name == kindName,
          orElse: () => CryptoFailureKind.generic,
        );
        finishError(CryptoFailure(kind: kind), StackTrace.current);
        return;
      }
      finishError(
        const CryptoFailure(kind: CryptoFailureKind.generic),
        StackTrace.current,
      );
    });

    unawaited(
      completer.future.then<void>(
        (EncryptedBackupFile value) {},
        onError: (Object error, StackTrace stackTrace) {},
      ),
    );
    cancelToken?.addListener(onCancel);
    try {
      final BackupSnapshot snapshot = request.snapshot;
      final Map<String, Object?> rawTables = <String, Object?>{
        for (final String key in backupPayloadTableKeys)
          key: <Object?>[
            for (final Map<String, Object?> row in snapshot.tables[key]!)
              Map<String, Object?>.from(row),
          ],
      };
      final DateTime createdAt = request.metadata.createdAt.toUtc();
      final DateTime exportedAt = request.metadata.exportedAt.toUtc();
      isolate = await Isolate.spawn<List<Object?>>(
        _encryptIsolateEntry,
        <Object?>[
          replyPort.sendPort,
          request.passphrase,
          rawTables,
          createdAt.microsecondsSinceEpoch,
          exportedAt.microsecondsSinceEpoch,
          request.metadata.appVersion,
          request.metadata.buildNumber,
          request.metadata.schemaVersion,
          request.metadata.platform,
          request.profile.memoryKiB,
          request.profile.iterations,
          request.profile.parallelism,
        ],
        errorsAreFatal: true,
        onError: replyPort.sendPort,
        onExit: replyPort.sendPort,
      );
      if (cancelToken?.isCancelled ?? false) {
        isolate.kill(priority: Isolate.immediate);
      }
      return await completer.future;
    } finally {
      cancelToken?.removeListener(onCancel);
      await subscription.cancel();
      replyPort.close();
    }
  }
}
