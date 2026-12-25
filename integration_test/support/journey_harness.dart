import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/app_info/app_info.dart';
import 'package:saldovo/core/app_info/app_info_providers.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/accounts/presentation/account_queries.dart';
import 'package:saldovo/features/app_lock/presentation/app_lock_screen.dart';
import 'package:saldovo/features/backup/data/backup_providers.dart';
import 'package:saldovo/features/backup/data/device_backup_temp_store.dart';
import 'package:saldovo/features/backup/data/restore_file_system.dart';
import 'package:saldovo/features/categories/presentation/category_queries.dart';
import 'package:saldovo/features/onboarding/presentation/onboarding_welcome_screen.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';
import 'package:saldovo/features/transactions/presentation/ledger_refresh.dart';

/// Mutable clock for deterministic recurring, report, budget and app-lock
/// journeys. The same instance is returned by a provider override.
class JourneyClock {
  JourneyClock(this.now);

  DateTime now;

  DateTime call() => now;

  void advance(Duration duration) {
    now = now.add(duration);
  }
}

/// Platform-edge outcome queued for the local_auth platform mock.
enum JourneyAuthOutcome {
  success,
  cancel,
  lockout,
  noDeviceCredential,
  noBiometricHardware,
}

class JourneyHarness {
  JourneyHarness._(this.tester);

  final WidgetTester tester;

  late final Directory tempDir;
  late final Directory supportDir;
  late final Directory cacheDir;
  late final File databaseFile;
  AppDatabase? _primaryDatabase;
  ProviderContainer? _container;
  bool _disposed = false;

  final List<Uint8List> sharedBackupBytes = <Uint8List>[];
  final List<String> sharedBackupNames = <String>[];
  final List<String> sharedMimeTypes = <String>[];
  bool shareDismissed = false;

  final List<PickedPlatformFile> _pickedFiles = <PickedPlatformFile>[];
  final List<JourneyAuthOutcome> authOutcomes = <JourneyAuthOutcome>[];
  bool deviceLockAvailable = true;

  FilePickerPlatform? _previousFilePicker;
  LocalAuthPlatform? _previousLocalAuth;

  static const MethodChannel _shareChannel = MethodChannel(
    'dev.fluttercommunity.plus/share',
  );

  AppDatabase? get database {
    final ProviderContainer? existing = _container;
    if (existing != null) {
      try {
        final AppDatabase? active = existing.read(databaseHolderProvider);
        if (active != null) {
          return active;
        }
      } on Object {
        // Fall back to the primary database while the tree is rebuilding.
      }
    }
    return _primaryDatabase;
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

  /// Opens a real file-backed database in a temporary directory, optionally
  /// seeds it, installs platform-edge mocks and launches the real [SaldovoApp].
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
      final AppDatabase db = AppDatabase.open(harness.databaseFile);
      await db.ensureReady();
      if (completedOnboarding) {
        await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);
      }
      if (seed != null) {
        await seed(db);
      }
      harness._primaryDatabase = db;
    });

    addTearDown(harness.dispose);
    SharedPreferences.setMockInitialValues(sharedPreferences);
    harness._installPlatformMocks();

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: <Override>[
          appDatabaseOpenerProvider.overrideWithValue(
            () async => harness.database!,
          ),
          backupTempStoreProvider.overrideWithValue(
            DeviceBackupTempStore(
              temporaryDirectory: () async => harness.cacheDir,
            ),
          ),
          restoreFileSystemProvider.overrideWithValue(
            RestoreFileSystem(supportDirectory: () async => harness.supportDir),
          ),
          appInfoReaderProvider.overrideWithValue(const _StaticAppInfoReader()),
          ...overrides,
        ],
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

  /// Resolves [testMain] after loading the German localizations.
  Future<AppLocalizations> l10n() =>
      AppLocalizations.delegate.load(const Locale('de'));

  Future<T> dbOp<T>(Future<T> Function(AppDatabase db) action) async {
    final T? result = await tester.runAsync(() => action(database!));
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
    _pickedFiles.add(PickedPlatformFile(name: name, bytes: data));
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
    _previousLocalAuth = LocalAuthPlatform.instance;
    FilePickerPlatform.instance = _JourneyFilePickerPlatform(this);
    LocalAuthPlatform.instance = _JourneyLocalAuthPlatform(this);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _shareChannel,
      _handleShare,
    );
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
    return shareDismissed ? '' : 'success';
  }

  void _restorePlatformMocks() {
    final FilePickerPlatform? previousFilePicker = _previousFilePicker;
    if (previousFilePicker != null) {
      FilePickerPlatform.instance = previousFilePicker;
    }
    final LocalAuthPlatform? previousLocalAuth = _previousLocalAuth;
    if (previousLocalAuth != null) {
      LocalAuthPlatform.instance = previousLocalAuth;
    }
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _shareChannel,
      null,
    );
  }

  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _restorePlatformMocks();
    final List<AppDatabase> databases = <AppDatabase>[];
    final AppDatabase? primary = _primaryDatabase;
    if (primary != null) {
      databases.add(primary);
    }
    final ProviderContainer? container = _container;
    if (container != null) {
      try {
        final AppDatabase? active = container.read(databaseHolderProvider);
        if (active != null && !databases.contains(active)) {
          databases.add(active);
        }
      } on Object {
        // Database holder may already be disposed.
      }
    }
    for (final AppDatabase db in databases) {
      try {
        await db.close();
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
    await pump(cycles: 2);
  }
}

