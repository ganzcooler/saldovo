import 'dart:typed_data';

import 'backup_export_models.dart';
import 'backup_format.dart';
import 'backup_snapshot.dart';

class BackupEncryptionRequest {
  const BackupEncryptionRequest({
    required this.passphrase,
    required this.snapshot,
    required this.metadata,
    this.profile = BackupKdfProfile.defaultProfile,
  });

  final String passphrase;
  final BackupSnapshot snapshot;
  final BackupMetadata metadata;
  final BackupKdfProfile profile;
}

class EncryptedBackupFile {
  const EncryptedBackupFile({required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;
}

abstract interface class BackupCryptoEngine {
  Future<EncryptedBackupFile> encrypt(
    BackupEncryptionRequest request, {
    BackupCancelToken? cancelToken,
  });
}
