import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/backup/data/isolate_backup_crypto_engine.dart';
import 'package:saldovo/features/backup/domain/backup_crypto.dart';
import 'package:saldovo/features/backup/domain/backup_crypto_engine.dart';
import 'package:saldovo/features/backup/domain/backup_export_models.dart';
import 'package:saldovo/features/backup/domain/backup_format.dart';

import '../../helpers/backup_fakes.dart';

BackupEncryptionRequest _request() {
  return BackupEncryptionRequest(
    passphrase: 'correct horse battery staple',
    snapshot: sampleBackupSnapshot(),
    profile: BackupKdfProfile.minimum,
    metadata: sampleBackupMetadata(at: DateTime.utc(2026, 12, 25, 10, 15)),
  );
}

void main() {
  test(
    'isolate engine encrypts round-trippable files with fresh salt/nonce',
    () async {
      const IsolateBackupCryptoEngine engine = IsolateBackupCryptoEngine();
      final EncryptedBackupFile first = await engine.encrypt(_request());
      final EncryptedBackupFile second = await engine.encrypt(_request());
      expect(first.fileName, 'saldovo-backup-20261225-101500.saldovo');
      expect(first.fileName, second.fileName);
      expect(first.bytes, isNot(equals(second.bytes)));

      final DecodedBackupFile decodedFirst = await decryptBackupFile(
        bytes: first.bytes,
        passphrase: 'correct horse battery staple',
      );
      final DecodedBackupFile decodedSecond = await decryptBackupFile(
        bytes: second.bytes,
        passphrase: 'correct horse battery staple',
      );
      expect(
        (decodedFirst.payload['counts']! as Map<String, Object?>)['accounts'],
        1,
      );
      expect(
        decodedFirst.header.kdf.salt,
        isNot(equals(decodedSecond.header.kdf.salt)),
      );
      expect(
        decodedFirst.header.nonce,
        isNot(equals(decodedSecond.header.nonce)),
      );
    },
  );

  test('isolate engine reports wrong passphrase as generic failure', () async {
    const IsolateBackupCryptoEngine engine = IsolateBackupCryptoEngine();
    final EncryptedBackupFile encrypted = await engine.encrypt(_request());
    await expectLater(
      decryptBackupFile(
        bytes: encrypted.bytes,
        passphrase: 'wrong phrase 12345',
      ),
      throwsA(
        isA<CryptoFailure>().having(
          (CryptoFailure e) => e.kind,
          'kind',
          CryptoFailureKind.wrongPassphrase,
        ),
      ),
    );
  });

  test(
    'isolate engine honors cancellation before and during encryption',
    () async {
      const IsolateBackupCryptoEngine engine = IsolateBackupCryptoEngine();
      final BackupCancelToken preCancelled = BackupCancelToken()..cancel();
      await expectLater(
        engine.encrypt(_request(), cancelToken: preCancelled),
        throwsA(isA<BackupExportCancelled>()),
      );

      final BackupCancelToken activeToken = BackupCancelToken();
      final Future<EncryptedBackupFile> running = engine.encrypt(
        _request(),
        cancelToken: activeToken,
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      activeToken.cancel();
      await expectLater(running, throwsA(isA<BackupExportCancelled>()));
    },
  );
}
