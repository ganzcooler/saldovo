import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_failure.dart';
import '../../domain/user_preferences.dart';

extension UserPreferencesRowMapper on UserPreferencesRow {
  UserPreferences toDomain() {
    return UserPreferences(
      themeMode: switch (themeMode) {
        'system' => AppThemeMode.system,
        'light' => AppThemeMode.light,
        'dark' => AppThemeMode.dark,
        _ => throw const StorageFailure(kind: StorageFailureKind.corrupt),
      },
      textScale: textScale,
      onboardingCompleted: onboardingCompleted,
    );
  }
}
