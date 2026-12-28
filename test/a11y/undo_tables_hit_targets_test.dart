import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/theme/app_tokens.dart';
import 'package:saldovo/core/widgets/app_tappable.dart';
import 'package:saldovo/features/accounts/data/account_repository_provider.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/categories/data/category_repository_provider.dart';
import 'package:saldovo/features/categories/domain/category.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/import/domain/csv_layout.dart';
import 'package:saldovo/features/import/domain/csv_models.dart';
import 'package:saldovo/features/import/domain/csv_validation.dart';
import 'package:saldovo/features/import/presentation/import_wizard_widgets.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/data/transaction_repository_provider.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/presentation/transactions_screen.dart';

import '../helpers/database_fixture.dart';
import '../helpers/pump_app.dart';

void main() {
  testWidgets(
    'import preview tables expose semantic cells with column labels',
    (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final Uint8List bytes = Uint8List.fromList(
        utf8.encode('Datum;Betrag;Bezeichnung\n01.12.2026;-4,50;Kaffee\n'),
      );
      final CsvParsedLayout layout = buildCsvParsedLayout(
        bytes,
        const CsvParseConfig(),
      );
      await pumpTestApp(tester, ImportRawPreviewTable(layout: layout));
      expect(find.bySemanticsLabel('Datum: 01.12.2026'), findsOneWidget);
      expect(find.bySemanticsLabel('Betrag: -4,50'), findsOneWidget);
      expect(find.bySemanticsLabel('Bezeichnung: Kaffee'), findsOneWidget);
      expect(find.bySemanticsLabel('Zeile: 2'), findsOneWidget);

      await pumpTestApp(
        tester,
        const ImportInterpretedPreviewTable(
          rows: <CsvValidatedRow>[
            CsvValidatedRow(
              recordIndex: 0,
              rowNumber: 2,
              rawExcerpt: '01.12.2026;-4,50;Kaffee',
              state: CsvRowState.valid,
              problems: <CsvRowProblem>[],
              date: '2026-12-01',
              type: TransactionType.expense,
              amountCents: 450,
              title: 'Kaffee',
              payee: 'REWE',
            ),
          ],
          categories: <Category>[],
          categoryOverrides: <int, String?>{},
        ),
      );
      expect(find.bySemanticsLabel('Datum: 2026-12-01'), findsOneWidget);
      expect(find.bySemanticsLabel('-4,50 €'), findsNothing);
      expect(find.bySemanticsLabel('Bezeichnung: Kaffee'), findsOneWidget);
      expect(find.bySemanticsLabel('Empfänger: REWE'), findsOneWidget);
      semantics.dispose();
    },
  );

  testWidgets(
    'accessible undo snackbar persists, exposes a focusable Undo button and '
    'restores the booking after the normal 5 s window',
    (WidgetTester tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ensureReady();
      final DbFixture fx = DbFixture(db);
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        id: 'e1',
        accountId: 'a',
        amountCents: 1000,
        occurredAt: '2026-12-18T10:00',
        title: 'Kaffee',
      );
      final DriftTransactionRepository transactions =
          DriftTransactionRepository(db);
      await pumpTestApp(
        tester,
        TransactionsScreen(clock: () => DateTime(2026, 12, 18, 12)),
        overrides: <Override>[
          transactionRepositoryProvider.overrideWithValue(transactions),
          accountRepositoryProvider.overrideWithValue(
            DriftAccountRepository(db, transactions: transactions),
          ),
          categoryRepositoryProvider.overrideWithValue(
            DriftCategoryRepository(db),
          ),
        ],
      );
      await tester.pumpAndSettle();
      final SemanticsHandle semantics = tester.ensureSemantics();

      await tester.tap(
        find.byKey(const ValueKey<String>('transaction-row-e1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('transaction-detail-delete')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byType(SnackBarAction), findsOneWidget);
      expect(tester.widget<SnackBar>(find.byType(SnackBar)).persist, isTrue);
      expect(
        tester.getSemantics(find.text('Rückgängig')),
        isSemantics(label: 'Rückgängig', isButton: true, hasTapAction: true),
      );
      await tester.pump(const Duration(seconds: 6));
      expect(find.byType(SnackBar), findsOneWidget);
      await tester.tap(find.text('Rückgängig'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('transaction-row-e1')),
        findsOneWidget,
      );
      semantics.dispose();
    },
  );

  testWidgets('primary tappables and buttons keep at least 48 dp targets', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.ensureReady();
    final DbFixture fx = DbFixture(db);
    await fx.addAccount(id: 'a', name: 'Girokonto');
    await fx.addCategory(id: 'c', name: 'Lebensmittel');
    await fx.addTransaction(
      id: 't',
      accountId: 'a',
      categoryId: 'c',
      amountCents: 1234,
      occurredAt: '2026-12-10T10:00',
      title: 'Einkauf',
    );
    await pumpTestApp(
      tester,
      TransactionsScreen(clock: () => DateTime(2026, 12, 18, 12)),
      overrides: <Override>[
        transactionRepositoryProvider.overrideWithValue(
          DriftTransactionRepository(db),
        ),
        accountRepositoryProvider.overrideWithValue(
          DriftAccountRepository(
            db,
            transactions: DriftTransactionRepository(db),
          ),
        ),
        categoryRepositoryProvider.overrideWithValue(
          DriftCategoryRepository(db),
        ),
      ],
    );
    await tester.pumpAndSettle();
    final Iterable<Element> targets = <Element>[
      ...find.byType(AppTappable).evaluate(),
      ...find.byType(FilledButton).evaluate(),
      ...find.byType(OutlinedButton).evaluate(),
      ...find.byType(TextButton).evaluate(),
      ...find.byType(IconButton).evaluate(),
    ];
    expect(targets, isNotEmpty);
    for (final Element element in targets) {
      final Size size = tester.getSize(
        find.byElementPredicate((Element candidate) => candidate == element),
      );
      expect(
        size.width,
        greaterThanOrEqualTo(SaldovoSizes.minTouchTarget - 0.01),
      );
      expect(
        size.height,
        greaterThanOrEqualTo(SaldovoSizes.minTouchTarget - 0.01),
      );
    }
  });
}
