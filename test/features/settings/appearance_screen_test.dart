import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/errors/error_messages.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/data/user_preferences_repository_provider.dart';
import 'package:saldovo/features/settings/domain/user_preferences.dart';
import 'package:saldovo/features/settings/domain/user_preferences_repository.dart';
import 'package:saldovo/features/settings/presentation/appearance_screen.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';
import 'package:drift/native.dart';

import '../../helpers/pump_app.dart';

class FakePreferencesRepository implements UserPreferencesRepository {
  FakePreferencesRepository([this.stored = const UserPreferences()]);

  UserPreferences stored;
  bool failNextTheme = false;
  bool failNextText = false;
  int themeWrites = 0;
  int textWrites = 0;

  @override
  Future<UserPreferences> get() async => stored;

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    stored = stored.copyWith(onboardingCompleted: completed);
  }

  @override
  Future<void> setTextScale(double scale) async {
    textWrites++;
    if (failNextText) {
      failNextText = false;
      throw const StorageFailure();
    }
    stored = stored.copyWith(textScale: scale);
  }

  @override
  Future<void> setThemeMode(AppThemeMode mode) async {
    themeWrites++;
    if (failNextTheme) {
      failNextTheme = false;
      throw const StorageFailure();
    }
    stored = stored.copyWith(themeMode: mode);
  }
}

Finder _dockButton(String semanticsLabel) {
  return find.descendant(
    of: find.byType(SaldovoDock),
    matching: find.bySemanticsLabel(semanticsLabel),
  );
}

void main() {
  group('Appearance screen', () {
    testWidgets('applies and persists theme and text size immediately', (
      WidgetTester tester,
    ) async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final DriftUserPreferencesRepository repo =
          DriftUserPreferencesRepository(db);
      await repo.setThemeMode(AppThemeMode.dark);
      await repo.setTextScale(mediumTextScale);
      await repo.setOnboardingCompleted(true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            appDatabaseOpenerProvider.overrideWithValue(() async => db),
          ],
          child: const SaldovoApp(),
        ),
      );
      await tester.pumpAndSettle();
      final Element startElement = tester.element(find.byType(StartScreen));
      expect(Theme.of(startElement).brightness, Brightness.dark);
      expect(
        MediaQuery.textScalerOf(startElement).scale(10),
        closeTo(10 * mediumTextScale, 0.001),
      );

      await tester.tap(_dockButton('Mehr'));
      await tester.pumpAndSettle();
      final Finder appearanceRow = find.text('Design & Textgröße');
      await tester.ensureVisible(appearanceRow);
      await tester.pumpAndSettle();
      await tester.tap(appearanceRow);
      await tester.pumpAndSettle();
      expect(find.byType(AppearanceScreen), findsOneWidget);
      expect(
        tester.getSize(find.byType(SegmentedButton<AppThemeMode>)).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byType(SegmentedButton<double>)).height,
        greaterThanOrEqualTo(48),
      );
      final SemanticsHandle handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(find.text('Dunkel')),
        isSemantics(
          label: 'Dunkel',
          isButton: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('System')),
        isSemantics(
          label: 'System',
          isButton: true,
          isSelected: false,
          isInMutuallyExclusiveGroup: true,
        ),
      );

      await tester.tap(find.text('Hell'));
      await tester.pumpAndSettle();
      expect(Theme.of(startElement).brightness, Brightness.light);
      expect((await repo.get()).themeMode, AppThemeMode.light);
      expect(
        tester.getSemantics(find.text('Hell')),
        isSemantics(
          label: 'Hell',
          isButton: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );

      await tester.tap(find.text('Standard'));
      await tester.pumpAndSettle();
      expect(
        MediaQuery.textScalerOf(startElement).scale(10),
        closeTo(10, 0.001),
      );
      expect((await repo.get()).textScale, minTextScale);
      handle.dispose();
    });

    testWidgets('write failure reverts selection, shows banner and retries', (
      WidgetTester tester,
    ) async {
      final FakePreferencesRepository repo = FakePreferencesRepository();
      await pumpTestApp(
        tester,
        const AppearanceScreen(),
        overrides: <Override>[
          userPreferencesRepositoryProvider.overrideWithValue(repo),
        ],
      );
      await tester.pumpAndSettle();
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      final SemanticsHandle handle = tester.ensureSemantics();

      repo.failNextTheme = true;
      await tester.tap(find.text('Hell'));
      await tester.pumpAndSettle();
      expect(repo.themeWrites, 1);
      expect(repo.stored.themeMode, AppThemeMode.system);
      expect(
        tester.getSemantics(find.text('System')),
        isSemantics(
          label: 'System',
          isButton: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('Hell')),
        isSemantics(
          label: 'Hell',
          isButton: true,
          isSelected: false,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      expect(
        find.text(appErrorMessage(const StorageFailure(), l10n)),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(TextButton, l10n.actionRetry));
      await tester.pumpAndSettle();
      expect(repo.themeWrites, 2);
      expect(repo.stored.themeMode, AppThemeMode.light);
      expect(
        find.text(appErrorMessage(const StorageFailure(), l10n)),
        findsNothing,
      );
      expect(
        tester.getSemantics(find.text('Hell')),
        isSemantics(
          label: 'Hell',
          isButton: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );

      repo.failNextText = true;
      await tester.tap(find.text('Sehr groß'));
      await tester.pumpAndSettle();
      expect(repo.textWrites, 1);
      expect(repo.stored.textScale, minTextScale);
      expect(
        tester.getSemantics(find.text('Standard')),
        isSemantics(
          label: 'Standard',
          isButton: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      expect(
        find.text(appErrorMessage(const StorageFailure(), l10n)),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, l10n.actionRetry));
      await tester.pumpAndSettle();
      expect(repo.textWrites, 2);
      expect(repo.stored.textScale, largeTextScale);
      expect(
        tester.getSemantics(find.text('Sehr groß')),
        isSemantics(
          label: 'Sehr groß',
          isButton: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('reflows at 200 % text without clipping essential content', (
      WidgetTester tester,
    ) async {
      final FakePreferencesRepository repo = FakePreferencesRepository();
      await pumpTestApp(
        tester,
        const AppearanceScreen(),
        overrides: <Override>[
          userPreferencesRepositoryProvider.overrideWithValue(repo),
        ],
        textScale: 2.0,
        surfaceSize: const Size(320, 568),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      expect(find.text(l10n.appearanceThemeSystem), findsOneWidget);
      expect(find.text(l10n.appearanceTextSizeXLarge), findsOneWidget);
      await tester.ensureVisible(find.text(l10n.appearanceColorSchemeLine));
      await tester.pumpAndSettle();
      expect(find.text(l10n.appearanceColorSchemeLine), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
