/// Outcome of a device-authentication prompt.
enum AppLockAuthResult {
  authenticated,
  canceled,
  lockout,
  noDeviceCredential,
  noBiometricHardware,
  failed,
}

/// Adapter boundary around Android device authentication.
abstract interface class AppLockAuthenticator {
  /// Whether a device screen lock (or enrolled biometrics) is configured.
  Future<bool> isDeviceLockAvailable();

  /// Shows the system authentication prompt (biometrics with device
  /// credential fallback).
  Future<AppLockAuthResult> authenticate({required String reason});
}
