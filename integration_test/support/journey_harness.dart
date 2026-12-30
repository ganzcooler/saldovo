// E2E journeys run with the modern integration_test + `flutter test` runner.
// No flutter_driver extension or test_driver script is registered by design.

import 'dart:io';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/features/accounts/presentation/account_queries.dart';
import 'package:saldovo/features/app_lock/presentation/app_lock_screen.dart';
import 'package:saldovo/features/categories/presentation/category_queries.dart';
import 'package:saldovo/features/onboarding/presentation/onboarding_welcome_screen.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';
import 'package:saldovo/features/transactions/presentation/ledger_refresh.dart';

/// Mutable clock for deterministic recurring, report, budget, lock and shell
/// journeys. The same instance is returned by a provider override.
class JourneyClock {
  JourneyClock(this.now);

  DateTime now;

  DateTime call() => now;

  void advance(Duration duration) {
    now = now.add(duration);
  }
}

/// Device-auth outcome queued for the local_auth channel mock.
enum JourneyAuthOutcome { success, cancel }

class JourneyHarness {
  JourneyHarness._(this.tester);

  final WidgetTester tester;

  late final Directory tempDir;
  late final Directory supportDir;
  late final Directory cacheDir;
  late final File databaseFile;
  ProviderContainer? _container;
  bool _disposed = false;

  final List<Uint8List> sharedBackupBytes = <Uint8List>[];
  final List<String> sharedBackupNames = <String>[];
  final List<String> sharedMimeTypes = <String>[];

  final List<_QueuedPick> _pickedFiles = <_QueuedPick>[];
  int _nextPickId = 0;
  final List<JourneyAuthOutcome> authOutcomes = <JourneyAuthOutcome>[];
  bool deviceLockAvailable = true;

  FilePickerPlatform? _previousFilePicker;
  PathProviderPlatform? _previousPathProvider;

  static const MethodChannel _shareChannel = MethodChannel(
    'dev.fluttercommunity.plus/share',
  );
  static const MethodChannel _packageInfoChannel = MethodChannel(
    'dev.fluttercommunity.plus/package_info',
  );
  static const MethodChannel _filePickerChannel = MethodChannel(
    'miguelruivo.flutter.plugins.filepicker',
    StandardMethodCodec(),
  );
  static const MethodChannel _legacyLocalAuthChannel = MethodChannel(
    'plugins.flutter.io/local_auth',
  );

  static const List<String> _localAuthPigeonMethods = <String>[
    'isDeviceSupported',
    'deviceCanSupportBiometrics',
    'stopAuthentication',
    'getEnrolledBiometrics',
    'authenticate',
  ];

  static String _pigeonChannel(String method) =>
      'dev.flutter.pigeon.local_auth_android.LocalAuthApi.$method';

  AppDatabase? get database {
    final ProviderContainer? existing = _container;
    if (existing != null) {
      try {
        return existing.read(databaseHolderProvider);
      } on Object {
        // Holder may not be attached while the tree is rebuilding.
      }
    }
    return null;
  }

  ProviderContainer get container {
    final ProviderContainer? existing = _container;
    if (existing != null) {
      return existing;
    }
    final ProviderContainer created = ProviderScope.containerOf(
      tester.element(find.byType(SaldovoApp)),
      listen: false,
    );
    _container = created;
    return created;
  }

