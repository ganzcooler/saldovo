import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/logging/app_logger.dart';
import 'package:saldovo/core/logging/log_formatter.dart';
import 'package:saldovo/core/logging/log_sinks.dart';
import 'package:saldovo/features/backup/data/backup_restore_service.dart';
import 'package:saldovo/features/backup/domain/backup_format.dart';
import 'package:saldovo/features/backup/domain/backup_restore_crypto_engine.dart';
import 'package:saldovo/features/backup/domain/backup_restore_models.dart';
import 'package:saldovo/features/backup/domain/backup_restore_storage_preflight.dart';
import 'package:saldovo/features/backup/domain/backup_snapshot.dart';

import '../../helpers/backup_fakes.dart';
import '../../helpers/restore_fakes.dart';

Uint8List _validHeaderBytes({int schemaVersion = 1}) {
  final BackupHeader header = BackupHeader(
    formatVersion: 1,
    createdAt: DateTime.utc(2026, 12, 22, 20, 15),
    appVersion: '1.0.0',
    buildNumber: 1,
    platform: 'android',
    schemaVersion: schemaVersion,
    kdf: BackupKdfProfile.minimum.parameters(
      salt: Uint8List.fromList(List<int>.generate(16, (int i) => i + 1)),
    ),
    cipherAlgorithm: 'AES-256-GCM',
    nonce: Uint8List.fromList(List<int>.generate(12, (int i) => i + 20)),
    tagLength: 16,
    payloadEncoding: 'json',
    payloadCompression: 'deflate',
    ciphertext: Uint8List.fromList(<int>[1, 2, 3, 4]),
    mac: Uint8List(16),
  );
  return serializeBackupHeader(header);
}

RestorePlan _plan({int sourceBytes = 2048}) =>
    sampleRestorePlan(sourceBytes: sourceBytes, preview: sampleHeaderPreview());

class _Harness {
  _Harness() {
    service = BackupRestoreService(
      picker: picker,
      cryptoEngine: engine,
      store: store,
      storagePreflight: preflight,
    );
  }

  final FakeBackupFilePicker picker = FakeBackupFilePicker();
  final FakeBackupRestoreCryptoEngine engine = FakeBackupRestoreCryptoEngine();
  final FakeBackupRestoreStore store = FakeBackupRestoreStore();
  final FakeBackupRestoreStoragePreflight preflight =
      FakeBackupRestoreStoragePreflight();
  late final BackupRestoreService service;
}

