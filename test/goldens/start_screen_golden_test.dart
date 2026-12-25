import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../helpers/database_fixture.dart';
import '../helpers/golden_fonts.dart';

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('Start page golden with fixed month snapshot', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.ensureReady();
    final DbFixture fx = DbFixture(db);
    await fx.addAccount(
      id: 'giro',
      name: 'Girokonto',
      type: AccountType.asset,
      sortOrder: 0,
    );
    await fx.addAccount(
      id: 'card',
      name: 'Kreditkarte',
      type: AccountType.liability,
      sortOrder: 0,
    );
    await fx.addAccount(
      id: 'savings',
      name: 'Sparkonto',
      type: AccountType.asset,
      sortOrder: 1,
    );
    await fx.addCategory(id: 'food', name: 'Lebensmittel');
    await fx.addCategory(id: 'rent', name: 'Wohnen');
    await fx.addCategory(id: 'salary', name: 'Gehalt');
    await fx.addCategory(id: 'fun', name: 'Freizeit & Hobby');
    await fx.addBudget(
      categoryId: 'food',
      amountCents: 40000,
      effectiveMonth: '2026-11',
    );
    await fx.addTransaction(
      id: 'open-giro',
      type: TransactionType.adjustment,
      accountId: 'giro',
      amountCents: 285000,
      occurredAt: '2026-01-01T00:00',
      title: 'Anfangsbestand',
    );
    await fx.addTransaction(
      id: 'open-card',
      type: TransactionType.adjustment,
      accountId: 'card',
      amountCents: -42000,
      occurredAt: '2026-01-01T00:00',
      title: 'Anfangsbestand',
    );
    await fx.addTransaction(
      id: 'open-savings',
      type: TransactionType.adjustment,
      accountId: 'savings',
      amountCents: 150000,
      occurredAt: '2026-01-01T00:00',
      title: 'Anfangsbestand',
    );
    await fx.addTransaction(
      id: 'nov-income',
      type: TransactionType.income,
      accountId: 'giro',
      categoryId: 'salary',
      amountCents: 320000,
      occurredAt: '2026-11-05T09:00',
      title: 'Gehalt',
    );
    await fx.addTransaction(
      id: 'nov-rent',
      accountId: 'giro',
      categoryId: 'rent',
      amountCents: 95000,
      occurredAt: '2026-11-03T08:00',
      title: 'Miete',
    );
    await fx.addTransaction(
      id: 'dec-food',
      accountId: 'giro',
      categoryId: 'food',
      amountCents: 12450,
      occurredAt: '2026-12-10T18:15',
      title: 'Wocheneinkauf',
      payee: 'REWE',
    );
    await fx.addTransaction(
      id: 'dec-income',
      type: TransactionType.income,
      accountId: 'giro',
      categoryId: 'salary',
      amountCents: 320000,
      occurredAt: '2026-12-05T09:00',
      title: 'Gehalt',
    );
    await fx.addTransaction(
      id: 'dec-fun',
      accountId: 'card',
      categoryId: 'fun',
      amountCents: 3490,
      occurredAt: '2026-12-08T20:00',
      title: 'Kino',
    );
    await fx.addTransaction(
      id: 'dec-rent',
      accountId: 'giro',
      categoryId: 'rent',
      amountCents: 95000,
      occurredAt: '2026-12-03T08:00',
      title: 'Miete',
    );

    await pumpGoldenWidget(
      tester,
      StartScreen(clock: () => DateTime(2026, 12, 16, 12)),
      overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(StartScreen),
      matchesGoldenFile('start_page_light.png'),
    );
  });
}
