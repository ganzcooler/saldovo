import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/app_lock_settings.dart';
import 'shared_preferences_app_lock_settings_repository.dart';

part 'app_lock_settings_repository_provider.g.dart';

@Riverpod(keepAlive: true)
AppLockSettingsRepository appLockSettingsRepository(Ref ref) {
  return const SharedPreferencesAppLockSettingsRepository();
}
