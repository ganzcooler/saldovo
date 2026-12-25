import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/lifecycle/system_surface_guard.dart';
import 'package:saldovo/features/app_lock/data/repository_app_lock_gate.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_authenticator.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_settings.dart';

import '../../helpers/fake_app_lock.dart';

void main() {
  test(
    'reads enabled state and authenticates through the device adapter',
    () async {
      final FakeAppLockSettingsRepository repository =
          FakeAppLockSettingsRepository(const AppLockSettings(enabled: true));
      final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
        ..queuedResults.add(AppLockAuthResult.authenticated);
      final RepositoryAppLockGate gate = RepositoryAppLockGate(
        settingsRepository: repository,
        authenticator: authenticator,
        surfaceGuard: SystemSurfaceGuard(),
      );

      expect(await gate.isEnabled(), isTrue);
      expect(
        await gate.authenticate(reason: 'Alle Daten löschen bestätigen'),
        AppLockAuthResult.authenticated,
      );
      expect(authenticator.lastReason, 'Alle Daten löschen bestätigen');
      expect(authenticator.authenticateCalls, 1);
    },
  );

  test(
    'maps adapter errors to failed and surfaces settings load errors',
    () async {
      final FakeAppLockSettingsRepository repository =
          FakeAppLockSettingsRepository()..failNextRead = true;
      final RepositoryAppLockGate gate = RepositoryAppLockGate(
        settingsRepository: repository,
        authenticator: _ThrowingAuthenticator(),
        surfaceGuard: SystemSurfaceGuard(),
      );

      await expectLater(gate.isEnabled(), throwsA(isA<StorageFailure>()));
      expect(
        await gate.authenticate(reason: 'reason'),
        AppLockAuthResult.failed,
      );
    },
  );
}

class _ThrowingAuthenticator implements AppLockAuthenticator {
  @override
  Future<bool> isDeviceLockAvailable() async => false;

  @override
  Future<AppLockAuthResult> authenticate({required String reason}) async {
    throw StateError('unavailable');
  }
}