void main() {
  test('preview parses the plaintext header without running a KDF', () {
    final _Harness h = _Harness();
    final BackupHeaderPreview preview = h.service.previewFile(
      PickedBackupFile(
        fileName: 'saldovo-backup-20261222-201500.saldovo',
        bytes: _validHeaderBytes(),
      ),
    );
    expect(preview.createdAt, DateTime.utc(2026, 12, 22, 20, 15));
    expect(preview.appVersion, '1.0.0');
    expect(preview.buildNumber, 1);
    expect(preview.schemaVersion, 1);
    expect(preview.formatVersion, 1);
    expect(preview.kdfProfileLabel, 'minimum');
    expect(preview.kdfMemoryKiB, 19456);
    expect(preview.kdfIterations, 2);
    expect(preview.kdfParallelism, 1);
    expect(h.engine.requests, isEmpty);
  });

  test(
    'verify sends an NFC-normalized passphrase and returns a plan',
    () async {
      final _Harness h = _Harness();
      final BackupSnapshot snapshot = sampleBackupSnapshot();
      h.engine.result = BackupRestoreCryptoResult(
        tables: snapshot.tables,
        counts: snapshot.counts,
      );
      final PickedBackupFile file = PickedBackupFile(
        fileName: 'backupfile.saldovo',
        bytes: _validHeaderBytes(),
      );
      final RestorePlan plan = await h.service.verify(
        file: file,
        passphrase: '  U\u0308berlegung!12  ',
        cancelToken: BackupRestoreCancelToken(),
      );
      expect(h.engine.requests.single.passphrase, '  Überlegung!12  ');
      expect(plan.preview.appVersion, '1.0.0');
      expect(plan.counts['accounts'], 1);
      expect(plan.tables['transactions'], hasLength(1));
      expect(plan.sourceBytes, file.bytes.length);
    },
  );

  test(
    'verify maps wrong passphrase and rejects inconsistent engine counts',
    () async {
      final _Harness h = _Harness();
      final PickedBackupFile file = PickedBackupFile(
        fileName: 'backup.saldovo',
        bytes: _validHeaderBytes(),
      );
      h.engine.error = const CryptoFailure(
        kind: CryptoFailureKind.wrongPassphrase,
      );
      await expectLater(
        h.service.verify(
          file: file,
          passphrase: 'wrong',
          cancelToken: BackupRestoreCancelToken(),
        ),
        throwsA(
          isA<CryptoFailure>().having(
            (CryptoFailure e) => e.kind,
            'kind',
            CryptoFailureKind.wrongPassphrase,
          ),
        ),
      );

      final BackupSnapshot snapshot = sampleBackupSnapshot();
      h.engine.error = null;
      h.engine.result = BackupRestoreCryptoResult(
        tables: snapshot.tables,
        counts: <String, int>{...snapshot.counts, 'accounts': 2},
      );
      await expectLater(
        h.service.verify(
          file: file,
          passphrase: 'correct horse battery staple',
          cancelToken: BackupRestoreCancelToken(),
        ),
        throwsA(
          isA<CryptoFailure>().having(
            (CryptoFailure e) => e.kind,
            'kind',
            CryptoFailureKind.corrupt,
          ),
        ),
      );
    },
  );

  test(
    'verify honors an already-cancelled token and cancellation during work',
    () async {
      final _Harness h = _Harness();
      final PickedBackupFile file = PickedBackupFile(
        fileName: 'backup.saldovo',
        bytes: _validHeaderBytes(),
      );
      final BackupRestoreCancelToken cancelled = BackupRestoreCancelToken()
        ..cancel();
      await expectLater(
        h.service.verify(
          file: file,
          passphrase: 'correct horse battery staple',
          cancelToken: cancelled,
        ),
        throwsA(isA<BackupRestoreCancelled>()),
      );
      expect(h.engine.requests, isEmpty);

      final BackupRestoreCancelToken active = BackupRestoreCancelToken();
      h.engine.gate = Completer<void>();
      final Future<RestorePlan> pending = h.service.verify(
        file: file,
        passphrase: 'correct horse battery staple',
        cancelToken: active,
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      active.cancel();
      await expectLater(pending, throwsA(isA<BackupRestoreCancelled>()));
    },
  );

  test(
    'execute checks preflight before restoring and propagates store outcome',
    () async {
      final _Harness h = _Harness();
      h.store.databaseBytes = 2 * 1024 * 1024;
      final RestorePlan plan = _plan(sourceBytes: 4096);
      final RestoreExecutionOutcome outcome = await h.service.execute(
        plan: plan,
        cancelToken: BackupRestoreCancelToken(),
      );
      expect(
        h.preflight.lastEstimatedBytes,
        estimateRestoreRequiredBytes(
          liveDatabaseBytes: 2 * 1024 * 1024,
          backupFileBytes: 4096,
        ),
      );
      expect(h.preflight.calls, 1);
      expect(h.store.plans, hasLength(1));
      expect(outcome.counts['transactions'], 3);
    },
  );

  test(
    'insufficient space and storage failures block before staging',
    () async {
      final _Harness h = _Harness();
      h.preflight.allowed = false;
      await expectLater(
        h.service.execute(
          plan: _plan(),
          cancelToken: BackupRestoreCancelToken(),
        ),
        throwsA(
          isA<StorageFailure>().having(
            (StorageFailure e) => e.kind,
            'kind',
            StorageFailureKind.full,
          ),
        ),
      );
      expect(h.store.plans, isEmpty);

      h.preflight.allowed = true;
      h.store.restoreError = const CryptoFailure(
        kind: CryptoFailureKind.corrupt,
      );
      await expectLater(
        h.service.execute(
          plan: _plan(),
          cancelToken: BackupRestoreCancelToken(),
        ),
        throwsA(isA<CryptoFailure>()),
      );
    },
  );

  test('restore storage estimate is conservative and has a minimum', () {
    expect(
      estimateRestoreRequiredBytes(liveDatabaseBytes: 0, backupFileBytes: 0),
      16 * 1024 * 1024,
    );
    expect(
      estimateRestoreRequiredBytes(
        liveDatabaseBytes: 10 * 1024 * 1024,
        backupFileBytes: 2 * 1024 * 1024,
      ),
      greaterThan(2 * 1024 * 1024 * 4),
    );
    expect(
      estimateRestoreRequiredBytes(
        liveDatabaseBytes: 100 * 1024 * 1024,
        backupFileBytes: 1,
      ),
      greaterThanOrEqualTo(200 * 1024 * 1024),
    );
    expect(
      estimateRestoreRequiredBytes(
        liveDatabaseBytes: 0,
        backupFileBytes: 1024,
        decompressedPayloadBytes: 128 * 1024 * 1024,
      ),
      greaterThanOrEqualTo(256 * 1024 * 1024),
    );
  });

  test(
    'verify failures log only event and error type, never passphrases',
    () async {
      final _LogCapture sink = _LogCapture();
      AppLogging.configureForTesting(sinks: <LogSink>[sink]);
      addTearDown(AppLogging.resetForTesting);
      final _Harness h = _Harness();
      h.engine.error = Exception('geheim passphrase Konto 123');
      await expectLater(
        h.service.verify(
          file: PickedBackupFile(
            fileName: 'backup.saldovo',
            bytes: _validHeaderBytes(),
          ),
          passphrase: 'meine Geheimphrase 123',
          cancelToken: BackupRestoreCancelToken(),
        ),
        throwsA(isA<CryptoFailure>()),
      );
      final String logs = sink.records.map(formatLogRecord).join('\n');
      expect(logs, contains('backup.restore_verify_failed'));
      expect(logs, isNot(contains('Geheimphrase')));
      expect(logs, isNot(contains('geheim passphrase')));
      expect(logs, isNot(contains('Konto 123')));
    },
  );

  test(
    'execute preserves cancellation, rollback failure and maps full storage',
    () async {
      final _Harness h = _Harness();
      h.store.restoreError = const BackupRestoreCancelled();
      await expectLater(
        h.service.execute(
          plan: _plan(),
          cancelToken: BackupRestoreCancelToken(),
        ),
        throwsA(isA<BackupRestoreCancelled>()),
      );

      h.store.restoreError = const RestoreRollbackFailure();
      await expectLater(
        h.service.execute(
          plan: _plan(),
          cancelToken: BackupRestoreCancelToken(),
        ),
        throwsA(isA<RestoreRollbackFailure>()),
      );

      h.store.restoreError = const FileSystemException(
        'No space left on device',
      );
      await expectLater(
        h.service.execute(
          plan: _plan(),
          cancelToken: BackupRestoreCancelToken(),
        ),
        throwsA(
          isA<StorageFailure>().having(
            (StorageFailure e) => e.kind,
            'kind',
            StorageFailureKind.full,
          ),
        ),
      );
    },
  );
}

class _LogCapture implements LogSink {
  final List<LogRecord> records = <LogRecord>[];

  @override
  void write(LogRecord record) => records.add(record);
}
