import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/features/transactions/presentation/capture_screen.dart';

import '../helpers/database_fixture.dart';
import '../helpers/golden_fonts.dart';

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('Capture page golden with amount-first form', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.ensureReady();
    final DbFixture fx = DbFixture(db);
    await fx.addAccount(id: 'giro', name: 'Girokonto');
    await fx.addCategory(id: 'food', name: 'Lebensmittel');
    await fx.addTransaction(
      id: 'history',
      accountId: 'giro',
      categoryId: 'food',
      amountCents: 890,
      occurredAt: '2026-12-08T12:00',
      title: 'Kaffee',
      payee: 'Bäckerei',
    );

    await pumpGoldenWidget(
      tester,
      CaptureScreen(clock: () => DateTime(2026, 12, 16, 12)),
      overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('capture-amount-field')),
      '12,50',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('capture-title-field')),
      'Kaffee',
    );
    await tester.pump();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(CaptureScreen),
      matchesGoldenFile('capture_light.png'),
    );
  });
}
