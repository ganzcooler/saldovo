import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/storage_guard.dart';
import '../domain/app_lock_settings.dart';

/// Persists device-bound App Lock settings in SharedPreferences.
///
/// These values are intentionally excluded from database backup/restore.
class SharedPreferencesAppLockSettingsRepository
    implements AppLockSettingsRepository {
  const SharedPreferencesAppLockSettingsRepository();

  static const String enabledKey = 'app_lock_enabled';
  static const String timeoutSecondsKey = 'app_lock_timeout_seconds';

  @override
  Future<AppLockSettings> read() {
    return guardStorage(() async {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final bool enabled = preferences.getBool(enabledKey) ?? false;
      final AppLockTimeout timeout = AppLockTimeout.fromSeconds(
        preferences.getInt(timeoutSecondsKey),
      );
      return AppLockSettings(enabled: enabled, timeout: timeout);
    });
  }

  @override
  Future<void> write(AppLockSettings settings) {
    return guardStorage(() async {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final bool previousEnabled = preferences.getBool(enabledKey) ?? false;
      final int? previousTimeout = preferences.getInt(timeoutSecondsKey);
      try {
        final bool enabledSaved = await preferences.setBool(
          enabledKey,
          settings.enabled,
        );
        final bool timeoutSaved = await preferences.setInt(
          timeoutSecondsKey,
          settings.timeout.duration.inSeconds,
        );
        if (!enabledSaved || !timeoutSaved) {
          throw const _WriteFailed();
        }
      } on Exception {
        try {
          await preferences.setBool(enabledKey, previousEnabled);
          if (previousTimeout == null) {
            await preferences.remove(timeoutSecondsKey);
          } else {
            await preferences.setInt(timeoutSecondsKey, previousTimeout);
          }
        } on Exception {
          // Keep the original write failure.
        }
        rethrow;
      }
    });
  }
}

class _WriteFailed implements Exception {
  const _WriteFailed();
}
