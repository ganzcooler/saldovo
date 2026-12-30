import 'package:local_auth/local_auth.dart';

import '../domain/app_lock_authenticator.dart';

/// Production adapter backed by the Android device credential/biometric prompt.
class LocalAuthAppLockAuthenticator implements AppLockAuthenticator {
  LocalAuthAppLockAuthenticator({LocalAuthentication? localAuth})
    : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  @override
  Future<bool> isDeviceLockAvailable() {
    return _localAuth.isDeviceSupported();
  }

  @override
  Future<AppLockAuthResult> authenticate({required String reason}) async {
    try {
      final bool authenticated = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      return authenticated
          ? AppLockAuthResult.authenticated
          : AppLockAuthResult.canceled;
    } on LocalAuthException catch (error) {
      return _mapException(error.code);
    } on Exception {
      return AppLockAuthResult.failed;
    }
  }

  AppLockAuthResult _mapException(LocalAuthExceptionCode code) {
    return switch (code) {
      LocalAuthExceptionCode.userCanceled ||
      LocalAuthExceptionCode.systemCanceled ||
      LocalAuthExceptionCode.timeout ||
      LocalAuthExceptionCode.authInProgress => AppLockAuthResult.canceled,
      LocalAuthExceptionCode.noCredentialsSet =>
        AppLockAuthResult.noDeviceCredential,
      LocalAuthExceptionCode.noBiometricHardware ||
      LocalAuthExceptionCode.noBiometricsEnrolled ||
      LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable ||
      LocalAuthExceptionCode.userRequestedFallback =>
        AppLockAuthResult.noBiometricHardware,
      LocalAuthExceptionCode.temporaryLockout ||
      LocalAuthExceptionCode.biometricLockout => AppLockAuthResult.lockout,
      LocalAuthExceptionCode.uiUnavailable ||
      LocalAuthExceptionCode.deviceError ||
      LocalAuthExceptionCode.unknownError => AppLockAuthResult.failed,
    };
  }
}
