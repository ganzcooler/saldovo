import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/app/bootstrap/bootstrap_controller.dart';
import 'package:saldovo/app/bootstrap/bootstrap_state.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/diagnostics/diagnostics_exporter.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/errors/error_messages.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/settings/data/user_preferences_repository_provider.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/domain/user_preferences.dart';
import 'package:saldovo/features/settings/domain/user_preferences_repository.dart';
import 'package:saldovo/features/settings/presentation/appearance_controller.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';

import '../../helpers/database_fixture.dart';

class ControlledPreferencesRepository implements UserPreferencesRepository {
  ControlledPreferencesRepository(this.completer);

  final Completer<UserPreferences> completer;
  int updates = 0;

  @override
  Future<UserPreferences> get() => completer.future;

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    updates++;
  }

  @override
  Future<void> setTextScale(double scale) async {
    updates++;
  }

  @override
  Future<void> setThemeMode(AppThemeMode mode) async {
    updates++;
  }
}

class FakeDiagnosticsExporter implements DiagnosticsExporter {
  int calls = 0;
  Object? lastError;

  @override
  Future<String> export({Object? lastError}) async {
    calls++;
    this.lastError = lastError;
    return '/tmp/export.txt';
  }
}

class FlakyDiagnosticsExporter implements DiagnosticsExporter {
  int calls = 0;

  @override
  Future<String> export({Object? lastError}) async {
    calls++;
    if (calls == 1) {
      throw const StorageFailure();
    }
    return '/tmp/export.txt';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bootstrap passes through starting -> locked -> ready and hydrates '
      'preferences', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final Completer<UserPreferences> completer = Completer<UserPreferences>();
    final ControlledPreferencesRepository preferences =
        ControlledPreferencesRepository(completer);
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        appDatabaseOpenerProvider.overrideWithValue(() async => db),
        userPreferencesRepositoryProvider.overrideWithValue(preferences),
      ],
    );
    addTearDown(container.dispose);
    final List<BootstrapStage> stages = <BootstrapStage>[];
    container.listen(bootstrapControllerProvider, (
      BootstrapState? previous,
      BootstrapState next,
    ) {
      stages.add(next.stage);
    }, fireImmediately: true);

    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(bootstrapControllerProvider).stage,
      BootstrapStage.locked,
    );
    expect(stages.first, BootstrapStage.starting);

    completer.complete(
      const UserPreferences(
        themeMode: AppThemeMode.dark,
        textScale: mediumTextScale,
        onboardingCompleted: false,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(bootstrapControllerProvider).stage,
      BootstrapStage.ready,
    );
    expect(stages, <BootstrapStage>[
      BootstrapStage.starting,
      BootstrapStage.locked,
      BootstrapStage.ready,
    ]);
    final AppearanceState appearance = container.read(
      appearanceControllerProvider,
    );
    expect(appearance.themeMode, AppThemeMode.dark);
    expect(appearance.textScale, mediumTextScale);
  });

  test('bootstrap triggers recurring catch-up after becoming ready', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final DbFixture fx = DbFixture(db);
    final String accountId = (await fx.addAccount(name: 'Girokonto')).id;
    final String categoryId = (await fx.addCategory(name: 'Wohnen')).id;
    await fx.addRecurringRule(
      accountId: accountId,
      categoryId: categoryId,
      startDate: '2020-01-31',
      anchorMonth: 1,
      anchorDay: 31,
      nextDueDate: '2020-01-31',
      endDate: '2020-01-31',
    );
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        appDatabaseOpenerProvider.overrideWithValue(() async => db),
        userPreferencesRepositoryProvider.overrideWithValue(
          DriftUserPreferencesRepository(db),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(bootstrapControllerProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(
      container.read(bootstrapControllerProvider).stage,
      BootstrapStage.ready,
    );
    final rows = await db
        .customSelect('SELECT COUNT(*) AS c FROM transactions')
        .getSingle();
    expect(rows.read<int>('c'), 1);
  });

  testWidgets('bootstrap failure screen has retry and diagnostics export but '
      'no reset/restore entry or raw data', (WidgetTester tester) async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final FakeDiagnosticsExporter exporter = FakeDiagnosticsExporter();
    int attempts = 0;
    final Completer<UserPreferences> prefs = Completer<UserPreferences>()
      ..complete(const UserPreferences(onboardingCompleted: true));
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          appDatabaseOpenerProvider.overrideWithValue(() async {
            attempts++;
            if (attempts == 1) {
              throw Exception('Konto Geheim 123,45 €');
            }
            return db;
          }),
          diagnosticsExporterProvider.overrideWithValue(exporter),
          userPreferencesRepositoryProvider.overrideWithValue(
            ControlledPreferencesRepository(prefs),
          ),
        ],
        child: const SaldovoApp(),
      ),
    );
    await tester.pumpAndSettle();

    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    expect(find.text(l10n.bootstrapFailureTitle), findsOneWidget);
    expect(find.text(l10n.actionRetry), findsOneWidget);
    expect(find.text(l10n.bootstrapExportDiagnostics), findsOneWidget);
    expect(find.text(l10n.moreDeleteAllData), findsNothing);
    expect(find.text(l10n.moreRestoreBackup), findsNothing);
    expect(find.textContaining('Geheim'), findsNothing);
    expect(find.textContaining('123,45'), findsNothing);

    await tester.tap(find.text(l10n.bootstrapExportDiagnostics));
    await tester.pumpAndSettle();
    expect(exporter.calls, 1);
    expect(exporter.lastError, isNotNull);
    expect(find.text(l10n.bootstrapDiagnosticsExported), findsOneWidget);

    await tester.tap(find.text(l10n.actionRetry));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byType(StartScreen), findsOneWidget);
  });

  testWidgets('bootstrap diagnostics export failure shows persistent banner '
      'with retry', (WidgetTester tester) async {
    final FlakyDiagnosticsExporter exporter = FlakyDiagnosticsExporter();
    final Completer<UserPreferences> prefs = Completer<UserPreferences>()
      ..complete(const UserPreferences());
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          appDatabaseOpenerProvider.overrideWithValue(() async {
            throw Exception('db failure');
          }),
          diagnosticsExporterProvider.overrideWithValue(exporter),
          userPreferencesRepositoryProvider.overrideWithValue(
            ControlledPreferencesRepository(prefs),
          ),
        ],
        child: const SaldovoApp(),
      ),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );

    await tester.tap(find.text(l10n.bootstrapExportDiagnostics));
    await tester.pumpAndSettle();
    expect(
      find.text(appErrorMessage(const StorageFailure(), l10n)),
      findsOneWidget,
    );
    expect(find.text(l10n.actionRetry), findsWidgets);

    await tester.tap(find.widgetWithText(TextButton, l10n.actionRetry));
    await tester.pumpAndSettle();
    expect(exporter.calls, 2);
    expect(
      find.text(appErrorMessage(const StorageFailure(), l10n)),
      findsNothing,
    );
    expect(find.text(l10n.bootstrapDiagnosticsExported), findsOneWidget);
  });
}