class PickedPlatformFile {
  const PickedPlatformFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

base class _MemoryPlatformFile extends PlatformFile {
  _MemoryPlatformFile({required this.name, required this.bytes})
    : uri = Uri.parse(
        'content://de.saldovo.journey/${Uri.encodeComponent(name)}',
      );

  @override
  final String name;

  @override
  final Uri uri;

  final Uint8List bytes;

  @override
  Never get xFile => throw UnimplementedError('xFile is not used in tests');

  @override
  int? lengthSync() => bytes.length;

  @override
  Future<int?> length() async => bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => bytes;

  @override
  Stream<Uint8List> readAsByteStream() async* {
    const int chunkSize = 64 * 1024;
    for (int start = 0; start < bytes.length; start += chunkSize) {
      final int end = start + chunkSize < bytes.length
          ? start + chunkSize
          : bytes.length;
      yield Uint8List.sublistView(bytes, start, end);
    }
  }
}

class _JourneyFilePickerPlatform extends FilePickerPlatform {
  _JourneyFilePickerPlatform(this._harness);

  final JourneyHarness _harness;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    void Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    if (_harness._pickedFiles.isEmpty) {
      return null;
    }
    final PickedPlatformFile next = _harness._pickedFiles.removeAt(0);
    return _MemoryPlatformFile(name: next.name, bytes: next.bytes);
  }
}

class _JourneyLocalAuthPlatform extends LocalAuthPlatform {
  _JourneyLocalAuthPlatform(this._harness);

  final JourneyHarness _harness;

  @override
  Future<bool> isDeviceSupported() async => _harness.deviceLockAvailable;

  @override
  Future<bool> deviceSupportsBiometrics() async => false;

  @override
  Future<List<BiometricType>> getEnrolledBiometrics() async =>
      const <BiometricType>[];

  @override
  Future<bool> stopAuthentication() async => true;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async {
    final JourneyAuthOutcome outcome = _harness.authOutcomes.isNotEmpty
        ? _harness.authOutcomes.removeAt(0)
        : JourneyAuthOutcome.success;
    return switch (outcome) {
      JourneyAuthOutcome.success => true,
      JourneyAuthOutcome.cancel => false,
      JourneyAuthOutcome.lockout => throw const LocalAuthException(
        code: LocalAuthExceptionCode.temporaryLockout,
      ),
      JourneyAuthOutcome.noDeviceCredential => throw const LocalAuthException(
        code: LocalAuthExceptionCode.noCredentialsSet,
      ),
      JourneyAuthOutcome.noBiometricHardware => throw const LocalAuthException(
        code: LocalAuthExceptionCode.noBiometricHardware,
      ),
    };
  }
}

class _StaticAppInfoReader implements AppInfoReader {
  const _StaticAppInfoReader();

  @override
  Future<AppInfo> read() async =>
      const AppInfo(version: '1.0.0', buildNumber: 1);
}
