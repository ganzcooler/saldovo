import 'dart:async';
import 'dart:io' show Platform;
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cryptography_flutter/cryptography_flutter.dart';
import 'package:flutter/services.dart'
    show BackgroundIsolateBinaryMessenger, RootIsolateToken;

import '../../../core/errors/app_failure.dart';
import '../domain/backup_crypto.dart';
import '../domain/backup_crypto_engine.dart';
import '../domain/backup_export_models.dart';
import '../domain/backup_format.dart';
import '../domain/backup_snapshot.dart';

Map<String, Object?> _snapshotToWire(BackupSnapshot snapshot) {
  return <String, Object?>{
    for (final String key in backupPayloadTableKeys)
      key: <Object?>[
        for (final Map<String, Object?> row in snapshot.tables[key]!)
          Map<String, Object?>.from(row),
      ],
  };
}

BackupSnapshot _snapshotFromWire(Object? value) {
  if (value is! Map) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  final Map<Object?, Object?> raw = value;
  return BackupSnapshot(
    tables: <String, List<Map<String, Object?>>>{
      for (final String key in backupPayloadTableKeys)
        key: <Map<String, Object?>>[
          for (final Object? row
              in (raw[key] as List<Object?>? ?? const <Object?>[]))
            <String, Object?>{
              for (final MapEntry<Object?, Object?> entry
                  in (row! as Map<Object?, Object?>).entries)
                entry.key! as String: entry.value,
            },
        ],
    },
  );
}

void _enablePlatformCryptoInIsolate(Object? tokenValue) {
  if (!Platform.isAndroid || tokenValue is! RootIsolateToken) {
    return;
  }
  try {
    BackgroundIsolateBinaryMessenger.ensureInitialized(tokenValue);
    FlutterCryptography.registerWith();
  } on Exception {
    // Keep the pure Dart implementation; import a fresh isolate group only
    // when the platform channel can be initialized safely.
  }
}

void _encryptIsolateEntry(Map<String, Object?> message) async {
  final SendPort replyPort = message['replyPort']! as SendPort;
  try {
    _enablePlatformCryptoInIsolate(message['rootIsolateToken']);
    final BackupMetadata metadata = BackupMetadata(
      createdAt: DateTime.fromMicrosecondsSinceEpoch(
        message['createdAtMicros']! as int,
        isUtc: true,
      ),
      exportedAt: DateTime.fromMicrosecondsSinceEpoch(
        message['exportedAtMicros']! as int,
        isUtc: true,
      ),
      appVersion: message['appVersion']! as String,
      buildNumber: message['buildNumber']! as int,
      schemaVersion: message['schemaVersion']! as int,
      platform: message['platform']! as String,
    );
    final BackupKdfProfile profile = BackupKdfProfile(
      label: 'isolate',
      memoryKiB: message['kdfMemoryKiB']! as int,
      iterations: message['kdfIterations']! as int,
      parallelism: message['kdfParallelism']! as int,
    );
    final EncryptedBackup encrypted = await encryptBackupFile(
      snapshot: _snapshotFromWire(message['tables']),
      metadata: metadata,
      passphrase: message['passphrase']! as String,
      profile: profile,
    );
    replyPort.send(<String, Object?>{
      'ok': true,
      'bytes': encrypted.bytes,
      'fileName': encrypted.fileName,
    });
  } on CryptoFailure catch (error) {
    replyPort.send(<String, Object?>{'ok': false, 'kind': error.kind.name});
    // The isolate must always reply to the parent port, including when a
    // programming error escapes the work callback.
    // ignore: avoid_catching_errors
  } on Object {
    replyPort.send(<String, Object?>{
      'ok': false,
      'kind': CryptoFailureKind.generic.name,
    });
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
      if (message is! Map) {
        finishError(
          const CryptoFailure(kind: CryptoFailureKind.generic),
          StackTrace.current,
        );
        return;
      }
      if (message['ok'] == true) {
        if (!completer.isCompleted) {
          completer.complete(
            EncryptedBackupFile(
              bytes: message['bytes']! as Uint8List,
              fileName: message['fileName']! as String,
            ),
          );
        }
        return;
      }
      if (message['ok'] == false) {
        final String kindName = message['kind']! as String;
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

    // Keep an error listener attached before awaiting Isolate.spawn: cancel
    // may complete the completer while the spawn call is still in flight.
    unawaited(
      completer.future.then<void>(
        (EncryptedBackupFile value) {},
        onError: (Object error, StackTrace stackTrace) {},
      ),
    );
    cancelToken?.addListener(onCancel);
    try {
      final DateTime createdAt = request.metadata.createdAt.toUtc();
      final DateTime exportedAt = request.metadata.exportedAt.toUtc();
      isolate = await Isolate.spawn<Map<String, Object?>>(
        _encryptIsolateEntry,
        <String, Object?>{
          'replyPort': replyPort.sendPort,
          'rootIsolateToken': Platform.isAndroid
              ? RootIsolateToken.instance
              : null,
          'passphrase': request.passphrase,
          'tables': _snapshotToWire(request.snapshot),
          'createdAtMicros': createdAt.microsecondsSinceEpoch,
          'exportedAtMicros': exportedAt.microsecondsSinceEpoch,
          'appVersion': request.metadata.appVersion,
          'buildNumber': request.metadata.buildNumber,
          'schemaVersion': request.metadata.schemaVersion,
          'platform': request.metadata.platform,
          'kdfMemoryKiB': request.profile.memoryKiB,
          'kdfIterations': request.profile.iterations,
          'kdfParallelism': request.profile.parallelism,
        },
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
