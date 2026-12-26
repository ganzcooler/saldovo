import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/storage_guard.dart';
import '../domain/backup_status_repository.dart';

/// Device-bound "last backup" timestamp in SharedPreferences.
///
/// Deliberately excluded from backups and restored data.
class SharedPreferencesBackupStatusRepository
    implements BackupStatusRepository {
  const SharedPreferencesBackupStatusRepository();

  static const String lastBackupAtKey = 'last_backup_at';

  @override
  Future<DateTime?> readLastBackupAt() {
    return guardStorage(() async {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final String? raw = preferences.getString(lastBackupAtKey);
      if (raw == null) {
        return null;
      }
      final DateTime? parsed = DateTime.tryParse(raw);
      return parsed?.toUtc();
    });
  }

  @override
  Future<void> writeLastBackupAt(DateTime value) {
    return guardStorage(() async {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final bool saved = await preferences.setString(
        lastBackupAtKey,
        value.toUtc().toIso8601String(),
      );
      if (!saved) {
        throw const _WriteFailed();
      }
    });
  }
}

class _WriteFailed implements Exception {
  const _WriteFailed();
}
