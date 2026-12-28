import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

Iterable<File> _dartFiles(Directory dir) sync* {
  for (final FileSystemEntity entity in dir.listSync(recursive: true)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      yield entity;
    }
  }
}

String _stripXmlComments(String xml) =>
    xml.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

void main() {
  test('GPL-3.0 license and bundled in-app license notices are present', () {
    final String license = _read('LICENSE');
    expect(license, contains('GNU GENERAL PUBLIC LICENSE'));
    expect(license, contains('Version 3, 29 June 2007'));
    final File bundled = File('assets/licenses/GPL-3.0.txt');
    expect(bundled.existsSync(), isTrue);
    expect(bundled.readAsStringSync(), license);
    final String pubspec = _read('pubspec.yaml');
    expect(pubspec, contains('assets/licenses/GPL-3.0.txt'));
    expect(
      _read('lib/features/settings/data/flutter_license_repository.dart'),
      contains("assets/licenses/GPL-3.0.txt"),
    );
    expect(
      _read('lib/core/l10n/app_de.arb'),
      contains('"moreLicenseValue": "GPL-3.0"'),
    );
  });

  test('no telemetry, analytics or network dependencies/APIs exist', () {
    final String pubspec = _read('pubspec.yaml');
    for (final String forbidden in <String>[
      'firebase',
      'sentry',
      'amplitude',
      'mixpanel',
      'telemetry',
      'analytics',
      'http:',
      'dio:',
      'graphql',
      'web_socket_channel',
      'url_launcher',
      'webview_flutter',
      'connectivity_plus',
    ]) {
      final RegExp dependency = RegExp(
        '^\\s*$forbidden',
        multiLine: true,
        caseSensitive: false,
      );
      expect(pubspec, isNot(matches(dependency)), reason: forbidden);
    }
    final RegExp networkApi = RegExp(
      r'\b(HttpClient|HttpServer|ServerSocket|WebSocket|RawDatagramSocket|'
      r'InternetAddress|NetworkInterface|dart:html|package:http/)',
    );
    for (final File file in _dartFiles(Directory('lib'))) {
      final List<String> lines = file.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        final String line = lines[i].trim();
        if (line.startsWith('//') || line.startsWith('*')) {
          continue;
        }
        expect(
          networkApi.hasMatch(line),
          isFalse,
          reason: '${file.path}:${i + 1}: $line',
        );
      }
    }
    final String manifest = _read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, isNot(contains('android.permission.INTERNET')));
    for (final String manifestPath in <String>[
      'android/app/src/debug/AndroidManifest.xml',
      'android/app/src/profile/AndroidManifest.xml',
    ]) {
      expect(
        _read(manifestPath),
        contains('android.permission.INTERNET'),
        reason: manifestPath,
      );
    }
  });

  test('privacy content covers local data, no telemetry and security', () {
    final String arb = _read('lib/core/l10n/app_de.arb');
    expect(arb, contains('Alle Daten bleiben lokal'));
    expect(arb, contains('Keine Telemetrie'));
    expect(arb, contains('FLAG_SECURE'));
    expect(arb, contains('Argon2id und AES-256-GCM'));
    expect(arb, contains('Keine Cloud'));
    expect(
      _read('lib/features/settings/presentation/privacy_screen.dart'),
      contains('privacyLocalTitle'),
    );
  });

  test('branding has no custom splash screen, legacy icons or app font', () {
    final String pubspec = _read('pubspec.yaml');
    expect(pubspec, isNot(contains('flutter_native_splash')));
    expect(pubspec, isNot(contains('native_splash')));
    expect(pubspec, isNot(contains('\n  fonts:')));
    final String launch = _stripXmlComments(
      _read('android/app/src/main/res/drawable/launch_background.xml'),
    );
    expect(launch, isNot(contains('<bitmap')));
    expect(
      File('android/app/src/main/res/drawable/launch_image.png').existsSync(),
      isFalse,
    );
    expect(File('assets/branding/saldovo_app_icon.png').existsSync(), isTrue);
    const String res = 'android/app/src/main/res';
    expect(Directory('$res/mipmap-hdpi').existsSync(), isFalse);
    expect(Directory('$res/mipmap-xhdpi').existsSync(), isFalse);
    final String v26 = _read('$res/mipmap-anydpi-v26/ic_launcher.xml');
    expect(v26, isNot(contains('<monochrome')));
    final String v33 = _read('$res/mipmap-anydpi-v33/ic_launcher.xml');
    expect(v33, contains('<monochrome'));
    final String foreground = _read('$res/drawable/ic_launcher_foreground.xml');
    expect(foreground, contains('android:fillColor="#F5F2EB"'));
    expect(
      _read('$res/drawable/ic_launcher_monochrome.xml'),
      contains('android:fillColor="#FFFFFFFF"'),
    );
  });

  test('release documentation exists for gates and measurements', () {
    for (final String path in <String>[
      'docs/accessibility-matrix.md',
      'docs/error-injection-matrix.md',
      'docs/measurements.md',
      'docs/release-checklist.md',
    ]) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });
}
