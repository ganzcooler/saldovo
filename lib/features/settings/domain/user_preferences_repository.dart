import 'user_preferences.dart';

abstract interface class UserPreferencesRepository {
  Future<UserPreferences> get();

  Future<void> setThemeMode(AppThemeMode mode);

  Future<void> setTextScale(double scale);

  Future<void> setOnboardingCompleted(bool completed);
}
