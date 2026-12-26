import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/features/reports/presentation/monthly_report_screen.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../helpers/database_fixture.dart';
import '../helpers/golden_fonts.dart';

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('Monthly report golden with fixed month and forecast', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.ensureReady();
    final DbFixture fx = DbFixture(db);
    await fx.addAccount(id: 'giro', name: 'Girokonto');
    await fx.addCategory(id: 'food', name: 'Lebensmittel');
    await fx.addCategory(id: 'rent', name: 'Wohnen');
    await fx.addCategory(id: 'salary', name: 'Gehalt');
    await fx.addTransaction(
      id: 'opening',
      type: TransactionType.adjustment,
      accountId: 'giro',
      amountCents: 100000,
      occurredAt: '2026-06-01T00:00',
      title: 'Anfangsbestand',
    );
    const List<String> months = <String>[
      '2026-07',
      '2026-08',
      '2026-09',
      '2026-10',
      '2026-11',
    ];
    for (final String month in months) {
      await fx.addTransaction(
        id: 'income-$month',
        type: TransactionType.income,
        accountId: 'giro',
        categoryId: 'salary',
        amountCents: 200000,
        occurredAt: '$month-05T10:00',
        title: 'Gehalt',
      );
      await fx.addTransaction(
        id: 'food-$month',
        accountId: 'giro',
        categoryId: 'food',
        amountCents: 30000,
        occurredAt: '$month-10T10:00',
        title: 'Einkauf',
      );
      await fx.addTransaction(
        id: 'rent-$month',
        accountId: 'giro',
        categoryId: 'rent',
        amountCents: 50000,
        occurredAt: '$month-02T10:00',
        title: 'Miete',
      );
    }
    await fx.addBudget(
      categoryId: 'food',
      amountCents: 100000,
      effectiveMonth: '2026-10',
    );
    await fx.addTransaction(
      id: 'nov-large-1',
      accountId: 'giro',
      categoryId: 'rent',
      amountCents: 120000,
      occurredAt: '2026-11-15T10:00',
      title: 'Winterdienst',
    );
    await fx.addTransaction(
      id: 'nov-large-2',
      accountId: 'giro',
      categoryId: 'food',
      amountCents: 60000,
      occurredAt: '2026-11-16T10:00',
      title: 'Großeinkauf',
    );

    await pumpGoldenWidget(
      tester,
      const MonthlyReportScreen(),
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        monthlyReportClockProvider.overrideWithValue(
          () => DateTime(2026, 12, 15, 12),
        ),
      ],
      size: const Size(430, 1760),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MonthlyReportScreen),
      matchesGoldenFile('monthly_report_light.png'),
    );
  });
}
