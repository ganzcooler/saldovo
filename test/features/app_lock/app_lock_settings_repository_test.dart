import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/app_lock/data/shared_preferences_app_lock_settings_repository.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_settings.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/domain/user_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('defaults to disabled with a 1 minute timeout', () async {
    const SharedPreferencesAppLockSettingsRepository repository =
        SharedPreferencesAppLockSettingsRepository();
    expect(
      await repository.read(),
      const AppLockSettings(enabled: false, timeout: AppLockTimeout.oneMinute),
    );
  });

  test('persists enabled and timeout in device SharedPreferences', () async {
    const SharedPreferencesAppLockSettingsRepository repository =
        SharedPreferencesAppLockSettingsRepository();
    await repository.write(
      const AppLockSettings(enabled: true, timeout: AppLockTimeout.fiveMinutes),
    );
    expect(
      await repository.read(),
      const AppLockSettings(enabled: true, timeout: AppLockTimeout.fiveMinutes),
    );

    final SharedPreferences preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getBool(
        SharedPreferencesAppLockSettingsRepository.enabledKey,
      ),
      isTrue,
    );
    expect(
      preferences.getInt(
        SharedPreferencesAppLockSettingsRepository.timeoutSecondsKey,
      ),
      300,
    );
  });

  test(
    'unknown persisted timeout falls back to the 1 minute default',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        SharedPreferencesAppLockSettingsRepository.enabledKey: true,
        SharedPreferencesAppLockSettingsRepository.timeoutSecondsKey: 42,
      });
      const SharedPreferencesAppLockSettingsRepository repository =
          SharedPreferencesAppLockSettingsRepository();
      expect(
        await repository.read(),
        const AppLockSettings(enabled: true, timeout: AppLockTimeout.oneMinute),
      );
    },
  );

  test(
    'device-bound App Lock settings stay outside exportable DB preferences',
    () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      const SharedPreferencesAppLockSettingsRepository repository =
          SharedPreferencesAppLockSettingsRepository();
      await repository.write(
        const AppLockSettings(
          enabled: true,
          timeout: AppLockTimeout.fiveMinutes,
        ),
      );

      expect(
        await DriftUserPreferencesRepository(db).get(),
        const UserPreferences(
          themeMode: AppThemeMode.system,
          textScale: minTextScale,
          onboardingCompleted: false,
        ),
      );
    },
  );
}
