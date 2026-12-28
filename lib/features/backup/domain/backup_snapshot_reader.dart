import 'backup_snapshot.dart';

abstract interface class BackupSnapshotReader {
  Future<BackupSnapshot> readSnapshot();

  /// Database footprint in bytes used for the conservative storage preflight.
  Future<int> estimatedDatabaseBytes();
}
