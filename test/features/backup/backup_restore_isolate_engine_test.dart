import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/backup/data/isolate_backup_restore_engine.dart';
import 'package:saldovo/features/backup/domain/backup_crypto.dart';
import 'package:saldovo/features/backup/domain/backup_format.dart';
import 'package:saldovo/features/backup/domain/backup_restore_crypto_engine.dart';
import 'package:saldovo/features/backup/domain/backup_restore_models.dart';

import '../../helpers/backup_fakes.dart';

Future<Uint8List> _encryptedBytes() async {
  final EncryptedBackup encrypted = await encryptBackupFile(
    snapshot: sampleBackupSnapshot(),
    metadata: sampleBackupMetadata(),
    passphrase: 'correct horse battery staple',
    profile: BackupKdfProfile.minimum,
  );
  return encrypted.bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('isolate restore engine decrypts, migrates and validates off the UI '
      'isolate', () async {
    const IsolateBackupRestoreCryptoEngine engine =
        IsolateBackupRestoreCryptoEngine();
    final Uint8List bytes = await _encryptedBytes();
    final BackupRestoreCryptoResult result = await engine.verify(
      BackupRestoreCryptoRequest(
        bytes: bytes,
        passphrase: 'correct horse battery staple',
      ),
    );
    expect(result.counts['accounts'], 1);
    expect(result.counts['transactions'], 1);
    expect(result.tables['transactions'], hasLength(1));
    expect(
      result.tables['transactions']!.single.keys,
      isNot(contains('row_id')),
    );

    // A newer app logically migrates an older backup schema in the isolate.
    final BackupRestoreCryptoResult migrated = await engine.verify(
      BackupRestoreCryptoRequest(
        bytes: bytes,
        passphrase: 'correct horse battery staple',
        currentSchemaVersion: 2,
      ),
    );
    expect(migrated.counts['accounts'], 1);
  });

  test('isolate restore engine reports wrong passphrase generic failure and '
      'supports cancellation', () async {
    const IsolateBackupRestoreCryptoEngine engine =
        IsolateBackupRestoreCryptoEngine();
    final Uint8List bytes = await _encryptedBytes();
    await expectLater(
      engine.verify(
        BackupRestoreCryptoRequest(
          bytes: bytes,
          passphrase: 'wrong passphrase 1234',
        ),
      ),
      throwsA(
        isA<CryptoFailure>().having(
          (CryptoFailure e) => e.kind,
          'kind',
          CryptoFailureKind.wrongPassphrase,
        ),
      ),
    );

    final BackupRestoreCancelToken token = BackupRestoreCancelToken()..cancel();
    await expectLater(
      engine.verify(
        BackupRestoreCryptoRequest(
          bytes: bytes,
          passphrase: 'correct horse battery staple',
        ),
        cancelToken: token,
      ),
      throwsA(isA<BackupRestoreCancelled>()),
    );

    final BackupRestoreCancelToken active = BackupRestoreCancelToken();
    final Future<BackupRestoreCryptoResult> running = engine.verify(
      BackupRestoreCryptoRequest(
        bytes: bytes,
        passphrase: 'correct horse battery staple',
      ),
      cancelToken: active,
    );
    await Future<void>.delayed(const Duration(milliseconds: 1));
    active.cancel();
    await expectLater(running, throwsA(isA<BackupRestoreCancelled>()));
  });
}
