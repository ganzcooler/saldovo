import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/lifecycle/system_surface_guard.dart';
import '../domain/app_lock_gate.dart';
import 'app_lock_authenticator_provider.dart';
import 'app_lock_settings_repository_provider.dart';
import 'repository_app_lock_gate.dart';

part 'app_lock_gate_provider.g.dart';

@Riverpod(keepAlive: true)
AppLockGate appLockGate(Ref ref) {
  return RepositoryAppLockGate(
    settingsRepository: ref.watch(appLockSettingsRepositoryProvider),
    authenticator: ref.watch(appLockAuthenticatorProvider),
    surfaceGuard: ref.watch(systemSurfaceGuardProvider),
  );
}
