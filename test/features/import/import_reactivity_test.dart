import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show QueryRow;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/l10n/l10n.dart';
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
import '../../helpers/interaction_helpers.dart';

Future<void> _waitUntil(
  WidgetTester tester,
  bool Function() condition, {
  required String description,
  Duration timeout = const Duration(seconds: 90),
}) async {
  final Stopwatch watch = Stopwatch()..start();
  while (!condition()) {
    if (watch.elapsed > timeout) {
      fail('Timed out waiting for $description');
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 25));
  }
  await tester.pump();
}

Future<void> _tapWithoutSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'large 5k CSV import through the real isolate/commit wizard refreshes '
    'Start and the transaction list reactively',
    (WidgetTester tester) async {
      const int rowCount = 5000;
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ensureReady();
      final DbFixture fx = DbFixture(db);
      await fx.addAccount(id: 'acc', name: 'Girokonto');
      await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);

      final DateTime today = DateTime.now();
      final DateTime earlier = today.subtract(const Duration(days: 40));
      String formatDay(DateTime date) =>
          '${date.day.toString().padLeft(2, '0')}.'
          '${date.month.toString().padLeft(2, '0')}.'
          '${date.year.toString().padLeft(4, '0')}';
      final String todayText = formatDay(today);
      final String earlierText = formatDay(earlier);
      final StringBuffer csv = StringBuffer('Datum;Betrag;Bezeichnung\n');
      for (int i = 0; i < rowCount; i++) {
        final bool last = i == rowCount - 1;
        final String title = last ? 'Letzte Buchung' : 'Posten $i';
        csv.writeln('${last ? todayText : earlierText};-1,00;$title');
      }
      final FakeCsvFilePicker picker = FakeCsvFilePicker()
        ..nextFile = CsvPickedFile(
          fileName: 'gross.csv',
          bytes: Uint8List.fromList(utf8.encode(csv.toString())),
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

      await tapAndSettle(tester, dockTab(l10n.tabMore));
      expect(find.byType(MoreScreen), findsOneWidget);
      await tapAndSettle(tester, find.text(l10n.moreCsvImport));
      expect(find.byType(ImportHistoryScreen), findsOneWidget);
      await _tapWithoutSettle(
        tester,
        find.byKey(const ValueKey<String>('import-select-file')),
      );
      await _waitUntil(
        tester,
        () => find.byType(ImportWizardScreen).evaluate().isNotEmpty,
        description: 'import wizard',
      );
      await _waitUntil(
        tester,
        () => find
            .byKey(const ValueKey<String>('import-raw-preview-table'))
            .evaluate()
            .isNotEmpty,
        description: 'large file layout preview',
      );

      await tapAndSettle(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _waitUntil(
        tester,
        () => find
            .byKey(const ValueKey<String>('import-account-option-acc'))
            .evaluate()
            .isNotEmpty,
        description: 'account step',
      );
      await _tapWithoutSettle(
        tester,
        find.byKey(const ValueKey<String>('import-account-option-acc')),
      );
      await _tapWithoutSettle(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _waitUntil(
        tester,
        () => find
            .byKey(const ValueKey<String>('import-interpreted-preview-table'))
            .evaluate()
            .isNotEmpty,
        description: 'mapping preview',
      );
      await _tapWithoutSettle(
        tester,
        find.byKey(const ValueKey<String>('import-next-button')),
      );
      await _waitUntil(tester, () {
        final Finder button = find.byKey(
          const ValueKey<String>('import-import-button'),
        );
        if (button.evaluate().isEmpty) {
          return false;
        }
        return tester.widget<FilledButton>(button).onPressed != null;
      }, description: 'large review validation');
      await _tapWithoutSettle(
        tester,
        find.byKey(const ValueKey<String>('import-import-button')),
      );
      await _waitUntil(
        tester,
        () => find.text(l10n.importResultTitle).evaluate().isNotEmpty,
        description: 'large import commit result',
      );

      final QueryRow countRow = await db
          .customSelect(
            'SELECT COUNT(*) AS c FROM transactions '
            "WHERE deleted_at IS NULL AND import_batch_id IS NOT NULL",
          )
          .getSingle();
      expect(countRow.read<int>('c'), rowCount);

      await tapAndSettle(
        tester,
        find.byKey(const ValueKey<String>('import-result-finish')),
      );
      expect(find.byType(ImportHistoryScreen), findsOneWidget);

      // Leave the import history and More hub back to the shell.
      await tapAndSettle(tester, find.byTooltip(l10n.actionBack));
      expect(find.byType(MoreScreen), findsOneWidget);
      await _tapWithoutSettle(tester, find.byTooltip(l10n.actionBack));
      await _waitUntil(
        tester,
        () => find.byType(StartScreen).evaluate().isNotEmpty,
        description: 'start screen after import',
      );
      await _waitUntil(
        tester,
        () => find.text('Letzte Buchung').evaluate().isNotEmpty,
        description: 'reactively refreshed Start page',
      );

      await tapAndSettle(tester, dockTab(l10n.tabTransactions));
      expect(find.byType(TransactionsScreen), findsOneWidget);
      await _waitUntil(
        tester,
        () => find.text('Letzte Buchung').evaluate().isNotEmpty,
        description: 'reactively refreshed transaction list',
      );
    },
  );
}
