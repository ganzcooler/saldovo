import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_lock_settings.freezed.dart';

/// Timeout after which returning from the background locks the app.
enum AppLockTimeout {
  immediate(Duration.zero),
  thirtySeconds(Duration(seconds: 30)),
  oneMinute(Duration(minutes: 1)),
  fiveMinutes(Duration(minutes: 5));

  const AppLockTimeout(this.duration);

  final Duration duration;

  static const AppLockTimeout defaultTimeout = AppLockTimeout.oneMinute;

  static AppLockTimeout fromSeconds(int? seconds) {
    for (final AppLockTimeout candidate in values) {
      if (candidate.duration.inSeconds == seconds) {
        return candidate;
      }
    }
    return defaultTimeout;
  }
}

/// Device-bound App Lock settings. Stored outside the exportable database.
@freezed
abstract class AppLockSettings with _$AppLockSettings {
  const factory AppLockSettings({
    @Default(false) bool enabled,
    @Default(AppLockTimeout.defaultTimeout) AppLockTimeout timeout,
  }) = _AppLockSettings;
}

abstract interface class AppLockSettingsRepository {
  Future<AppLockSettings> read();

  Future<void> write(AppLockSettings settings);
}
