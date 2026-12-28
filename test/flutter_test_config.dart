import 'dart:async';

import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provides clean in-memory plugin defaults for every test file.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  LocalAuthPlatform.instance = _TestLocalAuthPlatform();
  await testMain();
}

/// Platform-channel-free default; individual tests override providers or set
/// their own platform instance when exercising the local_auth adapter.
class _TestLocalAuthPlatform extends LocalAuthPlatform {
  @override
  Future<bool> isDeviceSupported() async => false;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async {
    throw const LocalAuthException(
      code: LocalAuthExceptionCode.noCredentialsSet,
    );
  }

  @override
  Future<bool> deviceSupportsBiometrics() async => false;

  @override
  Future<List<BiometricType>> getEnrolledBiometrics() async =>
      const <BiometricType>[];

  @override
  Future<bool> stopAuthentication() async => false;
}
