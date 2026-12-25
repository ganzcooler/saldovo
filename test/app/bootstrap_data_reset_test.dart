import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/diagnostics/diagnostics_exporter.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/app_lock/presentation/app_lock_controller.dart';
import 'package:saldovo/features/backup/data/restore_file_system.dart';
import 'package:saldovo/features/data_reset/data/data_reset_providers.dart';
import 'package:saldovo/features/data_reset/data/device_data_reset_store.dart';
import 'package:saldovo/features/data_reset/presentation/data_reset_failure_screen.dart';
import 'package:saldovo/features/data_reset/presentation/data_reset_progress_screen.dart';
import 'package:saldovo/features/onboarding/presentation/onboarding_welcome_screen.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/domain/user_preferences.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';

import '../helpers/data_reset_fakes.dart';
import '../helpers/database_fixture.dart';

class _FakeDiagnosticsExporter implements DiagnosticsExporter {
  int calls = 0;
  Object? lastError;

  @override
  Future<String> export({Object? lastError}) async {
    calls++;
    this.lastError = lastError;
    return '/tmp/diagnostics.txt';
  }
}

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  int maxPumps = 250,
}) async {
  for (int i = 0; i < maxPumps && !condition(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(condition(), isTrue);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
    'pending reset resumes before shell or onboarding, shows blocking '
    'progress, and clears the marker before onboarding starts',
    (WidgetTester tester) async {
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      await SharedPreferences.getInstance();
      SharedPreferences.setMockInitialValues(<String, Object>{
        'reset_pending': true,
        'app_lock_enabled': true,
        'app_lock_timeout_seconds': 300,
        'last_backup_at': '2026-12-20T10:00:00.000Z',
      });
      final AppDatabase oldDb = AppDatabase(NativeDatabase.memory());
      addTearDown(oldDb.close);
      final AppDatabase freshDb = AppDatabase(NativeDatabase.memory());
      addTearDown(freshDb.close);
      int openerCalls = 0;
      final Completer<void> gate = Completer<void>();
      final FakeDataResetRunner runner = FakeDataResetRunner()
        ..gate = gate
        ..gateOnCall = 1
        ..onReset = (int call) async {
          final SharedPreferences preferences =
              await SharedPreferences.getInstance();
          await preferences.clear();
          return freshDb;
        };

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: <Override>[
            appDatabaseOpenerProvider.overrideWithValue(() async {
              openerCalls++;
              return oldDb;
            }),
            dataResetRunnerProvider.overrideWithValue(runner),
          ],
          child: const SaldovoApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      expect(runner.calls, 1);
      expect(openerCalls, 0);
      expect(find.byType(DataResetProgressScreen), findsOneWidget);
      expect(find.byType(StartScreen), findsNothing);
      expect(find.byType(OnboardingWelcomeScreen), findsNothing);
      expect(find.byTooltip(l10n.actionBack), findsNothing);
      expect(find.text(l10n.actionCancel), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(DataResetProgressScreen), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);
      expect(find.byType(StartScreen), findsNothing);
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      expect(preferences.getKeys(), isEmpty);
      expect(
        (await DriftUserPreferencesRepository(
          freshDb,
        ).get()).onboardingCompleted,
        isFalse,
      );
      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(SaldovoApp)),
      );
      expect(
        container.read(appLockControllerProvider).settings.enabled,
        isFalse,
      );
      expect(container.read(appLockControllerProvider).locked, isFalse);

      await tester.ensureVisible(find.text(l10n.onboardingSkip));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.onboardingSkip));
      await tester.pumpAndSettle();
      expect(find.byType(StartScreen), findsOneWidget);
    },
  );

  testWidgets(
    'startup continuation really deletes old database, settings, logs, cache '
    'and restore artifacts and opens a fresh database',
    (WidgetTester tester) async {
      final Directory support = Directory.systemTemp.createTempSync(
        'saldovo-bootstrap-reset-support-',
      );
      final Directory temp = Directory.systemTemp.createTempSync(
        'saldovo-bootstrap-reset-temp-',
      );
      addTearDown(() {
        for (final Directory dir in <Directory>[support, temp]) {
          if (dir.existsSync()) {
            dir.deleteSync(recursive: true);
          }
        }
      });
      final File liveFile = File(p.join(support.path, 'saldovo.sqlite'));
      final AppDatabase oldDb = AppDatabase(NativeDatabase(liveFile));
      await oldDb.ensureReady();
      await DbFixture(oldDb).addAccount(name: 'Altes Konto');
      await DriftUserPreferencesRepository(oldDb)
          .setThemeMode(AppThemeMode.dark);
      await DriftUserPreferencesRepository(oldDb).setOnboardingCompleted(true);
      await oldDb.close();
      await SharedPreferences.getInstance();
      SharedPreferences.setMockInitialValues(<String, Object>{
        'reset_pending': true,
        'app_lock_enabled': true,
        'app_lock_timeout_seconds': 300,
        'biometric_enabled': true,
        'last_backup_at': '2026-12-20T10:00:00.000Z',
      });
      final RestorePaths paths = RestorePaths.inDirectory(support.path);
      for (final String path in <String>[
        paths.staged,
        '${paths.staged}-wal',
        paths.backup,
        paths.journal,
      ]) {
        File(path).writeAsStringSync('artifact');
      }
      final Directory logs = Directory(p.join(support.path, 'logs'))
        ..createSync(recursive: true);
      File(p.join(logs.path, 'saldovo-0.log')).writeAsStringSync('log');
      final Directory backups = Directory(p.join(temp.path, 'backups'))
        ..createSync(recursive: true);
      File(p.join(backups.path, 'backup.saldovo')).writeAsStringSync('backup');

      final List<AppDatabase> opened = <AppDatabase>[];
      addTearDown(() async {
        for (final AppDatabase database in opened) {
          try {
            await database.close();
          } on Object {
            // Already closed by reset/teardown.
          }
        }
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            dataResetStoreProvider.overrideWithValue(
              DeviceDataResetStore(
                supportDirectory: () async => support,
                temporaryDirectory: () async => temp,
              ),
            ),
            appDatabaseOpenerProvider.overrideWithValue(() async {
              final AppDatabase database = AppDatabase(
                NativeDatabase(liveFile),
              );
              opened.add(database);
              return database;
            }),
          ],
          child: const SaldovoApp(),
        ),
      );
      await _pumpUntil(
        tester,
        () => find.byType(OnboardingWelcomeScreen).evaluate().isNotEmpty,
      );

      expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);
      expect(find.byType(StartScreen), findsNothing);
      expect(opened, hasLength(1));
      final AppDatabase fresh = opened.single;
      expect(await fresh.select(fresh.accounts).get(), isEmpty);
      expect(await fresh.select(fresh.categories).get(), isEmpty);
      expect(await fresh.select(fresh.transactions).get(), isEmpty);
      expect(
        (await DriftUserPreferencesRepository(fresh).get()).onboardingCompleted,
        isFalse,
      );
      expect(
        await fresh
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'table' "
              "AND name = 'transactions_fts'",
            )
            .get(),
        hasLength(1),
      );
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      expect(preferences.getKeys(), isEmpty);
      for (final String path in <String>[
        paths.staged,
        '${paths.staged}-wal',
        paths.backup,
        paths.journal,
        p.join(support.path, 'logs'),
        p.join(temp.path, 'backups'),
      ]) {
        expect(
          FileSystemEntity.typeSync(path),
          FileSystemEntityType.notFound,
          reason: path,
        );
      }
    },
  );

  testWidgets(
    'failed startup reset blocks with failure page, idempotent retry and '
    'diagnostics, and never shows onboarding early',
    (WidgetTester tester) async {
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      await SharedPreferences.getInstance();
      SharedPreferences.setMockInitialValues(<String, Object>{
        'reset_pending': true,
      });
      final AppDatabase oldDb = AppDatabase(NativeDatabase.memory());
      addTearDown(oldDb.close);
      final AppDatabase freshDb = AppDatabase(NativeDatabase.memory());
      addTearDown(freshDb.close);
      final FakeDataResetRunner runner = FakeDataResetRunner()
        ..errors.addAll(<Object>[
          const StorageFailure(),
          const StorageFailure(),
        ])
        ..onReset = (int call) async {
          final SharedPreferences preferences =
              await SharedPreferences.getInstance();
          await preferences.clear();
          return freshDb;
        };
      final _FakeDiagnosticsExporter exporter = _FakeDiagnosticsExporter();

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: <Override>[
            appDatabaseOpenerProvider.overrideWithValue(() async => oldDb),
            dataResetRunnerProvider.overrideWithValue(runner),
            diagnosticsExporterProvider.overrideWithValue(exporter),
          ],
          child: const SaldovoApp(),
        ),
      );
      await _pumpUntil(
        tester,
        () => find.byType(DataResetFailureScreen).evaluate().isNotEmpty,
      );

      expect(find.byType(DataResetFailureScreen), findsOneWidget);
      expect(find.text(l10n.dataResetFailureTitle), findsOneWidget);
      expect(find.byType(OnboardingWelcomeScreen), findsNothing);
      expect(find.byType(StartScreen), findsNothing);
      expect(runner.calls, 1);
      SharedPreferences preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool('reset_pending'), isTrue);

      await tester.tap(
        find.byKey(const ValueKey<String>('data-reset-diagnostics')),
      );
      await tester.pumpAndSettle();
      expect(exporter.calls, 1);
      expect(exporter.lastError, isA<StorageFailure>());
      expect(find.text(l10n.bootstrapDiagnosticsExported), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('data-reset-retry')));
      await tester.pumpAndSettle();
      expect(runner.calls, 2);
      expect(find.byType(DataResetFailureScreen), findsOneWidget);
      expect(find.byType(OnboardingWelcomeScreen), findsNothing);
      preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool('reset_pending'), isTrue);

      await tester.tap(find.byKey(const ValueKey<String>('data-reset-retry')));
      await tester.pumpAndSettle();
      expect(runner.calls, 3);
      expect(find.byType(DataResetFailureScreen), findsNothing);
      expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);
      expect(find.byType(StartScreen), findsNothing);
      preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool('reset_pending'), isNull);
    },
  );
}
