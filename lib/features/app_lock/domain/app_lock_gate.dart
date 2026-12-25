import 'app_lock_authenticator.dart';

/// Narrow boundary for other features that need to respect App Lock.
abstract interface class AppLockGate {
  /// Reads whether App Lock is currently enabled on this device.
  Future<bool> isEnabled();

  /// Requests a fresh device authentication without changing lock state.
  Future<AppLockAuthResult> authenticate({required String reason});
}
