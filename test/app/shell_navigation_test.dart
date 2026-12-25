import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/logging/app_logger.dart';
import 'package:saldovo/core/router/router.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/theme/app_text_scaler.dart';
import 'package:saldovo/features/accounts/presentation/accounts_screen.dart';
import 'package:saldovo/features/app_lock/presentation/app_lock_settings_screen.dart';
import 'package:saldovo/features/backup/presentation/backup_create_screen.dart';
import 'package:saldovo/features/backup/presentation/backup_restore_screen.dart';
import 'package:saldovo/features/budgets/presentation/budgets_screen.dart';
import 'package:saldovo/features/categories/presentation/categories_screen.dart';
import 'package:saldovo/features/data_reset/presentation/data_reset_screen.dart';
import 'package:saldovo/features/import/presentation/import_history_screen.dart';
import 'package:saldovo/features/recurring/presentation/recurring_rules_screen.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/domain/user_preferences.dart';
import 'package:saldovo/features/settings/presentation/appearance_controller.dart';
import 'package:saldovo/features/reports/presentation/reports_screen.dart';
import 'package:saldovo/features/settings/presentation/appearance_screen.dart';
import 'package:saldovo/features/settings/presentation/diagnostics_screen.dart';
import 'package:saldovo/features/settings/presentation/more_entry.dart';
import 'package:saldovo/features/settings/presentation/more_screen.dart';
import 'package:saldovo/features/settings/presentation/open_source_licenses_screen.dart';
import 'package:saldovo/features/settings/presentation/privacy_screen.dart';
import 'package:saldovo/core/widgets/app_screen_scaffold.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';
import 'package:saldovo/features/transactions/presentation/capture_screen.dart';
import 'package:saldovo/features/transactions/presentation/transactions_screen.dart';

Future<void> _pumpApp(WidgetTester tester, {GoRouter? router}) async {
  final AppDatabase db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appDatabaseOpenerProvider.overrideWithValue(() async => db)],
      child: SaldovoApp(router: router),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _dockButton(String semanticsLabel) {
  return find.descendant(
    of: find.byType(SaldovoDock),
    matching: find.bySemanticsLabel(semanticsLabel),
  );
}

