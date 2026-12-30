import '../../../core/errors/app_failure.dart';
import '../../../core/lifecycle/system_surface_guard.dart';
import '../domain/app_lock_authenticator.dart';
import '../domain/app_lock_gate.dart';
import '../domain/app_lock_settings.dart';

/// App Lock gate backed by the persisted device settings and authenticator.
class RepositoryAppLockGate implements AppLockGate {
  const RepositoryAppLockGate({
    required this.settingsRepository,
    required this.authenticator,
    required this.surfaceGuard,
  });

  final AppLockSettingsRepository settingsRepository;
  final AppLockAuthenticator authenticator;
  final SystemSurfaceGuard surfaceGuard;

  @override
  Future<bool> isEnabled() async {
    try {
      return (await settingsRepository.read()).enabled;
    } on AppFailure {
      rethrow;
    } on Exception {
      throw const StorageFailure();
    }
  }

  @override
  Future<AppLockAuthResult> authenticate({required String reason}) async {
    try {
      return await surfaceGuard.run(
        () => authenticator.authenticate(reason: reason),
      );
    } on Exception {
      return AppLockAuthResult.failed;
    }
  }
}
