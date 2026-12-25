import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/import/data/csv_file_picker_provider.dart';
import 'package:saldovo/features/import/domain/csv_models.dart';
import 'package:saldovo/features/import/presentation/import_history_screen.dart';
import 'package:saldovo/features/import/presentation/import_wizard_screen.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/presentation/more_screen.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';
import 'package:saldovo/features/transactions/presentation/transactions_screen.dart';

import '../../helpers/database_fixture.dart';
import '../../helpers/fake_csv_file_picker.dart';

Finder _dock(String label) => find.descendant(
  of: find.byType(SaldovoDock),
  matching: find.bySemanticsLabel(label),
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'CSV commit refreshes Start and list reactively after returning to the '
    'shell',
    (WidgetTester tester) async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ensureReady();
      final DbFixture fx = DbFixture(db);
      await fx.addAccount(id: 'acc', name: 'Girokonto');
      await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);
      final FakeCsvFilePicker picker = FakeCsvFilePicker()
        ..nextFile = CsvPickedFile(
          fileName: 'umsatz.csv',
          bytes: Uint8List.fromList(
            utf8.encode('Datum;Betrag;Bezeichnung\n01.12.2026;-4,50;Kaffee\n'),
          ),
        );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            appDatabaseOpenerProvider.overrideWithValue(() async => db),
            csvFilePickerProvider.overrideWithValue(picker),
          ],
          child: const SaldovoApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StartScreen), findsOneWidget);
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );

      await _tap(tester, _dock(l10n.tabMore));
      expect(find.byType(MoreScreen), findsOneWidget);
      await _tap(tester, find.text(l10n.moreCsvImport));
      expect(find.byType(ImportHistoryScreen), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-select-file')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ImportWizardScreen), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-account-option-acc')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-import-button')),
      );
      expect(find.text(l10n.importResultTitle), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('import-result-finish')),
      );
      expect(find.byType(ImportHistoryScreen), findsOneWidget);

      // Leave the import history and More hub back to the shell.
      await _tap(tester, find.byTooltip(l10n.actionBack));
      expect(find.byType(MoreScreen), findsOneWidget);
      await _tap(tester, find.byTooltip(l10n.actionBack));
      expect(find.byType(StartScreen), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Kaffee'), findsWidgets);

      await _tap(tester, _dock(l10n.tabTransactions));
      expect(find.byType(TransactionsScreen), findsOneWidget);
      expect(find.text('Kaffee'), findsWidgets);
    },
  );
}