void main() {
  testWidgets('shell shows five slots and starts on Start', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await _pumpApp(tester);

    expect(find.byType(SaldovoDock), findsOneWidget);
    expect(find.byType(StartScreen), findsOneWidget);
    expect(find.byType(TransactionsScreen), findsNothing);
    expect(find.byType(ReportsScreen), findsNothing);

    expect(
      tester.getSemantics(_dockButton('Start')),
      isSemantics(
        label: 'Start',
        isButton: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(_dockButton('Buchungen')),
      isSemantics(label: 'Buchungen', isButton: true, isSelected: false),
    );
    expect(
      tester.getSemantics(_dockButton('Buchung erfassen')),
      isSemantics(
        label: 'Buchung erfassen',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(_dockButton('Auswertungen')),
      isSemantics(label: 'Auswertungen', isButton: true, isSelected: false),
    );
    expect(
      tester.getSemantics(_dockButton('Mehr')),
      isSemantics(label: 'Mehr', isButton: true),
    );
    handle.dispose();
  });

  testWidgets('three main tabs keep their state across switches', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await _pumpApp(tester);

    final Element startElement = tester.element(find.byType(StartScreen));
    await tester.tap(_dockButton('Buchungen'));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionsScreen), findsOneWidget);
    expect(
      tester.getSemantics(
        find.descendant(
          of: find.byType(AppScreenScaffold),
          matching: find.text('Buchungen'),
        ),
      ),
      isSemantics(label: 'Buchungen', isHeader: true, isFocused: true),
    );
    expect(
      tester.getSemantics(_dockButton('Buchungen')),
      isSemantics(label: 'Buchungen', isButton: true, isSelected: true),
    );
    expect(
      tester.getSemantics(_dockButton('Start')),
      isSemantics(label: 'Start', isButton: true, isSelected: false),
    );
    expect(
      tester.element(find.byType(StartScreen, skipOffstage: false)),
      same(startElement),
    );

    final Element transactionsElement = tester.element(
      find.byType(TransactionsScreen),
    );
    await tester.tap(_dockButton('Auswertungen'));
    await tester.pumpAndSettle();
    expect(find.byType(ReportsScreen), findsOneWidget);
    expect(
      tester.getSemantics(_dockButton('Auswertungen')),
      isSemantics(label: 'Auswertungen', isButton: true, isSelected: true),
    );
    expect(
      tester.element(find.byType(TransactionsScreen, skipOffstage: false)),
      same(transactionsElement),
    );

    await tester.tap(_dockButton('Start'));
    await tester.pumpAndSettle();
    expect(find.byType(StartScreen), findsOneWidget);
    expect(tester.element(find.byType(StartScreen)), same(startElement));
    handle.dispose();
  });

  testWidgets('capture opens as full-screen modal over the root navigator', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await _pumpApp(tester);

    await tester.tap(_dockButton('Buchung erfassen'));
    await tester.pumpAndSettle();
    expect(find.byType(CaptureScreen), findsOneWidget);
    expect(find.byType(SaldovoDock), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Schließen')),
      isSemantics(label: 'Schließen', isButton: true),
    );

    await tester.tap(find.bySemanticsLabel('Schließen'));
    await tester.pumpAndSettle();
    expect(find.byType(CaptureScreen), findsNothing);
    expect(find.byType(StartScreen), findsOneWidget);
    handle.dispose();
  });

  testWidgets('More hub lists all groups and entries never dead-end', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await _pumpApp(tester);

    await tester.tap(_dockButton('Mehr'));
    await tester.pumpAndSettle();
    expect(find.byType(MoreScreen), findsOneWidget);

    for (final String group in <String>[
      'VERWALTEN',
      'SICHERHEIT',
      'DATEN',
      'DARSTELLUNG',
      'ÜBER',
    ]) {
      expect(find.text(group), findsOneWidget);
    }

    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    expect(find.text(l10n.moreLastBackupNone), findsOneWidget);
    expect(find.text(l10n.moreAutoBackupDetail), findsOneWidget);
    expect(find.text(l10n.moreColorSchemeValue), findsOneWidget);

    for (final MoreEntry entry in MoreEntry.values) {
      final String title = entry.title(l10n);
      final Finder row = find.text(title);
      expect(row, findsWidgets, reason: 'entry $entry missing in More hub');
      await tester.ensureVisible(row.first);
      await tester.pumpAndSettle();
      await tester.tap(row.first);
      await tester.pumpAndSettle();
      expect(find.byType(MoreScreen), findsNothing);
      if (entry == MoreEntry.accounts) {
        expect(find.byType(AccountsScreen), findsOneWidget);
        expect(find.text(l10n.accountsTitle), findsWidgets);
      } else if (entry == MoreEntry.categories) {
        expect(find.byType(CategoriesScreen), findsOneWidget);
        expect(find.text(l10n.categoriesTitle), findsWidgets);
      } else if (entry == MoreEntry.budgets) {
        expect(find.byType(BudgetsScreen), findsOneWidget);
        expect(find.text(l10n.budgetsTitle), findsWidgets);
      } else if (entry == MoreEntry.recurring) {
        expect(find.byType(RecurringRulesScreen), findsOneWidget);
        expect(find.text(l10n.recurringTitle), findsWidgets);
      } else if (entry == MoreEntry.csvImport) {
        expect(find.byType(ImportHistoryScreen), findsOneWidget);
        expect(find.text(l10n.importTitle), findsWidgets);
      } else if (entry == MoreEntry.appearance) {
        expect(find.byType(AppearanceScreen), findsOneWidget);
        expect(find.text(l10n.appearanceTitle), findsOneWidget);
      } else if (entry == MoreEntry.appLock) {
        expect(find.byType(AppLockSettingsScreen), findsOneWidget);
        expect(find.text(l10n.moreAppLock), findsWidgets);
      } else if (entry == MoreEntry.createBackup) {
        expect(find.byType(BackupCreateScreen), findsOneWidget);
        expect(find.text(l10n.backupCreateTitle), findsWidgets);
      } else if (entry == MoreEntry.restoreBackup) {
        expect(find.byType(BackupRestoreScreen), findsOneWidget);
        expect(find.text(l10n.restoreTitle), findsWidgets);
      } else if (entry == MoreEntry.deleteAllData) {
        expect(find.byType(DataResetScreen), findsOneWidget);
        expect(find.text(l10n.dataResetTitle), findsWidgets);
      } else if (entry == MoreEntry.openSource) {
        expect(find.byType(OpenSourceLicensesScreen), findsOneWidget);
        expect(find.text(l10n.moreOpenSource), findsWidgets);
      } else if (entry == MoreEntry.privacy) {
        expect(find.byType(PrivacyScreen), findsOneWidget);
        expect(find.text(l10n.morePrivacy), findsWidgets);
      } else if (entry == MoreEntry.diagnostics) {
        expect(find.byType(DiagnosticsScreen), findsOneWidget);
        expect(find.text(l10n.moreDiagnostics), findsWidgets);
      } else {
        expect(find.text(l10n.placeholderTitle), findsOneWidget);
      }

      await tester.tap(find.bySemanticsLabel('Zurück'));
      await tester.pumpAndSettle();
      expect(find.byType(MoreScreen), findsOneWidget);
    }

    await tester.tap(find.bySemanticsLabel('Zurück'));
    await tester.pumpAndSettle();
    expect(find.byType(StartScreen), findsOneWidget);
    handle.dispose();
  });

  testWidgets('last error logged before opening Diagnostics is shown there', (
    WidgetTester tester,
  ) async {
    AppLogging.configureConsole(writer: (String line) {});
    addTearDown(AppLogging.resetForTesting);
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);
    final GoRouter router = createAppRouter(initialLocation: '/start');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseOpenerProvider.overrideWithValue(() async => db),
        ],
        child: SaldovoApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    AppLogger('test').error(
      'event.before.diagnostics',
      error: Exception('Konto Geheim 123,45 €'),
    );
    await tester.pump();
    router.go('/more/entry/diagnostics');
    await tester.pumpAndSettle();

    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    final SemanticsHandle handle = tester.ensureSemantics();
    expect(
      find.bySemanticsLabel('${l10n.diagnosticsLastErrorLabel}, _Exception'),
      findsOneWidget,
    );
    expect(find.textContaining('Geheim'), findsNothing);
    expect(find.textContaining('123,45'), findsNothing);
    handle.dispose();
  });

  testWidgets('invalid More entry path shows NotFound instead of throwing', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      router: createAppRouter(initialLocation: '/more/entry/unknown'),
    );
    expect(find.text('Nicht gefunden'), findsWidgets);
    await tester.tap(find.text('Zur Startseite'));
    await tester.pumpAndSettle();
    expect(find.byType(StartScreen), findsOneWidget);
  });

  testWidgets('unknown routes show NotFound with a way home', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, router: createAppRouter(initialLocation: '/nope'));
    expect(find.text('Nicht gefunden'), findsWidgets);
    await tester.tap(find.text('Zur Startseite'));
    await tester.pumpAndSettle();
    expect(find.byType(StartScreen), findsOneWidget);
  });

  testWidgets('app text-size preset scales text dynamically', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final Element startElement = tester.element(find.byType(StartScreen));
    expect(MediaQuery.textScalerOf(startElement).scale(10), closeTo(10, 0.001));

    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(SaldovoApp)),
      listen: false,
    );
    await container
        .read(appearanceControllerProvider.notifier)
        .setTextScale(largeTextScale);
    await tester.pumpAndSettle();
    expect(
      MediaQuery.textScalerOf(startElement).scale(10),
      closeTo(10 * largeTextScale, 0.001),
    );
    expect(MediaQuery.textScalerOf(startElement), isA<AppTextScaler>());
  });

  testWidgets('shell and More hub reflow at 200 % text and in landscape', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final SemanticsHandle handle = tester.ensureSemantics();
    await _pumpApp(tester);
    expect(tester.takeException(), isNull);
    for (final String label in <String>[
      'Start',
      'Buchungen',
      'Erfassen',
      'Auswertungen',
      'Mehr',
    ]) {
      final Text text = tester.widget<Text>(
        find.descendant(
          of: find.byType(SaldovoDock),
          matching: find.text(label),
        ),
      );
      expect(text.maxLines, isNull, reason: '$label must wrap, not clip');
    }
    await tester.tap(_dockButton('Mehr'));
    await tester.pumpAndSettle();
    expect(find.byType(MoreScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.bySemanticsLabel('Zurück'));
    await tester.pumpAndSettle();

    // Landscape must stay usable (no orientation lock, no overflow).
    await tester.binding.setSurfaceSize(const Size(800, 400));
    await tester.pumpAndSettle();
    expect(find.byType(StartScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(_dockButton('Buchungen'));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('theme follows system brightness with fixed tokens', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await _pumpApp(tester);
    final ThemeData theme = Theme.of(tester.element(find.byType(StartScreen)));
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, const Color(0xFF9ED2B7));
  });
}
