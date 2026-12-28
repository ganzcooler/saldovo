import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/theme/app_text_scaler.dart';
import 'package:saldovo/features/reports/presentation/monthly_report_screen.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/presentation/capture_screen.dart';

import '../helpers/database_fixture.dart';
import '../helpers/pump_app.dart';

void _expectNoClipping(WidgetTester tester, Finder finder, String reason) {
  final Iterable<RenderParagraph> paragraphs = tester
      .renderObjectList<RenderParagraph>(finder)
      .toList();
  expect(paragraphs, isNotEmpty, reason: reason);
  for (final RenderParagraph paragraph in paragraphs) {
    expect(paragraph.didExceedMaxLines, isFalse, reason: reason);
  }
}

Future<AppDatabase> _seedDatabase() async {
  final AppDatabase db = AppDatabase(NativeDatabase.memory());
  await db.ensureReady();
  final DbFixture fx = DbFixture(db);
  await fx.addAccount(id: 'giro', name: 'Girokonto');
  await fx.addCategory(id: 'food', name: 'Lebensmittel');
  await fx.addCategory(id: 'salary', name: 'Gehalt');
  await fx.addTransaction(
    id: 'opening',
    type: TransactionType.adjustment,
    accountId: 'giro',
    amountCents: 100000,
    occurredAt: '2026-06-01T00:00',
    title: 'Anfangsbestand',
  );
  await fx.addBudget(
    categoryId: 'food',
    amountCents: 50000,
    effectiveMonth: '2026-11',
  );
  for (final String month in <String>[
    '2026-07',
    '2026-08',
    '2026-09',
    '2026-10',
    '2026-11',
  ]) {
    await fx.addTransaction(
      id: 'income-$month',
      type: TransactionType.income,
      accountId: 'giro',
      categoryId: 'salary',
      amountCents: 250000,
      occurredAt: '$month-05T10:00',
      title: 'Gehalt',
    );
    await fx.addTransaction(
      id: 'expense-$month',
      accountId: 'giro',
      categoryId: 'food',
      amountCents: 40000,
      occurredAt: '$month-10T10:00',
      title: 'Einkauf',
    );
  }
  await fx.addTransaction(
    id: 'dec-income',
    type: TransactionType.income,
    accountId: 'giro',
    categoryId: 'salary',
    amountCents: 250000,
    occurredAt: '2026-12-05T10:00',
    title: 'Gehalt',
  );
  await fx.addTransaction(
    id: 'dec-expense',
    accountId: 'giro',
    categoryId: 'food',
    amountCents: 123456,
    occurredAt: '2026-12-10T10:00',
    title: 'Wocheneinkauf',
  );
  return db;
}

List<(String, TextScaler)> _scales() {
  return <(String, TextScaler)>[
    ('100 %', const TextScaler.linear(1.0)),
    ('112 %', const TextScaler.linear(1.12)),
    ('124 %', const TextScaler.linear(1.24)),
    (
      'system 200 % capped with 124 % preset',
      const AppTextScaler(system: TextScaler.linear(2.0), preset: 1.24),
    ),
  ];
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = await _seedDatabase();
  });

  tearDown(() => db.close());

  for (final (String label, TextScaler scaler) in _scales()) {
    testWidgets('Start page at $label has no clipped essential content', (
      WidgetTester tester,
    ) async {
      await pumpTestApp(
        tester,
        StartScreen(clock: () => DateTime(2026, 12, 16, 12)),
        overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
        textScaler: scaler,
        surfaceSize: const Size(320, 640),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      _expectNoClipping(
        tester,
        find.byKey(const ValueKey<String>('start-hero-amount')),
        'hero amount',
      );
      _expectNoClipping(tester, find.text('Cashflow'), 'hero badge');
      _expectNoClipping(tester, find.text('Girokonto'), 'account label');
      expect(
        find.byKey(const ValueKey<String>('start-scroll')),
        findsOneWidget,
      );
    });

    testWidgets('Capture and inline errors at $label stay visible', (
      WidgetTester tester,
    ) async {
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      await pumpTestApp(
        tester,
        CaptureScreen(clock: () => DateTime(2026, 12, 16, 12)),
        overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
        textScaler: scaler,
        surfaceSize: const Size(320, 640),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final Finder save = find.byKey(const ValueKey<String>('capture-save'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(l10n.captureAmountRequired), findsOneWidget);
      expect(find.text(l10n.captureTitleRequired), findsOneWidget);
      _expectNoClipping(
        tester,
        find.text(l10n.captureAmountRequired),
        'amount error',
      );
      _expectNoClipping(
        tester,
        find.text(l10n.captureTitleRequired),
        'title error',
      );
      _expectNoClipping(tester, find.text(l10n.actionSave), 'save button');
      expect(find.text(l10n.captureSaveAndNew), findsOneWidget);
    });

    testWidgets('Monthly report at $label keeps metrics and budget readable', (
      WidgetTester tester,
    ) async {
      await pumpTestApp(
        tester,
        const MonthlyReportScreen(),
        overrides: <Override>[
          appDatabaseProvider.overrideWithValue(db),
          monthlyReportClockProvider.overrideWithValue(
            () => DateTime(2026, 12, 15, 12),
          ),
        ],
        textScaler: scaler,
        surfaceSize: const Size(320, 640),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey<String>('report-cashflow-amount')),
        findsOneWidget,
      );
      _expectNoClipping(
        tester,
        find.byKey(const ValueKey<String>('report-cashflow-amount')),
        'cashflow amount',
      );
      _expectNoClipping(
        tester,
        find.byKey(const ValueKey<String>('report-savings-rate')),
        'savings rate',
      );
      _expectNoClipping(
        tester,
        find.byKey(const ValueKey<String>('report-budget-amount-food')),
        'budget amount',
      );
      expect(
        find.byKey(const ValueKey<String>('report-budget-percent-food')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('report-largest-expense-2026-11')),
        findsOneWidget,
      );
      _expectNoClipping(
        tester,
        find.byKey(
          const ValueKey<String>('report-largest-title-expense-2026-11'),
        ),
        'largest expense title',
      );
      _expectNoClipping(
        tester,
        find.byKey(
          const ValueKey<String>('report-largest-category-expense-2026-11'),
        ),
        'largest expense category',
      );
      _expectNoClipping(
        tester,
        find.byKey(
          const ValueKey<String>('report-largest-amount-expense-2026-11'),
        ),
        'largest expense amount',
      );
    });
  }

  testWidgets('landscape keeps Start, Capture and report scrollable', (
    WidgetTester tester,
  ) async {
    final List<Override> overrides = <Override>[
      appDatabaseProvider.overrideWithValue(db),
      monthlyReportClockProvider.overrideWithValue(
        () => DateTime(2026, 12, 15, 12),
      ),
    ];
    await pumpTestApp(
      tester,
      StartScreen(clock: () => DateTime(2026, 12, 16, 12)),
      overrides: overrides,
      textScale: 2,
      surfaceSize: const Size(800, 400),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(Scrollable), findsWidgets);
    await tester.drag(
      find.byKey(const ValueKey<String>('start-scroll')),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await pumpTestApp(
      tester,
      CaptureScreen(clock: () => DateTime(2026, 12, 16, 12)),
      overrides: overrides,
      textScale: 2,
      surfaceSize: const Size(800, 400),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(Scrollable), findsWidgets);

    await pumpTestApp(
      tester,
      const MonthlyReportScreen(),
      overrides: overrides,
      textScale: 2,
      surfaceSize: const Size(800, 400),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.drag(
      find.byKey(const ValueKey<String>('report-scroll')),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
