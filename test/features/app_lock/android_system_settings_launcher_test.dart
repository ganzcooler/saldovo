import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/app_lock/data/android_system_settings_launcher.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<MethodCall> calls = <MethodCall>[];
  Object? handlerError;

  setUp(() {
    calls.clear();
    handlerError = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AndroidSystemSettingsLauncher.channel, (
          MethodCall call,
        ) async {
          calls.add(call);
          final Object? error = handlerError;
          if (error != null) {
            throw error;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AndroidSystemSettingsLauncher.channel, null);
  });

  test('opens Android security settings over the platform channel', () async {
    const AndroidSystemSettingsLauncher launcher =
        AndroidSystemSettingsLauncher();
    await launcher.openSecuritySettings();
    expect(calls, hasLength(1));
    expect(calls.single.method, 'openSecuritySettings');
  });

  test('propagates platform errors for the UI to report', () async {
    handlerError = PlatformException(
      code: 'unavailable',
      message: 'Security settings not available',
    );
    const AndroidSystemSettingsLauncher launcher =
        AndroidSystemSettingsLauncher();
    await expectLater(
      launcher.openSecuritySettings(),
      throwsA(isA<PlatformException>()),
    );
  });
}
