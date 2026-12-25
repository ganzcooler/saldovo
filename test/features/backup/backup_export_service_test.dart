import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/backup/data/backup_export_service.dart';
import 'package:saldovo/features/backup/domain/backup_export_models.dart';
import 'package:saldovo/features/backup/domain/backup_file_actions.dart';
import 'package:saldovo/features/backup/domain/backup_format.dart';
import 'package:saldovo/features/backup/domain/backup_storage_preflight.dart';

import '../../helpers/backup_fakes.dart';

class _Harness {
  _Harness() {
    service = BackupExportService(
      snapshotReader: reader,
      cryptoEngine: engine,
      tempStore: tempStore,
      fileActions: actions,
      statusRepository: status,
      storagePreflight: preflight,
      appInfoReader: appInfo,
      clock: () => now,
    );
  }

  final FakeBackupSnapshotReader reader = FakeBackupSnapshotReader();
  final FakeBackupCryptoEngine engine = FakeBackupCryptoEngine();
  final FakeBackupTempStore tempStore = FakeBackupTempStore();
  final FakeBackupFileActions actions = FakeBackupFileActions();
  final FakeBackupStatusRepository status = FakeBackupStatusRepository();
  final FakeBackupStoragePreflight preflight = FakeBackupStoragePreflight();
  final FakeBackupAppInfoReader appInfo = FakeBackupAppInfoReader();
  DateTime now = DateTime.utc(2026, 12, 25, 10, 15, 30);
  late final BackupExportService service;
}

