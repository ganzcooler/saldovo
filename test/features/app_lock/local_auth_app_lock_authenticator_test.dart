import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';
import 'package:saldovo/features/app_lock/data/local_auth_app_lock_authenticator.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_authenticator.dart';

class _RecordingPlatform extends LocalAuthPlatform {
  bool supported = true;
  bool authenticateResult = true;
  LocalAuthException? exception;
  Object? unexpectedError;
  String? reason;
  AuthenticationOptions? options;

  @override
  Future<bool> isDeviceSupported() async => supported;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async {
    reason = localizedReason;
    this.options = options;
    final Object? unexpected = unexpectedError;
    if (unexpected != null) {
      throw unexpected;
    }
    final LocalAuthException? error = exception;
    if (error != null) {
      throw error;
    }
    return authenticateResult;
  }

  @override
  Future<bool> deviceSupportsBiometrics() async => false;

  @override
  Future<List<BiometricType>> getEnrolledBiometrics() async =>
      const <BiometricType>[];

  @override
  Future<bool> stopAuthentication() async => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _RecordingPlatform platform;
  late LocalAuthAppLockAuthenticator authenticator;

  setUp(() {
    platform = _RecordingPlatform();
    LocalAuthPlatform.instance = platform;
    authenticator = LocalAuthAppLockAuthenticator();
  });

  test(
    'authenticates with biometrics and device credential fallback',
    () async {
      expect(await authenticator.isDeviceLockAvailable(), isTrue);
      expect(
        await authenticator.authenticate(reason: 'App entsperren'),
        AppLockAuthResult.authenticated,
      );
      expect(platform.reason, 'App entsperren');
      expect(platform.options?.biometricOnly, isFalse);
      expect(platform.options?.stickyAuth, isTrue);

      platform.authenticateResult = false;
      expect(
        await authenticator.authenticate(reason: 'App entsperren'),
        AppLockAuthResult.canceled,
      );
    },
  );

  test('maps local_auth exceptions to App Lock outcomes', () async {
    Future<AppLockAuthResult> map(LocalAuthExceptionCode code) {
      platform.exception = LocalAuthException(code: code);
      return authenticator.authenticate(reason: 'r');
    }

    expect(
      await map(LocalAuthExceptionCode.userCanceled),
      AppLockAuthResult.canceled,
    );
    expect(
      await map(LocalAuthExceptionCode.systemCanceled),
      AppLockAuthResult.canceled,
    );
    expect(
      await map(LocalAuthExceptionCode.timeout),
      AppLockAuthResult.canceled,
    );
    expect(
      await map(LocalAuthExceptionCode.noCredentialsSet),
      AppLockAuthResult.noDeviceCredential,
    );
    expect(
      await map(LocalAuthExceptionCode.noBiometricHardware),
      AppLockAuthResult.noBiometricHardware,
    );
    expect(
      await map(LocalAuthExceptionCode.noBiometricsEnrolled),
      AppLockAuthResult.noBiometricHardware,
    );
    expect(
      await map(LocalAuthExceptionCode.temporaryLockout),
      AppLockAuthResult.lockout,
    );
    expect(
      await map(LocalAuthExceptionCode.biometricLockout),
      AppLockAuthResult.lockout,
    );
    expect(
      await map(LocalAuthExceptionCode.uiUnavailable),
      AppLockAuthResult.failed,
    );
    expect(
      await map(LocalAuthExceptionCode.deviceError),
      AppLockAuthResult.failed,
    );
    expect(
      await map(LocalAuthExceptionCode.unknownError),
      AppLockAuthResult.failed,
    );
  });

  test('unexpected platform errors fail closed', () async {
    platform.unexpectedError = StateError('platform failure');
    expect(
      await authenticator.authenticate(reason: 'r'),
      AppLockAuthResult.failed,
    );
    platform
      ..unexpectedError = null
      ..supported = false;
    expect(await authenticator.isDeviceLockAvailable(), isFalse);
  });
}
