import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

void main() {
  test('Android identifiers, minSdk and app label are configured', () {
    final String gradle = _read('android/app/build.gradle.kts');
    expect(gradle, contains('namespace = "de.saldovo.app"'));
    expect(gradle, contains('applicationId = "de.saldovo.app"'));
    expect(gradle, contains('minSdk = 26'));

    final String manifest = _read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, contains('android:label="@string/app_name"'));
    expect(manifest, isNot(contains('screenOrientation')));
    expect(
      _read('android/app/src/main/res/values/strings.xml'),
      contains('<string name="app_name">Saldovo</string>'),
    );
    expect(_read('pubspec.yaml'), contains('name: saldovo'));

    final String mainActivity = _read(
      'android/app/src/main/kotlin/de/saldovo/app/MainActivity.kt',
    );
    expect(mainActivity, contains('package de.saldovo.app'));
    expect(mainActivity, contains('FlutterFragmentActivity'));
    expect(mainActivity, isNot(contains('setRequestedOrientation')));
  });

  test('release manifest declares no INTERNET permission', () {
    final String manifest = _read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, isNot(contains('android.permission.INTERNET')));
    // Only debug/profile tooling manifests may add INTERNET.
    final String debug = _read('android/app/src/debug/AndroidManifest.xml');
    expect(debug, contains('android.permission.INTERNET'));
  });

  test('App Lock Android prerequisites are configured', () {
    final String manifest = _read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, contains('android.permission.USE_BIOMETRIC'));

    for (final String styles in <String>[
      'android/app/src/main/res/values/styles.xml',
      'android/app/src/main/res/values-night/styles.xml',
    ]) {
      final String content = _read(styles);
      expect(
        content,
        contains('name="LaunchTheme" parent="Theme.AppCompat.'),
        reason: styles,
      );
    }
    expect(
      _read('android/app/build.gradle.kts'),
      contains('androidx.appcompat:appcompat'),
    );
    final String mainActivity = _read(
      'android/app/src/main/kotlin/de/saldovo/app/MainActivity.kt',
    );
    expect(mainActivity, contains('Settings.ACTION_SECURITY_SETTINGS'));
    expect(mainActivity, contains('MethodChannel'));
    final String pubspec = _read('pubspec.yaml');
    expect(pubspec, contains('local_auth: 3.0.2'));
    expect(pubspec, contains('shared_preferences:'));
  });

  test('FLAG_SECURE is applied app-wide', () {
    final String mainActivity = _read(
      'android/app/src/main/kotlin/de/saldovo/app/MainActivity.kt',
    );
    expect(mainActivity, contains('FLAG_SECURE'));
    expect(mainActivity, contains('window.addFlags'));
  });

  test('Android Auto Backup and device transfer exclude everything', () {
    final String manifest = _read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );

    final String backup = _read(
      'android/app/src/main/res/xml/backup_rules.xml',
    );
    expect(backup, contains('<full-backup-content>'));
    for (final String domain in <String>[
      'database',
      'sharedpref',
      'file',
      'root',
      'external',
    ]) {
      expect(backup, contains('<exclude domain="$domain" path="." />'));
    }
    expect(backup, isNot(contains('<include')));

    final String extraction = _read(
      'android/app/src/main/res/xml/data_extraction_rules.xml',
    );
    expect(extraction, contains('<cloud-backup'));
    expect(extraction, contains('disableIfNoEncryptionCapabilities="true"'));
    expect(extraction, contains('<device-transfer>'));
    for (final String domain in <String>[
      'database',
      'sharedpref',
      'file',
      'root',
      'external',
    ]) {
      expect(
        RegExp('<exclude domain="$domain" path="\\." />')
            .allMatches(extraction)
            .length,
        2,
        reason: 'exclude $domain in cloud-backup and device-transfer',
      );
    }
    expect(extraction, isNot(contains('<include')));
  });

  test('backup crypto dependencies and privacy rules are configured', () {
    final String pubspec = _read('pubspec.yaml');
    expect(pubspec, contains('cryptography: 2.9.0'));
    expect(pubspec, contains('cryptography_flutter: 2.3.4'));
    expect(pubspec, contains('package_info_plus: 10.2.2'));
    expect(pubspec, contains('unorm_dart:'));
    expect(pubspec, contains('share_plus:'));

    final String mainDart = _read('lib/main.dart');
    expect(mainDart, contains('FlutterCryptography.enable()'));

    final String manifest = _read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, isNot(contains('POST_NOTIFICATIONS')));
    expect(manifest, isNot(contains('RECEIVE_BOOT_COMPLETED')));
    expect(manifest, isNot(contains('SCHEDULE_EXACT_ALARM')));
  });

  test('adaptive icon kit is integrated without legacy PNGs', () {
    const String res = 'android/app/src/main/res';
    expect(
      File('$res/drawable/ic_launcher_foreground.xml').existsSync(),
      isTrue,
    );
    expect(
      File('$res/drawable/ic_launcher_monochrome.xml').existsSync(),
      isTrue,
    );
    expect(File('$res/mipmap-anydpi-v26/ic_launcher.xml').existsSync(), isTrue);
    expect(
      File('$res/mipmap-anydpi-v26/ic_launcher_round.xml').existsSync(),
      isTrue,
    );
    expect(File('$res/mipmap-anydpi-v33/ic_launcher.xml').existsSync(), isTrue);
    expect(
      File('$res/mipmap-anydpi-v33/ic_launcher_round.xml').existsSync(),
      isTrue,
    );
    expect(
      _read('$res/values/colors.xml'),
      contains('<color name="ic_launcher_background">#1E5B45</color>'),
    );
    expect(Directory('$res/mipmap-hdpi').existsSync(), isFalse);
    expect(
      _read('$res/mipmap-anydpi-v33/ic_launcher.xml'),
      contains('ic_launcher_monochrome'),
    );
  });

  test('local logging is wired and no notification or telemetry dependencies exist', () {
    final String mainDart = _read('lib/main.dart');
    expect(mainDart, contains('AppLogging.configureForApp()'));
    final String pubspec = _read('pubspec.yaml');
    for (final String forbidden in <String>[
      'flutter_local_notifications',
      'firebase',
      'sentry',
      'workmanager',
      'amplitude',
      'mixpanel',
    ]) {
      expect(pubspec, isNot(contains(forbidden)), reason: forbidden);
    }
    final String manifest = _read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, isNot(contains('POST_NOTIFICATIONS')));
  });

  test('local pipeline files are pinned and local-only', () {
    expect(_read('.fvmrc'), contains('3.50.4'));
    expect(Directory('.github/workflows').existsSync(), isFalse);

    final File hook = File('.githooks/pre-push');
    expect(hook.existsSync(), isTrue);
    final String hookContent = hook.readAsStringSync();
    expect(hookContent, contains('tool/ci.sh fast'));
    expect(hookContent, contains('main'));
    expect(hook.statSync().mode & 0x49, isNonZero);

    final File script = File('tool/ci.sh');
    expect(script.existsSync(), isTrue);
    final String content = script.readAsStringSync();
    expect(content, contains('fast)'));
    expect(content, contains('full)'));
    expect(content, contains('.fvmrc'));
    expect(content, contains('frameworkVersion'));
    expect(content, contains('--set-exit-if-changed'));
    expect(content, contains('format'));
    expect(content, contains('analyze --fatal-infos --fatal-warnings'));
    expect(content, contains('test integration_test'));
    expect(content, contains('build apk --release'));
    expect(content, contains('android.permission.INTERNET'));
    expect(script.statSync().mode & 0x49, isNonZero);
  });
}
