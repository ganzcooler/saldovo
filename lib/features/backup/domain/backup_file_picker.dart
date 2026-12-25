import 'backup_restore_models.dart';

export 'backup_restore_models.dart' show PickedBackupFile;

/// SAF picker for exactly one `.saldovo` backup file.
abstract interface class BackupFilePicker {
  Future<PickedBackupFile?> pickBackupFile();

  /// Recovers a pick interrupted when Android killed the activity/app.
  Future<PickedBackupFile?> retrieveLostBackupFile();
}
