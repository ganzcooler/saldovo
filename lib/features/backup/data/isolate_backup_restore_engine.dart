import 'dart:async';
import 'dart:io' show Platform;
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cryptography_flutter/cryptography_flutter.dart';
import 'package:flutter/services.dart'
    show BackgroundIsolateBinaryMessenger, RootIsolateToken;

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../domain/backup_crypto.dart';
import '../domain/backup_payload_validation.dart';
import '../domain/backup_restore_crypto_engine.dart';
import '../domain/backup_restore_models.dart';

void _enablePlatformCryptoInIsolate(Object? tokenValue) {
  if (!Platform.isAndroid || tokenValue is! RootIsolateToken) {
    return;
  }
  try {
    BackgroundIsolateBinaryMessenger.ensureInitialized(tokenValue);
    FlutterCryptography.registerWith();
  } on Exception {
    // Keep pure Dart crypto when platform channels are unavailable.
  }
}

Future<void> _verifyIsolateEntry(Map<String, Object?> message) async {
  final SendPort replyPort = message['replyPort']! as SendPort;
  try {
    _enablePlatformCryptoInIsolate(message['rootIsolateToken']);
    final Uint8List bytes = message['bytes']! as Uint8List;
    final String passphrase = message['passphrase']! as String;
    final int currentSchemaVersion = message['currentSchemaVersion']! as int;
    final DecodedBackupFile decoded = await decryptBackupFile(
      bytes: bytes,
      passphrase: passphrase,
      currentSchemaVersion: currentSchemaVersion,
      migrations: backupSchemaMigrations,
    );
    final ValidatedBackupPayload validated = validateBackupPayload(
      decoded.payload,
      currentSchemaVersion: currentSchemaVersion,
    );
    replyPort.send(<String, Object?>{
      'ok': true,
      'tables': <String, Object?>{
        for (final MapEntry<String, List<Map<String, Object?>>> entry
            in validated.tables.entries)
          entry.key: <Object?>[
            for (final Map<String, Object?> row in entry.value)
              Map<String, Object?>.from(row),
          ],
      },
      'counts': <String, Object?>{...validated.counts},
      'payloadBytes': decoded.payloadBytes,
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

/// Runs decryption, decompression, JSON parsing, schema migration and payload
/// validation in a fresh background isolate and kills it on cancellation.
class IsolateBackupRestoreCryptoEngine implements BackupRestoreCryptoEngine {
  const IsolateBackupRestoreCryptoEngine();

  @override
  Future<BackupRestoreCryptoResult> verify(
    BackupRestoreCryptoRequest request, {
    BackupRestoreCancelToken? cancelToken,
  }) async {
    if (cancelToken?.isCancelled ?? false) {
      throw const BackupRestoreCancelled();
    }
    final ReceivePort replyPort = ReceivePort();
    final Completer<BackupRestoreCryptoResult> completer =
        Completer<BackupRestoreCryptoResult>();
    Isolate? isolate;

    void finishError(Object error, StackTrace stackTrace) {
      if (!completer.isCompleted) {
        completer.completeError(error, stackTrace);
      }
    }

    void onCancel() {
      isolate?.kill(priority: Isolate.immediate);
      finishError(const BackupRestoreCancelled(), StackTrace.current);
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
          completer.complete(_resultFromWire(message));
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

    unawaited(
      completer.future.then<void>(
        (BackupRestoreCryptoResult value) {},
        onError: (Object error, StackTrace stackTrace) {},
      ),
    );
    cancelToken?.addListener(onCancel);
    try {
      isolate = await Isolate.spawn<Map<String, Object?>>(
        _verifyIsolateEntry,
        <String, Object?>{
          'replyPort': replyPort.sendPort,
          'rootIsolateToken': Platform.isAndroid
              ? RootIsolateToken.instance
              : null,
          'bytes': Uint8List.fromList(request.bytes),
          'passphrase': request.passphrase,
          'currentSchemaVersion':
              request.currentSchemaVersion ?? AppDatabase.currentSchemaVersion,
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

  BackupRestoreCryptoResult _resultFromWire(Map<dynamic, dynamic> message) {
    final Object? rawTables = message['tables'];
    final Object? rawCounts = message['counts'];
    if (rawTables is! Map || rawCounts is! Map) {
      throw const CryptoFailure(kind: CryptoFailureKind.generic);
    }
    final Map<String, List<Map<String, Object?>>> tables =
        <String, List<Map<String, Object?>>>{};
    for (final MapEntry<dynamic, dynamic> entry in rawTables.entries) {
      final Object? key = entry.key;
      final Object? rows = entry.value;
      if (key is! String || rows is! List) {
        throw const CryptoFailure(kind: CryptoFailureKind.generic);
      }
      tables[key] = <Map<String, Object?>>[
        for (final Object? rawRow in rows)
          if (rawRow is Map)
            <String, Object?>{
              for (final MapEntry<dynamic, dynamic> field in rawRow.entries)
                if (field.key is String) field.key as String: field.value,
            },
      ];
    }
    final Map<String, int> counts = <String, int>{};
    for (final MapEntry<dynamic, dynamic> entry in rawCounts.entries) {
      final Object? key = entry.key;
      final Object? value = entry.value;
      if (key is! String || value is! int) {
        throw const CryptoFailure(kind: CryptoFailureKind.generic);
      }
      counts[key] = value;
    }
    final Object? rawPayloadBytes = message['payloadBytes'];
    return BackupRestoreCryptoResult(
      tables: tables,
      counts: counts,
      payloadBytes: rawPayloadBytes is int && rawPayloadBytes >= 0
          ? rawPayloadBytes
          : 0,
    );
  }
}