void main() {
  test('export runs preflight, encrypt, prepare, share and only then sets '
      'last_backup_at; temp file is cleaned', () async {
    final _Harness h = _Harness();
    final List<BackupExportPhase> phases = <BackupExportPhase>[];
    bool systemStarted = false;
    final BackupExportOutcome outcome = await h.service.export(
      passphrase: 'correct horse battery staple',
      target: BackupExportTarget.share,
      cancelToken: BackupCancelToken(),
      onPhase: phases.add,
      onSystemActionStarting: () => systemStarted = true,
    );
    expect(outcome.succeeded, isTrue);
    expect(outcome.fileName, h.engine.fileName);
    expect(outcome.lastBackupAt, h.now);
    expect(phases, <BackupExportPhase>[
      BackupExportPhase.encrypting,
      BackupExportPhase.preparingFile,
    ]);
    expect(systemStarted, isTrue);
    expect(h.preflight.calls, 1);
    expect(
      h.preflight.lastEstimatedBytes,
      estimateBackupRequiredBytes(h.reader.databaseBytes),
    );
    expect(h.engine.calls, 1);
    expect(h.engine.requests.single.metadata.appVersion, '1.0.0');
    expect(h.engine.requests.single.metadata.buildNumber, 1);
    expect(h.engine.requests.single.metadata.schemaVersion, 1);
    expect(h.engine.requests.single.metadata.createdAt, h.now);
    expect(h.tempStore.written.single.fileName, h.engine.fileName);
    expect(h.actions.sharedPaths.single, '/cache/backups/${h.engine.fileName}');
    expect(h.actions.fileNames.single, h.engine.fileName);
    expect(h.status.writes, 1);
    expect(h.status.stored, h.now);
    expect(h.tempStore.deleted, <String>[
      '/cache/backups/${h.engine.fileName}',
    ]);
  });

  test('save-to-file uses SAF action and sets status on success', () async {
    final _Harness h = _Harness();
    final BackupExportOutcome outcome = await h.service.export(
      passphrase: 'correct horse battery staple',
      target: BackupExportTarget.saveToFile,
      cancelToken: BackupCancelToken(),
    );
    expect(outcome.succeeded, isTrue);
    expect(h.actions.savedPaths, hasLength(1));
    expect(h.actions.sharedPaths, isEmpty);
    expect(h.status.writes, 1);
    expect(h.tempStore.deleted, hasLength(1));
  });

  test(
    'share-sheet or SAF cancellation is neutral: no error and no status',
    () async {
      for (final BackupExportTarget target in BackupExportTarget.values) {
        for (final BackupFileOutcome outcome in <BackupFileOutcome>[
          BackupFileOutcome.cancelled,
          BackupFileOutcome.unavailable,
        ]) {
          final _Harness h = _Harness();
          if (target == BackupExportTarget.share) {
            h.actions.shareOutcomes.add(outcome);
          } else {
            h.actions.saveOutcomes.add(outcome);
          }
          final BackupExportOutcome result = await h.service.export(
            passphrase: 'correct horse battery staple',
            target: target,
            cancelToken: BackupCancelToken(),
          );
          expect(result.succeeded, isFalse);
          expect(h.status.writes, 0);
          expect(h.status.stored, isNull);
          expect(h.tempStore.deleted, hasLength(1));
        }
      }
    },
  );

  test(
    'storage preflight blocks before encryption and leaves no status',
    () async {
      final _Harness h = _Harness()..preflight.allowed = false;
      await expectLater(
        h.service.export(
          passphrase: 'correct horse battery staple',
          target: BackupExportTarget.share,
          cancelToken: BackupCancelToken(),
        ),
        throwsA(
          isA<StorageFailure>().having(
            (StorageFailure e) => e.kind,
            'kind',
            StorageFailureKind.full,
          ),
        ),
      );
      expect(h.engine.calls, 0);
      expect(h.reader.reads, 0);
      expect(h.tempStore.written, isEmpty);
      expect(h.status.writes, 0);
    },
  );

  test(
    'encryption and temp-write failures show typed errors and clean up',
    () async {
      final _Harness cryptoFails = _Harness()
        ..engine.failWith = const CryptoFailure();
      await expectLater(
        cryptoFails.service.export(
          passphrase: 'correct horse battery staple',
          target: BackupExportTarget.share,
          cancelToken: BackupCancelToken(),
        ),
        throwsA(isA<CryptoFailure>()),
      );
      expect(cryptoFails.tempStore.written, isEmpty);
      expect(cryptoFails.status.writes, 0);

      final _Harness writeFails = _Harness()
        ..tempStore.writeError = const StorageFailure(
          kind: StorageFailureKind.full,
        );
      await expectLater(
        writeFails.service.export(
          passphrase: 'correct horse battery staple',
          target: BackupExportTarget.saveToFile,
          cancelToken: BackupCancelToken(),
        ),
        throwsA(
          isA<StorageFailure>().having(
            (StorageFailure e) => e.kind,
            'kind',
            StorageFailureKind.full,
          ),
        ),
      );
      expect(writeFails.actions.savedPaths, isEmpty);
      expect(writeFails.status.writes, 0);
    },
  );

  test(
    'file-action and status write failures report errors and clean temp',
    () async {
      for (final bool failInShare in <bool>[true, false]) {
        final _Harness actionsFail = _Harness();
        if (failInShare) {
          actionsFail.actions.shareError = Exception('share failed');
        } else {
          actionsFail.actions.saveError = Exception('saf failed');
        }
        await expectLater(
          actionsFail.service.export(
            passphrase: 'correct horse battery staple',
            target: failInShare
                ? BackupExportTarget.share
                : BackupExportTarget.saveToFile,
            cancelToken: BackupCancelToken(),
          ),
          throwsA(isA<StorageFailure>()),
        );
        expect(actionsFail.tempStore.deleted, hasLength(1));
        expect(actionsFail.status.writes, 0);
      }

      final _Harness statusFails = _Harness()
        ..status.writeError = const StorageFailure();
      await expectLater(
        statusFails.service.export(
          passphrase: 'correct horse battery staple',
          target: BackupExportTarget.share,
          cancelToken: BackupCancelToken(),
        ),
        throwsA(isA<StorageFailure>()),
      );
      expect(statusFails.tempStore.deleted, hasLength(1));
    },
  );

  test('cancel during encryption throws cancellation, cleans up and sets no '
      'status', () async {
    final _Harness h = _Harness();
    final BackupCancelToken token = BackupCancelToken();
    h.engine.gate = Completer<void>();
    final Future<BackupExportOutcome> future = h.service.export(
      passphrase: 'correct horse battery staple',
      target: BackupExportTarget.share,
      cancelToken: token,
    );
    await Future<void>.delayed(Duration.zero);
    expect(token.isCancelled, isFalse);
    token.cancel();
    await expectLater(future, throwsA(isA<BackupExportCancelled>()));
    expect(h.tempStore.written, isEmpty);
    expect(h.tempStore.deleted, isEmpty);
    expect(h.status.writes, 0);
    expect(h.actions.sharedPaths, isEmpty);
  });

  test(
    'cancel before system share cleans temp and prevents share/status',
    () async {
      final _Harness h = _Harness();
      final BackupCancelToken token = BackupCancelToken();
      h.tempStore.writeGate = Completer<void>();
      final Future<BackupExportOutcome> future = h.service.export(
        passphrase: 'correct horse battery staple',
        target: BackupExportTarget.share,
        cancelToken: token,
      );
      await Future<void>.delayed(Duration.zero);
      token.cancel();
      h.tempStore.writeGate!.complete();
      await expectLater(future, throwsA(isA<BackupExportCancelled>()));
      expect(h.tempStore.written, hasLength(1));
      expect(h.tempStore.deleted, hasLength(1));
      expect(h.actions.sharedPaths, isEmpty);
      expect(h.status.writes, 0);
    },
  );

  test('metadata and fileName use UTC timestamp and never include financial '
      'data', () async {
    final _Harness h = _Harness()..now = DateTime.utc(2026, 1, 2, 3, 4, 5);
    await h.service.export(
      passphrase: 'correct horse battery staple',
      target: BackupExportTarget.share,
      cancelToken: BackupCancelToken(),
    );
    expect(
      BackupFormat.backupFileName(h.now),
      'saldovo-backup-20260102-030405.saldovo',
    );
    expect(h.engine.requests.single.metadata.createdAt.isUtc, isTrue);
    expect(h.engine.requests.single.metadata.exportedAt.isUtc, isTrue);
  });
}