  /// Installs platform-edge mocks, seeds a real file-backed database when
  /// requested, and launches the real [SaldovoApp].
  ///
  /// Platform fidelity notes:
  /// - file_picker: production [FilePickerAndroid] + mocked method channel
  ///   `miguelruivo.flutter.plugins.filepicker`.
  /// - local_auth: mocked Pigeon `BasicMessageChannel`s for Android
  ///   `LocalAuthAndroid` plus the legacy `plugins.flutter.io/local_auth`
  ///   method channel fallback.
  /// - share_plus and package_info_plus: mocked method channels.
  /// - path_provider: on Android path_provider_android 2.3.2 talks JNI/FFI, not
  ///   a method channel, so the test overrides [PathProviderPlatform] instance
  ///   to point the production database opener, restore file system and backup
  ///   temp store at the temporary test directories.
  /// - The database itself is opened, migrated and held by the production
  ///   bootstrap through [appDatabaseOpenerProvider] (no opener override).
  static Future<JourneyHarness> start(
    WidgetTester tester, {
    bool completedOnboarding = true,
    Future<void> Function(AppDatabase db)? seed,
    List<Override> overrides = const <Override>[],
    Map<String, Object> sharedPreferences = const <String, Object>{},
  }) async {
    final JourneyHarness harness = JourneyHarness._(tester);
    await tester.runAsync(() async {
      harness.tempDir = await Directory.systemTemp.createTemp(
        'saldovo-journey-',
      );
      harness.supportDir = Directory(p.join(harness.tempDir.path, 'support'))
        ..createSync(recursive: true);
      harness.cacheDir = Directory(p.join(harness.tempDir.path, 'cache'))
        ..createSync(recursive: true);
      harness.databaseFile = File(
        p.join(harness.supportDir.path, 'saldovo.sqlite'),
      );
    });

    addTearDown(harness.dispose);
    SharedPreferences.setMockInitialValues(sharedPreferences);
    harness._installPlatformMocks();

    // Pre-seed/reopen fixtures before the shell starts; onboarding-only tests
    // leave the file absent so production bootstrap creates schema v1 itself.
    if (seed != null || completedOnboarding) {
      await tester.runAsync(() async {
        final AppDatabase seedDb = AppDatabase.open(harness.databaseFile);
        await seedDb.ensureReady();
        if (completedOnboarding) {
          await DriftUserPreferencesRepository(seedDb)
              .setOnboardingCompleted(true);
        }
        if (seed != null) {
          await seed(seedDb);
        }
        await seedDb.close();
      });
    }

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: overrides,
        child: const SaldovoApp(),
      ),
    );

    await harness.waitForAny(<Finder>[
      find.byType(OnboardingWelcomeScreen),
      find.byType(StartScreen),
      find.byType(AppLockScreen),
    ]);
    harness._container = ProviderScope.containerOf(
      tester.element(find.byType(SaldovoApp)),
      listen: false,
    );
    return harness;
  }

  Future<T> dbOp<T>(Future<T> Function(AppDatabase db) action) async {
    final AppDatabase? active = database;
    if (active == null) {
      throw StateError('Journey database is not ready');
    }
    final T? result = await tester.runAsync(() => action(active));
    return result as T;
  }

  /// Bumps ledger-derived providers after a direct DB fixture mutation.
  void refreshLedger() {
    final ProviderContainer c = container;
    refreshLedgerAfterMutation(c);
    c.invalidate(allAccountsProvider);
    c.invalidate(allCategoriesProvider);
  }

  void queuePickedFile({required String name, required List<int> bytes}) {
    final Uint8List data = bytes is Uint8List
        ? bytes
        : Uint8List.fromList(bytes);
    _pickedFiles.add(_QueuedPick(name: name, bytes: data));
  }

  void queueSharedBackup() {
    if (sharedBackupBytes.isEmpty) {
      throw StateError('No backup has been shared yet');
    }
    queuePickedFile(
      name: sharedBackupNames.last,
      bytes: sharedBackupBytes.last,
    );
  }

  void _installPlatformMocks() {
    _previousFilePicker = FilePickerPlatform.instance;
    _previousPathProvider = PathProviderPlatform.instance;
    FilePickerPlatform.instance = FilePickerAndroid();
    PathProviderPlatform.instance = _JourneyPathProviderPlatform(
      supportDir: supportDir,
      cacheDir: cacheDir,
    );
    final TestDefaultBinaryMessenger messenger =
        tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_shareChannel, _handleShare);
    messenger.setMockMethodCallHandler(_packageInfoChannel, _handlePackageInfo);
    messenger.setMockMethodCallHandler(_filePickerChannel, _handleFilePicker);
    _installLocalAuthChannelMocks(messenger);
  }

  void _installLocalAuthChannelMocks(TestDefaultBinaryMessenger messenger) {
    const StandardMessageCodec standard = StandardMessageCodec();
    const _JourneyPigeonReplyCodec pigeon = _JourneyPigeonReplyCodec();

    messenger.setMockMessageHandler(
      _pigeonChannel('isDeviceSupported'),
      (ByteData? message) async =>
          standard.encodeMessage(<Object?>[deviceLockAvailable]),
    );
    messenger.setMockMessageHandler(
      _pigeonChannel('deviceCanSupportBiometrics'),
      (ByteData? message) async => standard.encodeMessage(<Object?>[false]),
    );
    messenger.setMockMessageHandler(
      _pigeonChannel('stopAuthentication'),
      (ByteData? message) async => standard.encodeMessage(<Object?>[true]),
    );
    messenger.setMockMessageHandler(
      _pigeonChannel('getEnrolledBiometrics'),
      (ByteData? message) async =>
          standard.encodeMessage(<Object?>[<Object?>[]]),
    );
    messenger.setMockMessageHandler(_pigeonChannel('authenticate'), (
      ByteData? message,
    ) async {
      final int code = _nextAuthOutcome() == JourneyAuthOutcome.success
          ? 0 // AuthResultCode.success
          : 2; // AuthResultCode.userCanceled
      return pigeon.encodeMessage(<Object?>[_JourneyAuthCodeResult(code)]);
    });

    messenger.setMockMethodCallHandler(_legacyLocalAuthChannel, (
      MethodCall call,
    ) async {
      switch (call.method) {
        case 'isDeviceSupported':
          return deviceLockAvailable;
        case 'authenticate':
          return _nextAuthOutcome() == JourneyAuthOutcome.success;
        case 'getAvailableBiometrics':
          return <String>[];
        case 'stopAuthentication':
          return true;
      }
      return null;
    });
  }

  JourneyAuthOutcome _nextAuthOutcome() {
    return authOutcomes.isNotEmpty
        ? authOutcomes.removeAt(0)
        : JourneyAuthOutcome.success;
  }

  Future<Object?> _handlePackageInfo(MethodCall call) async {
    if (call.method != 'getAll') {
      return null;
    }
    return <String, Object?>{
      'appName': 'Saldovo',
      'packageName': 'de.saldovo.app',
      'version': '1.0.0',
      'buildNumber': '1',
      'buildSignature': '',
    };
  }

  Future<Object?> _handleFilePicker(MethodCall call) async {
    switch (call.method) {
      case 'retrieveLostData':
        return null;
      case 'clear':
      case 'releaseSafGrant':
        return null;
      case 'any':
      case 'media':
      case 'image':
      case 'video':
      case 'audio':
      case 'custom':
        break;
      default:
        // Save-stream/SAF helpers are not used by the journeys.
        return null;
    }
    if (_pickedFiles.isEmpty) {
      return <Object?>[];
    }
    final _QueuedPick next = _pickedFiles.removeAt(0);
    final File file = File(
      p.join(cacheDir.path, 'picked-${_nextPickId++}.bin'),
    );
    await file.parent.create(recursive: true);
    await file.writeAsBytes(next.bytes, flush: true);
    return <Object?>[
      <String, Object?>{
        'path': file.path,
        'name': next.name,
        'size': next.bytes.length,
        'safHandle': <String, Object?>{
          'uri':
              'content://de.saldovo.journey/${Uri.encodeComponent(next.name)}',
          'access': 'readOnly',
        },
      },
    ];
  }

  Future<Object?> _handleShare(MethodCall call) async {
    if (call.method != 'share') {
      return null;
    }
    final Map<Object?, Object?> args =
        (call.arguments as Map<Object?, Object?>?) ?? <Object?, Object?>{};
    final List<Object?> paths =
        (args['paths'] as List<Object?>?) ?? const <Object?>[];
    final List<Object?> mimeTypes =
        (args['mimeTypes'] as List<Object?>?) ?? const <Object?>[];
    for (int i = 0; i < paths.length; i++) {
      final Object? rawPath = paths[i];
      if (rawPath is! String) {
        continue;
      }
      final File file = File(rawPath);
      if (await file.exists()) {
        sharedBackupBytes.add(await file.readAsBytes());
        sharedBackupNames.add(p.basename(rawPath));
      }
      if (i < mimeTypes.length && mimeTypes[i] is String) {
        sharedMimeTypes.add(mimeTypes[i]! as String);
      }
    }
    return 'success';
  }

  void _restorePlatformMocks() {
    final TestDefaultBinaryMessenger messenger =
        tester.binding.defaultBinaryMessenger;
    final FilePickerPlatform? previousFilePicker = _previousFilePicker;
    if (previousFilePicker != null) {
      FilePickerPlatform.instance = previousFilePicker;
    }
    final PathProviderPlatform? previousPathProvider = _previousPathProvider;
    if (previousPathProvider != null) {
      PathProviderPlatform.instance = previousPathProvider;
    }
    messenger.setMockMethodCallHandler(_shareChannel, null);
    messenger.setMockMethodCallHandler(_packageInfoChannel, null);
    messenger.setMockMethodCallHandler(_filePickerChannel, null);
    messenger.setMockMethodCallHandler(_legacyLocalAuthChannel, null);
    for (final String method in _localAuthPigeonMethods) {
      messenger.setMockMessageHandler(_pigeonChannel(method), null);
    }
  }

  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _restorePlatformMocks();
    final AppDatabase? active = database;
    if (active != null) {
      try {
        await active.close();
      } on Object {
        // Restore may already have closed a replaced database.
      }
    }
    try {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    } on Object {
      // Best effort temp cleanup.
    }
  }

  /// Pumps frames and real asynchronous work in small increments. This keeps
  /// real file/isolate I/O progressing under both host tests and a device.
  Future<void> pump({int cycles = 6}) async {
    for (int i = 0; i < cycles; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
  }

  Future<void> waitFor(
    Finder finder, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    await waitForAny(<Finder>[finder], timeout: timeout);
  }

  Future<void> waitForAny(
    List<Finder> finders, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final Stopwatch watch = Stopwatch()..start();
    while (!finders.any((Finder f) => f.evaluate().isNotEmpty)) {
      if (watch.elapsed > timeout) {
        throw TestFailure(
          'Timed out after $timeout waiting for one of: $finders',
        );
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
  }

  Future<void> waitForGone(
    Finder finder, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final Stopwatch watch = Stopwatch()..start();
    while (finder.evaluate().isNotEmpty) {
      if (watch.elapsed > timeout) {
        throw TestFailure('Timed out after $timeout waiting for $finder gone');
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
  }

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await pump(cycles: 2);
    await tester.tap(finder);
    await pump();
  }

  Future<void> enterText(Finder finder, String text) async {
    await tester.ensureVisible(finder);
    await pump(cycles: 2);
    await tester.enterText(finder, text);
    await pump(cycles: 2);
  }

  Future<void> lifecycle(AppLifecycleState state) async {
    tester.binding.handleAppLifecycleStateChanged(state);
    // The binding disables frame scheduling while paused; pumping here would
    // block a live test until a real platform resume arrives. The test calls
    // resumed right after advancing its clock, which re-enables frames.
    if (!tester.binding.framesEnabled) {
      return;
    }
    await pump(cycles: 2);
  }
}

class _QueuedPick {
  const _QueuedPick({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// PathProviderPlatform implementation used because path_provider_android
/// resolves directories through JNI/FFI rather than a mockable method channel.
class _JourneyPathProviderPlatform extends PathProviderPlatform {
  _JourneyPathProviderPlatform({
    required this.supportDir,
    required this.cacheDir,
  });

  final Directory supportDir;
  final Directory cacheDir;

  @override
  Future<String?> getTemporaryPath() async => cacheDir.path;

  @override
  Future<String?> getApplicationSupportPath() async => supportDir.path;

  @override
  Future<String?> getApplicationDocumentsPath() async => supportDir.path;

  @override
  Future<String?> getApplicationCachePath() async => cacheDir.path;
}

/// Minimal Pigeon-compatible reply encoding for local_auth_android:
/// type 129 = AuthResultCode enum, type 132 = AuthResult.
class _JourneyAuthCode {
  const _JourneyAuthCode(this.index);

  final int index;
}

class _JourneyAuthCodeResult {
  const _JourneyAuthCodeResult(this.codeIndex);

  final int codeIndex;
}

class _JourneyPigeonReplyCodec extends StandardMessageCodec {
  const _JourneyPigeonReplyCodec();

  @override
  void writeValue(WriteBuffer buffer, Object? value) {
    if (value is _JourneyAuthCode) {
      buffer.putUint8(129);
      writeValue(buffer, value.index);
    } else if (value is _JourneyAuthCodeResult) {
      buffer.putUint8(132);
      writeValue(buffer, <Object?>[_JourneyAuthCode(value.codeIndex), null]);
    } else {
      super.writeValue(buffer, value);
    }
  }
}
