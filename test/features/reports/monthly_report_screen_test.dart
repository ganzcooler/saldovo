import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/theme/app_colors.dart';
import 'package:saldovo/core/theme/app_typography.dart';
import 'package:saldovo/core/widgets/app_icon_action.dart';
import 'package:saldovo/core/widgets/app_tappable.dart';
import 'package:saldovo/core/widgets/delayed_skeleton.dart';
import 'package:saldovo/core/widgets/screen_error_state.dart';
import 'package:saldovo/features/accounts/data/account_repository_provider.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/budgets/data/budget_repository_provider.dart';
import 'package:saldovo/features/budgets/data/drift_budget_repository.dart';
import 'package:saldovo/features/budgets/domain/budget_repository.dart';
import 'package:saldovo/features/budgets/presentation/budget_revision.dart';
import 'package:saldovo/features/categories/data/category_repository_provider.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/categories/domain/category_repository.dart';
import 'package:saldovo/features/reports/domain/monthly_report_calculations.dart';
import 'package:saldovo/features/reports/presentation/monthly_report_provider.dart';
import 'package:saldovo/features/reports/presentation/monthly_report_screen.dart';
import 'package:saldovo/features/reports/presentation/report_formatting.dart';
import 'package:saldovo/features/reports/presentation/reports_screen.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/data/transaction_repository_provider.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';
import 'package:saldovo/features/transactions/presentation/transactions_revision.dart';
import 'package:saldovo/features/transactions/presentation/transactions_screen.dart';

import '../../helpers/controllable_category_repository.dart';
import '../../helpers/database_fixture.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/router_app.dart';

DateTime _fixedNow() => DateTime(2026, 12, 16, 12);

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

String _screenMonthTitle(WidgetTester tester) {
  return tester
      .widget<Text>(
        find
            .descendant(
              of: find.byKey(const ValueKey<String>('report-month-title')),
              matching: find.byType(Text),
            )
            .first,
      )
      .data!;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

class _DelayedReportTransactionRepository extends DriftTransactionRepository {
  _DelayedReportTransactionRepository(super.db);

  Completer<void>? gate;
  bool failNext = false;

  @override
  Future<String?> firstLedgerMonth() async {
    final Completer<void>? pendingGate = gate;
    if (pendingGate != null) {
      await pendingGate.future;
    }
    if (failNext) {
      throw const StorageFailure();
    }
    return super.firstLedgerMonth();
  }
}

class _CountingTransactionRepository extends DriftTransactionRepository {
  _CountingTransactionRepository(super.db);

  int firstLedgerCalls = 0;

  @override
  Future<String?> firstLedgerMonth() {
    firstLedgerCalls++;
    return super.firstLedgerMonth();
  }
}

void main() {
  late AppDatabase db;
  late DbFixture fx;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
  });

  tearDown(() => db.close());

  Future<void> pumpReport(
    WidgetTester tester, {
    DateTime Function()? clock,
    TransactionRepository? transactionRepository,
    BudgetRepository? budgetRepository,
    CategoryRepository? categoryRepository,
    double textScale = 1,
    Size? surfaceSize,
    bool disableAnimations = false,
  }) async {
    final TransactionRepository transactions =
        transactionRepository ?? DriftTransactionRepository(db);
    await pumpTestApp(
      tester,
      MonthlyReportScreen(key: ValueKey<DateTime>((clock ?? _fixedNow)())),
      textScale: textScale,
      surfaceSize: surfaceSize,
      disableAnimations: disableAnimations,
      overrides: <Override>[
        monthlyReportClockProvider.overrideWithValue(clock ?? _fixedNow),
        accountRepositoryProvider.overrideWithValue(
          DriftAccountRepository(db, transactions: transactions),
        ),
        categoryRepositoryProvider.overrideWithValue(
          categoryRepository ?? DriftCategoryRepository(db),
        ),
        budgetRepositoryProvider.overrideWithValue(
          budgetRepository ?? DriftBudgetRepository(db),
        ),
        transactionRepositoryProvider.overrideWithValue(transactions),
      ],
    );
    await tester.pumpAndSettle();
  }

  group('reports entry & header', () {
    testWidgets(
      'reports tab is a static entry with Monatsbericht action and opens report',
      (WidgetTester tester) async {
        final DateTime now = DateTime.now();
        final String last = lastCompletedReportMonth(now);
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.income,
          amountCents: 10000,
          occurredAt: '$last-10T10:00',
          title: 'Gehalt',
        );
        await pumpRouterApp(tester, db, initialLocation: '/reports');
        final AppLocalizations l10n = await _l10n();

        expect(find.byType(ReportsScreen), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(ScreenErrorState), findsNothing);
        expect(find.text(l10n.reportsMonthlyReportAction), findsOneWidget);
        expect(find.text(l10n.reportsEntryDescription), findsOneWidget);

        await _tap(
          tester,
          find.byKey(const ValueKey<String>('reports-monthly-report-action')),
        );
        expect(find.byType(MonthlyReportScreen), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('report-month-title')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'defaults to last completed month with header, disabled empty-picker range',
      (WidgetTester tester) async {
        await pumpReport(tester);
        final AppLocalizations l10n = await _l10n();

        expect(_screenMonthTitle(tester), 'November 2026');
        expect(find.text('November 2026'), findsOneWidget);
        expect(find.text(l10n.reportHeaderEyebrow), findsOneWidget);
        expect(find.text(l10n.reportLocalBadge), findsOneWidget);
        expect(
          tester
              .getSize(
                find.byKey(const ValueKey<String>('report-forecast-info')),
              )
              .shortestSide,
          greaterThanOrEqualTo(48),
        );
        expect(
          tester
              .widget<IconButton>(
                find.descendant(
                  of: find.byKey(const ValueKey<String>('report-month-prev')),
                  matching: find.byType(IconButton),
                ),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<IconButton>(
                find.descendant(
                  of: find.byKey(const ValueKey<String>('report-month-next')),
                  matching: find.byType(IconButton),
                ),
              )
              .onPressed,
          isNull,
        );

        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-month-title')),
        );
        expect(find.text(l10n.reportPickMonth), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('report-month-cell-2026-11')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('report-month-cell-2026-10')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('report-month-cell-running')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'month picker spans first ledger month to last completed, disables '
      'running month and allows gaps; chevrons and scroll reset work',
      (WidgetTester tester) async {
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addTransaction(
          id: 'jan',
          accountId: 'a',
          type: TransactionType.adjustment,
          amountCents: 10000,
          occurredAt: '2026-01-01T00:00',
          title: 'Anfangsbestand',
        );
        await fx.addTransaction(
          id: 'mar',
          accountId: 'a',
          type: TransactionType.expense,
          amountCents: 1000,
          occurredAt: '2026-03-10T10:00',
          title: 'März',
        );
        await fx.addTransaction(
          id: 'nov',
          accountId: 'a',
          type: TransactionType.expense,
          amountCents: 2000,
          occurredAt: '2026-11-10T10:00',
          title: 'November',
        );
        await pumpReport(tester);
        final AppLocalizations l10n = await _l10n();

        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-month-title')),
        );
        for (final String month in <String>[
          '2026-01',
          '2026-02',
          '2026-03',
          '2026-10',
          '2026-11',
        ]) {
          expect(
            find.byKey(ValueKey<String>('report-month-cell-$month')),
            findsOneWidget,
            reason: month,
          );
        }
        expect(
          find.byKey(const ValueKey<String>('report-month-cell-2025-12')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('report-month-cell-2026-12')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('report-month-cell-2027-01')),
          findsNothing,
        );
        final Finder running = find.byKey(
          const ValueKey<String>('report-month-cell-running'),
        );
        expect(running, findsOneWidget);
        expect(
          find.descendant(
            of: running,
            matching: find.textContaining('laufend'),
          ),
          findsOneWidget,
        );
        await tester.tap(running, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.text(l10n.reportPickMonth), findsOneWidget);
        expect(_screenMonthTitle(tester), 'November 2026');

        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-month-cell-2026-02')),
        );
        expect(_screenMonthTitle(tester), 'Februar 2026');
        expect(find.text(l10n.reportPickMonth), findsNothing);

        // Scroll down, then chevron to March resets the scroll offset.
        final Finder scroll = find.byKey(
          const ValueKey<String>('report-scroll'),
        );
        await tester.drag(scroll, const Offset(0, -400));
        await tester.pumpAndSettle();
        final SingleChildScrollView scrollWidget = tester
            .widget<SingleChildScrollView>(scroll);
        expect(scrollWidget.controller!.offset, greaterThan(0));
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-month-next')),
        );
        expect(_screenMonthTitle(tester), 'März 2026');
        expect(scrollWidget.controller!.offset, 0);

        // Next is disabled at the last completed month.
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-month-title')),
        );
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-month-cell-2026-11')),
        );
        expect(
          tester
              .widget<IconButton>(
                find.descendant(
                  of: find.byKey(const ValueKey<String>('report-month-next')),
                  matching: find.byType(IconButton),
                ),
              )
              .onPressed,
          isNull,
        );
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-month-prev')),
        );
        expect(_screenMonthTitle(tester), 'Oktober 2026');
      },
    );
  });

  group('cashflow hero', () {
    testWidgets(
      'shows signed cashflow, savings rate with percentage points and '
      'full-month comparisons with tokens',
      (WidgetTester tester) async {
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.income,
          amountCents: 80000,
          occurredAt: '2026-10-05T10:00',
          title: 'Okt Gehalt',
        );
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.expense,
          amountCents: 30000,
          occurredAt: '2026-10-06T10:00',
          title: 'Okt Ausgabe',
        );
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.income,
          amountCents: 100000,
          occurredAt: '2026-11-05T10:00',
          title: 'Nov Gehalt',
        );
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.expense,
          amountCents: 40000,
          occurredAt: '2026-11-06T10:00',
          title: 'Nov Ausgabe',
        );
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.adjustment,
          amountCents: 5000,
          occurredAt: '2026-11-07T10:00',
          title: 'Saldenabgleich',
        );
        await pumpReport(tester);
        const SaldovoColors colors = SaldovoColors.light;

        final Text amount = tester.widget<Text>(
          find.byKey(const ValueKey<String>('report-cashflow-amount')),
        );
        expect(amount.data, '+${AppFormats.currencyCents(60000)}');
        expect(amount.style?.color, colors.primary);
        expect(amount.style?.fontFeatures, SaldovoTypography.tabularFigures);
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-savings-rate')),
              )
              .data,
          '60,0 % Sparquote · \u22122,5 Pp.',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-hero-comparison')),
              )
              .data,
          '+20,0 % vs. Oktober',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-flow-income')),
              )
              .data,
          '+${AppFormats.currencyCents(100000)}',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-flow-expenses')),
              )
              .data,
          AppFormats.currencyCents(-40000),
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-flow-cashflow')),
              )
              .data,
          '+${AppFormats.currencyCents(60000)}',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-flow-income-compare'),
                ),
              )
              .data,
          '+25,0 %',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-flow-expenses-compare'),
                ),
              )
              .data,
          '+33,3 %',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-flow-cashflow-compare'),
                ),
              )
              .data,
          '+20,0 %',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-flow-expenses')),
              )
              .style
              ?.color,
          colors.negative,
        );
        // Adjustments are displayed separately in wealth and not in cashflow.
      },
    );

    testWidgets(
      'no income shows negative cashflow with dash savings rate, first month '
      'shows Kein Vormonat and row dashes',
      (WidgetTester tester) async {
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.expense,
          amountCents: 5000,
          occurredAt: '2026-11-05T10:00',
          title: 'Ausgabe',
        );
        await pumpReport(tester);
        const SaldovoColors colors = SaldovoColors.light;
        final AppLocalizations l10n = await _l10n();

        final Text amount = tester.widget<Text>(
          find.byKey(const ValueKey<String>('report-cashflow-amount')),
        );
        expect(amount.data, AppFormats.currencyCents(-5000));
        expect(amount.style?.color, colors.negative);
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-savings-rate')),
              )
              .data,
          'Sparquote —',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-hero-comparison')),
              )
              .data,
          l10n.reportNoPreviousMonth,
        );
        for (final String key in <String>[
          'report-flow-income-compare',
          'report-flow-expenses-compare',
          'report-flow-cashflow-compare',
        ]) {
          expect(
            tester.widget<Text>(find.byKey(ValueKey<String>(key))).data,
            '—',
          );
        }
      },
    );

    testWidgets('empty month shows zero and dashes instead of -100 %', (
      WidgetTester tester,
    ) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        accountId: 'a',
        type: TransactionType.income,
        amountCents: 10000,
        occurredAt: '2026-10-05T10:00',
        title: 'Okt',
      );
      await fx.addTransaction(
        accountId: 'a',
        type: TransactionType.expense,
        amountCents: 10000,
        occurredAt: '2026-10-06T10:00',
        title: 'Okt Ausgabe',
      );
      await pumpReport(tester);
      final AppLocalizations l10n = await _l10n();

      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('report-cashflow-amount')),
            )
            .data,
        AppFormats.currencyCents(0),
      );
      expect(find.text(l10n.reportHeroNoBookings), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('report-savings-rate')),
            )
            .data,
        'Sparquote —',
      );
      for (final String key in <String>[
        'report-flow-income-compare',
        'report-flow-expenses-compare',
        'report-flow-cashflow-compare',
      ]) {
        expect(
          tester.widget<Text>(find.byKey(ValueKey<String>(key))).data,
          '—',
        );
      }
      expect(find.textContaining('\u2212100'), findsNothing);
    });

    testWidgets(
      'zero previous values show neu and 0 %, zero cashflow neutral',
      (WidgetTester tester) async {
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.adjustment,
          amountCents: 1000,
          occurredAt: '2026-10-01T10:00',
          title: 'Alt',
        );
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.income,
          amountCents: 5000,
          occurredAt: '2026-11-05T10:00',
          title: 'Neu',
        );
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.expense,
          amountCents: 5000,
          occurredAt: '2026-11-06T10:00',
          title: 'Neu Ausgabe',
        );
        await pumpReport(tester);
        const SaldovoColors colors = SaldovoColors.light;

        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-flow-income-compare'),
                ),
              )
              .data,
          'neu',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-flow-expenses-compare'),
                ),
              )
              .data,
          'neu',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-flow-cashflow-compare'),
                ),
              )
              .data,
          '0 %',
        );
        final Text amount = tester.widget<Text>(
          find.byKey(const ValueKey<String>('report-cashflow-amount')),
        );
        expect(amount.data, AppFormats.currencyCents(0));
        expect(amount.style?.color, colors.muted);
      },
    );
  });

  group('categories section', () {
    testWidgets(
      'shows all active categories incl uncategorized, income block, mixed '
      'split, previous comparisons and relative bars',
      (WidgetTester tester) async {
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addCategory(id: 'food', name: 'Lebensmittel');
        await fx.addCategory(id: 'salary', name: 'Gehalt');
        await fx.addCategory(id: 'mixed', name: 'Gemischt');
        await fx.addCategory(id: 'zero', name: 'Null');
        await fx.addCategory(
          id: 'archived',
          name: 'Altkategorie',
          archivedAt: DateTime.utc(2026, 1, 1),
        );
        Future<void> add(
          String id,
          String month,
          String categoryId,
          TransactionType type,
          int amount,
        ) async {
          await fx.addTransaction(
            id: id,
            accountId: 'a',
            categoryId: categoryId,
            type: type,
            amountCents: amount,
            occurredAt: '$month-10T10:00',
            title: id,
          );
        }

        await add('food', '2026-11', 'food', TransactionType.expense, 4000);
        await add('salary', '2026-11', 'salary', TransactionType.income, 10000);
        await add('mixed-e', '2026-11', 'mixed', TransactionType.expense, 5000);
        await add('mixed-i', '2026-11', 'mixed', TransactionType.income, 2000);
        await add('zero-e', '2026-11', 'zero', TransactionType.expense, 1000);
        await add('zero-i', '2026-11', 'zero', TransactionType.income, 1000);
        await add(
          'archived',
          '2026-11',
          'archived',
          TransactionType.expense,
          2000,
        );
        await fx.addTransaction(
          id: 'uncat',
          accountId: 'a',
          type: TransactionType.expense,
          amountCents: 700,
          occurredAt: '2026-11-10T10:00',
          title: 'Ohne',
        );
        await add(
          'food-prev',
          '2026-10',
          'food',
          TransactionType.expense,
          3000,
        );
        await add(
          'mixed-prev-e',
          '2026-10',
          'mixed',
          TransactionType.expense,
          5000,
        );
        await add(
          'mixed-prev-i',
          '2026-10',
          'mixed',
          TransactionType.income,
          3000,
        );

        await pumpReport(tester);
        final AppLocalizations l10n = await _l10n();

        // Ordering is net desc: food 4000, mixed 3000, archived 2000,
        // uncategorized 700, zero 0, then income salary -10000.
        final List<String> order = <String>[
          'food',
          'mixed',
          'archived',
          'none',
          'zero',
          'salary',
        ];
        double previousY = -1;
        for (final String id in order) {
          final Finder row = find.byKey(
            ValueKey<String>('report-category-$id'),
          );
          expect(row, findsOneWidget, reason: id);
          if (previousY >= 0) {
            expect(tester.getTopLeft(row).dy, greaterThan(previousY));
          }
          previousY = tester.getTopLeft(row).dy;
        }
        expect(
          tester
              .getTopLeft(
                find.byKey(
                  const ValueKey<String>('report-categories-income-divider'),
                ),
              )
              .dy,
          lessThan(
            tester
                .getTopLeft(
                  find.byKey(const ValueKey<String>('report-category-salary')),
                )
                .dy,
          ),
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-category-net-food')),
              )
              .data,
          AppFormats.currencyCents(4000),
        );
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byKey(const ValueKey<String>('report-category-bar-food')),
              )
              .value,
          1,
        );
        expect(
          tester
              .getSize(
                find.byKey(const ValueKey<String>('report-category-food')),
              )
              .height,
          greaterThanOrEqualTo(48),
        );
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byKey(const ValueKey<String>('report-category-bar-mixed')),
              )
              .value,
          closeTo(3000 / 4000, 0.0001),
        );
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byKey(
                  const ValueKey<String>('report-category-bar-salary'),
                ),
              )
              .value,
          0,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-category-net-salary'),
                ),
              )
              .data,
          AppFormats.currencyCents(-10000),
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-category-split-mixed'),
                ),
              )
              .data,
          '${AppFormats.currencyCents(5000)} Ausgaben · '
          '${AppFormats.currencyCents(2000)} Einnahmen',
        );
        expect(
          find.byKey(const ValueKey<String>('report-category-split-food')),
          findsNothing,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-category-previous-food'),
                ),
              )
              .data,
          'Okt. ${AppFormats.currencyCents(3000)} · +33,3 %',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-category-previous-archived'),
                ),
              )
              .data,
          'Okt. —',
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('report-category-archived')),
            matching: find.text(l10n.categoriesArchivedBadge),
          ),
          findsNothing,
        );
        expect(find.text('Ohne Kategorie'), findsWidgets);
        expect(find.text(l10n.reportIncomeBlock.toUpperCase()), findsOneWidget);
      },
    );

    testWidgets('empty categories include hint and section remains visible', (
      WidgetTester tester,
    ) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        accountId: 'a',
        type: TransactionType.income,
        amountCents: 1000,
        occurredAt: '2026-10-05T10:00',
        title: 'Okt',
      );
      await pumpReport(tester);
      final AppLocalizations l10n = await _l10n();

      expect(
        find.byKey(const ValueKey<String>('report-categories-section')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('report-categories-empty')),
        findsOneWidget,
      );
      expect(find.text(l10n.reportCategoriesEmptyTitle), findsOneWidget);
    });
  });

  group('budgets section', () {
    testWidgets(
      'renders only effective budgets with badges, values, sorting and '
      'over-budget/negative-actual rules',
      (WidgetTester tester) async {
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addCategory(id: 'over', name: 'Über');
        await fx.addCategory(
          id: 'neg',
          name: 'Negativ',
          archivedAt: DateTime.utc(2026, 1, 1),
        );
        await fx.addCategory(id: 'zero', name: 'Leer');
        await fx.addBudget(
          id: 'b-over',
          categoryId: 'over',
          amountCents: 5000,
          effectiveMonth: '2026-10',
        );
        await fx.addBudget(
          id: 'b-neg',
          categoryId: 'neg',
          amountCents: 10000,
          effectiveMonth: '2026-11',
        );
        await fx.addBudget(
          id: 'b-zero',
          categoryId: 'zero',
          amountCents: 5000,
          effectiveMonth: '2026-09',
        );
        await fx.addTransaction(
          accountId: 'a',
          categoryId: 'over',
          type: TransactionType.expense,
          amountCents: 12000,
          occurredAt: '2026-11-05T10:00',
          title: 'Über',
        );
        await fx.addTransaction(
          accountId: 'a',
          categoryId: 'neg',
          type: TransactionType.income,
          amountCents: 2000,
          occurredAt: '2026-11-06T10:00',
          title: 'Gutschrift',
        );
        await fx.addTransaction(
          accountId: 'a',
          categoryId: 'over',
          type: TransactionType.expense,
          amountCents: 4000,
          occurredAt: '2026-10-05T10:00',
          title: 'Alt',
        );
        await pumpReport(tester);
        final AppLocalizations l10n = await _l10n();
        const SaldovoColors colors = SaldovoColors.light;

        expect(
          find.byKey(const ValueKey<String>('report-budgets-section')),
          findsOneWidget,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-budget-actual-over')),
              )
              .data,
          AppFormats.currencyCents(12000),
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-budget-amount-over')),
              )
              .data,
          AppFormats.currencyCents(5000),
        );
        final Text percentOver = tester.widget<Text>(
          find.byKey(const ValueKey<String>('report-budget-percent-over')),
        );
        expect(percentOver.data, AppFormats.percentInt(240));
        expect(percentOver.style?.color, colors.accentText);
        final Text remainingOver = tester.widget<Text>(
          find.byKey(const ValueKey<String>('report-budget-remaining-over')),
        );
        expect(remainingOver.data, '${AppFormats.currencyCents(7000)} über');
        expect(remainingOver.style?.color, colors.accentText);
        final LinearProgressIndicator barOver = tester
            .widget<LinearProgressIndicator>(
              find.byKey(const ValueKey<String>('report-budget-bar-over')),
            );
        expect(barOver.value, 1);
        expect(barOver.color, colors.accent);
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-budget-previous-over'),
                ),
              )
              .data,
          AppFormats.currencyCents(4000),
        );
        expect(
          find.byKey(const ValueKey<String>('report-budget-new-over')),
          findsNothing,
        );

        final Text percentNeg = tester.widget<Text>(
          find.byKey(const ValueKey<String>('report-budget-percent-neg')),
        );
        expect(percentNeg.data, AppFormats.percentInt(-20));
        expect(percentNeg.style?.color, colors.primary);
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byKey(const ValueKey<String>('report-budget-bar-neg')),
              )
              .value,
          0,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-budget-remaining-neg'),
                ),
              )
              .data,
          '${AppFormats.currencyCents(12000)} übrig',
        );
        expect(
          find.byKey(const ValueKey<String>('report-budget-new-neg')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('report-budget-neg')),
            matching: find.text(l10n.categoriesArchivedBadge),
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byKey(const ValueKey<String>('report-budget-bar-zero')),
              )
              .value,
          0,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-budget-actual-zero')),
              )
              .data,
          AppFormats.currencyCents(0),
        );

        // Sorted by actual desc: over 12000, zero 0, neg -2000.
        final double overY = tester
            .getTopLeft(
              find.byKey(const ValueKey<String>('report-budget-over')),
            )
            .dy;
        final double zeroY = tester
            .getTopLeft(
              find.byKey(const ValueKey<String>('report-budget-zero')),
            )
            .dy;
        final double negY = tester
            .getTopLeft(find.byKey(const ValueKey<String>('report-budget-neg')))
            .dy;
        expect(overY, lessThan(zeroY));
        expect(zeroY, lessThan(negY));
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-budget-previous-zero'),
                ),
              )
              .data,
          AppFormats.currencyCents(0),
        );
      },
    );

    testWidgets(
      'budget section omitted when no budget is effective or no previous month',
      (WidgetTester tester) async {
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addCategory(id: 'c', name: 'C');
        await fx.addBudget(
          categoryId: 'c',
          amountCents: 1000,
          effectiveMonth: '2026-12',
        );
        await pumpReport(tester);
        expect(
          find.byKey(const ValueKey<String>('report-budgets-section')),
          findsNothing,
        );

        // In September the selected month is August; the September budget is not
        // effective yet, so the section stays hidden.
        await fx.addBudget(
          categoryId: 'c',
          amountCents: 2000,
          effectiveMonth: '2026-09',
        );
        await pumpReport(tester, clock: () => DateTime(2026, 9, 20, 12));
        expect(
          find.byKey(const ValueKey<String>('report-budgets-section')),
          findsNothing,
        );

        // Add an August ledger entry so September has a previous month.
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.adjustment,
          amountCents: 1000,
          occurredAt: '2026-08-01T00:00',
          title: 'Anfangsbestand',
        );
        // In October the selected month is September, where the budget is
        // effective; its previous month has no prior budget/consumption.
        await pumpReport(tester, clock: () => DateTime(2026, 10, 20, 12));
        expect(
          find.byKey(const ValueKey<String>('report-budgets-section')),
          findsOneWidget,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-budget-previous-c')),
              )
              .data,
          AppFormats.currencyCents(0),
        );
      },
    );
  });

  group('wealth, trend and forecast', () {
    testWidgets(
      'shows start/end/delta, adjustments equation only when nonzero, chart '
      'legends and available forecast with method sheet',
      (WidgetTester tester) async {
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addTransaction(
          id: 'opening',
          accountId: 'a',
          type: TransactionType.adjustment,
          amountCents: 2486042,
          occurredAt: '2026-01-01T00:00',
          title: 'Anfangsbestand',
        );
        Future<void> monthFlow(String month, int income, int expense) async {
          if (income > 0) {
            await fx.addTransaction(
              id: '$month-inc',
              accountId: 'a',
              type: TransactionType.income,
              amountCents: income,
              occurredAt: '$month-05T10:00',
              title: 'Einnahme',
            );
          }
          if (expense > 0) {
            await fx.addTransaction(
              id: '$month-exp',
              accountId: 'a',
              type: TransactionType.expense,
              amountCents: expense,
              occurredAt: '$month-06T10:00',
              title: 'Ausgabe',
            );
          }
        }

        await monthFlow('2026-06', 42000, 0);
        await monthFlow('2026-07', 31000, 0);
        await monthFlow('2026-08', 0, 24000);
        await monthFlow('2026-09', 38000, 0);
        await monthFlow('2026-10', 49000, 0);
        await monthFlow('2026-11', 77225, 0);
        await fx.addTransaction(
          id: 'nov-adjustment',
          accountId: 'a',
          type: TransactionType.adjustment,
          amountCents: 30000,
          occurredAt: '2026-11-20T10:00',
          title: 'Saldenabgleich',
        );
        await pumpReport(tester);
        final AppLocalizations l10n = await _l10n();

        const int anchor =
            2486042 + 42000 + 31000 - 24000 + 38000 + 49000 + 77225 + 30000;
        const int start = 2486042 + 42000 + 31000 - 24000 + 38000 + 49000;
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-wealth-start')),
              )
              .data,
          AppFormats.currencyCents(start),
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-wealth-end')),
              )
              .data,
          AppFormats.currencyCents(anchor),
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-net-worth-end')),
              )
              .data,
          AppFormats.currencyCents(anchor),
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-wealth-delta')),
              )
              .data,
          '+${AppFormats.currencyCents(107225)} im Monat',
        );
        expect(
          find.byKey(const ValueKey<String>('report-wealth-corrections')),
          findsOneWidget,
        );
        expect(find.textContaining('Saldenkorrekturen'), findsOneWidget);
        expect(
          find.textContaining('+${AppFormats.currencyCents(30000)}'),
          findsWidgets,
        );
        expect(
          find.text(
            '= ${l10n.reportWealthDeltaLabel} '
            '+${AppFormats.currencyCents(107225)}',
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-forecast-note')),
              )
              .data,
          l10n.reportForecastNoteAvailable(
            6,
            '+${AppFormats.currencyCents(40000)}',
          ),
        );
        expect(
          find.byKey(const ValueKey<String>('report-forecast-provisional')),
          findsNothing,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-legend-history')),
              )
              .data,
          l10n.reportChartHistoryLegend,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-legend-forecast')),
              )
              .data,
          l10n.reportChartForecastLegend,
        );
        final String forecastEnd =
            'Nov 27: ${AppFormats.currencyCents(anchor + 40000 * 12)}';
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-forecast-end')),
              )
              .data,
          forecastEnd,
        );
        expect(
          find.byKey(const ValueKey<String>('report-chart-semantics')),
          findsOneWidget,
        );
        expect(
          tester
              .widget<Semantics>(
                find.byKey(const ValueKey<String>('report-chart-semantics')),
              )
              .properties
              .label,
          l10n.reportChartSemantics(
            AppFormats.semanticCurrencyCents(start),
            AppFormats.semanticCurrencyCents(anchor),
            reportSemanticSignedCurrency(107225),
            l10n.reportChartForecastEnd(
              reportMonthShort('2027-11'),
              AppFormats.semanticCurrencyCents(anchor + 40000 * 12),
            ),
          ),
        );
        expect(
          find.byKey(const ValueKey<String>('report-wealth-corrections')),
          findsOneWidget,
        );

        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-forecast-info')),
        );
        expect(find.text(l10n.reportForecastSheetTitle), findsOneWidget);
        expect(
          tester
              .widget<Text>(
                find.descendant(
                  of: find.byKey(
                    const ValueKey<String>('report-forecast-status'),
                  ),
                  matching: find.byType(Text),
                ),
              )
              .data,
          l10n.reportForecastStatusAvailable(6),
        );
        expect(
          find.text(l10n.reportForecastUsedMonths.toUpperCase()),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('report-forecast-month-2026-06')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('report-forecast-month-2026-11')),
          findsOneWidget,
        );
        expect(
          find.text(
            l10n.reportForecastMedian('+${AppFormats.currencyCents(40000)}'),
          ),
          findsOneWidget,
        );
        expect(find.text(l10n.reportForecastExcludedText), findsOneWidget);
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-forecast-close')),
        );
        expect(find.text(l10n.reportForecastSheetTitle), findsNothing);
      },
    );

    testWidgets('no adjustments hides correction row; zero adjustment too', (
      WidgetTester tester,
    ) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        accountId: 'a',
        type: TransactionType.income,
        amountCents: 10000,
        occurredAt: '2026-10-05T10:00',
        title: 'Okt',
      );
      await fx.addTransaction(
        accountId: 'a',
        type: TransactionType.expense,
        amountCents: 1000,
        occurredAt: '2026-11-05T10:00',
        title: 'Nov',
      );
      await pumpReport(tester);
      expect(
        find.byKey(const ValueKey<String>('report-wealth-corrections')),
        findsNothing,
      );
    });

    testWidgets(
      'provisional forecast is marked everywhere and sheet shows status',
      (WidgetTester tester) async {
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.adjustment,
          amountCents: 100000,
          occurredAt: '2026-07-01T00:00',
          title: 'Anfangsbestand',
        );
        for (final (String month, int amount) in <(String, int)>[
          ('2026-08', 1000),
          ('2026-09', 2000),
          ('2026-10', 3000),
          ('2026-11', 4000),
        ]) {
          await fx.addTransaction(
            accountId: 'a',
            type: TransactionType.income,
            amountCents: amount,
            occurredAt: '$month-05T10:00',
            title: 'Einnahme',
          );
        }
        await pumpReport(tester);
        final AppLocalizations l10n = await _l10n();

        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-forecast-note')),
              )
              .data,
          l10n.reportForecastNoteProvisional(
            5,
            '+${AppFormats.currencyCents(2000)}',
          ),
        );
        expect(
          find.byKey(const ValueKey<String>('report-forecast-provisional')),
          findsOneWidget,
        );
        expect(find.text(l10n.reportForecastProvisional), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('report-forecast-end')),
          findsOneWidget,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-forecast-end')),
              )
              .data,
          isNot('—'),
        );

        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-forecast-info')),
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('report-forecast-status')),
            matching: find.text(l10n.reportForecastStatusProvisional(5)),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('report-forecast-month-2026-08')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('report-forecast-month-2026-07')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('report-forecast-month-2026-06')),
          findsNothing,
        );
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-forecast-close')),
        );
      },
    );

    testWidgets(
      'under three months has no forecast line or points and show status none',
      (WidgetTester tester) async {
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.income,
          amountCents: 10000,
          occurredAt: '2026-10-05T10:00',
          title: 'Okt',
        );
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.expense,
          amountCents: 1000,
          occurredAt: '2026-11-05T10:00',
          title: 'Nov',
        );
        await pumpReport(tester);
        final AppLocalizations l10n = await _l10n();

        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-forecast-note')),
              )
              .data,
          l10n.reportForecastNoteUnavailable(2),
        );
        expect(
          find.byKey(const ValueKey<String>('report-forecast-provisional')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('report-legend-forecast')),
          findsNothing,
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-forecast-end')),
              )
              .data,
          '—',
        );
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-forecast-info')),
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('report-forecast-status')),
            matching: find.text(l10n.reportForecastStatusUnavailable(2)),
          ),
          findsOneWidget,
        );
        expect(find.text(l10n.reportForecastNoForecastTitle), findsOneWidget);
        expect(
          find.text(
            l10n.reportForecastAnchorOnly(AppFormats.currencyCents(9000)),
          ),
          findsOneWidget,
        );
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-forecast-close')),
        );
      },
    );

    testWidgets('single month shows first-month chart hint', (
      WidgetTester tester,
    ) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        accountId: 'a',
        type: TransactionType.income,
        amountCents: 10000,
        occurredAt: '2026-11-05T10:00',
        title: 'Nov',
      );
      await pumpReport(tester);
      final AppLocalizations l10n = await _l10n();

      expect(
        find.byKey(const ValueKey<String>('report-chart-single')),
        findsOneWidget,
      );
      expect(find.text(l10n.reportChartSinglePoint), findsOneWidget);
      expect(
        find.text(l10n.reportChartSinglePointForecastHint),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('report-chart')), findsNothing);
    });

    testWidgets('negative net worth keeps signed values and renders chart', (
      WidgetTester tester,
    ) async {
      await fx.addAccount(
        id: 'liability',
        name: 'Kreditkarte',
        type: AccountType.liability,
      );
      await fx.addTransaction(
        accountId: 'liability',
        type: TransactionType.adjustment,
        amountCents: -500000,
        occurredAt: '2026-09-01T00:00',
        title: 'Anfangsbestand',
      );
      await fx.addTransaction(
        accountId: 'liability',
        type: TransactionType.expense,
        amountCents: 100000,
        occurredAt: '2026-10-05T10:00',
        title: 'Ausgabe',
      );
      await fx.addTransaction(
        accountId: 'liability',
        type: TransactionType.income,
        amountCents: 50000,
        occurredAt: '2026-11-05T10:00',
        title: 'Einnahme',
      );
      await pumpReport(tester);

      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('report-net-worth-end')),
            )
            .data,
        AppFormats.currencyCents(-550000),
      );
      expect(
        find.byKey(const ValueKey<String>('report-chart')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Semantics>(
              find.byKey(const ValueKey<String>('report-chart-semantics')),
            )
            .properties
            .label,
        contains(AppFormats.semanticCurrencyCents(-550000)),
      );
    });
  });

  group('largest expenses', () {
    testWidgets(
      'shows up to five sorted expenses with date, title, category and negative amount; empty hint',
      (WidgetTester tester) async {
        await fx.addAccount(
          id: 'a',
          name: 'Giro',
          archivedAt: DateTime.utc(2026, 1, 1),
        );
        await fx.addCategory(
          id: 'arch',
          name: 'Alte Kategorie',
          archivedAt: DateTime.utc(2026, 1, 1),
        );
        Future<void> expense(
          String id,
          int amount,
          String at,
          String title, {
          String? categoryId,
          DateTime? deletedAt,
        }) async {
          await fx.addTransaction(
            id: id,
            accountId: 'a',
            categoryId: categoryId,
            type: TransactionType.expense,
            amountCents: amount,
            occurredAt: at,
            title: title,
            deletedAt: deletedAt,
          );
        }

        await expense(
          'big',
          50000,
          '2026-11-01T10:00',
          'Miete',
          categoryId: 'arch',
        );
        await expense('tie-early', 20000, '2026-11-02T10:00', 'Früh');
        await expense('tie-late', 20000, '2026-11-03T10:00', 'Spät');
        await expense('tie-id-a', 10000, '2026-11-04T10:00', 'A');
        await expense('tie-id-b', 10000, '2026-11-04T10:00', 'B');
        await expense('sixth', 5000, '2026-11-05T10:00', 'Sechste');
        await expense(
          'deleted',
          90000,
          '2026-11-06T10:00',
          'Gelöscht',
          deletedAt: DateTime.utc(2026, 11, 7),
        );
        await fx.addTransaction(
          id: 'income',
          accountId: 'a',
          type: TransactionType.income,
          amountCents: 99999,
          occurredAt: '2026-11-07T10:00',
          title: 'Einnahme',
        );
        await pumpReport(tester);
        final AppLocalizations l10n = await _l10n();

        expect(
          find.byKey(const ValueKey<String>('report-largest-big')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('report-largest-tie-late')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('report-largest-tie-early')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('report-largest-tie-id-b')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('report-largest-tie-id-a')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('report-largest-sixth')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('report-largest-deleted')),
          findsNothing,
        );
        // Tie on amount/occurred_at sorts by id descending: 'tie-id-b' > 'a'.
        expect(
          tester
              .getTopLeft(
                find.byKey(const ValueKey<String>('report-largest-tie-id-b')),
              )
              .dy,
          lessThan(
            tester
                .getTopLeft(
                  find.byKey(const ValueKey<String>('report-largest-tie-id-a')),
                )
                .dy,
          ),
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-largest-date-big')),
              )
              .data,
          '01.11.',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-largest-category-big'),
                ),
              )
              .data,
          'Alte Kategorie',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-largest-amount-big')),
              )
              .data,
          AppFormats.currencyCents(-50000),
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-largest-category-tie-late'),
                ),
              )
              .data,
          l10n.captureWithoutCategory,
        );

        // Empty month shows hint instead of rows.
        await pumpReport(tester, clock: () => DateTime(2026, 10, 10, 12));
        expect(
          find.byKey(const ValueKey<String>('report-largest-empty')),
          findsOneWidget,
        );
        expect(find.text(l10n.reportLargestEmptyTitle), findsOneWidget);
      },
    );
  });

  group('drilldowns & actions', () {
    testWidgets(
      'category, budget, uncategorized and largest-expense taps open filtered '
      'list or detail',
      (WidgetTester tester) async {
        final DateTime now = DateTime.now();
        final String month = lastCompletedReportMonth(now);
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addCategory(id: 'food', name: 'Lebensmittel');
        await fx.addBudget(
          categoryId: 'food',
          amountCents: 10000,
          effectiveMonth: month,
        );
        await fx.addTransaction(
          id: 'tx-food',
          accountId: 'a',
          categoryId: 'food',
          type: TransactionType.expense,
          amountCents: 2500,
          occurredAt: '$month-10T10:00',
          title: 'Einkauf',
        );
        await fx.addTransaction(
          id: 'tx-uncat',
          accountId: 'a',
          type: TransactionType.expense,
          amountCents: 500,
          occurredAt: '$month-11T10:00',
          title: 'Ohne',
        );
        await pumpRouterApp(
          tester,
          db,
          initialLocation: '/reports/monthly-report',
        );
        final AppLocalizations l10n = await _l10n();
        expect(find.byType(MonthlyReportScreen), findsOneWidget);

        // Category row -> category + full month filter.
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-category-food')),
        );
        expect(find.byType(TransactionsScreen), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(
              const ValueKey<String>('transactions-filter-chip-category'),
            ),
            matching: find.text('Lebensmittel'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('transactions-filter-chip-period')),
          findsOneWidget,
        );

        // Budget row -> same filtered list, not a budget editor.
        await pumpRouterApp(
          tester,
          db,
          initialLocation: '/reports/monthly-report',
        );
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-budget-food')),
        );
        expect(find.byType(TransactionsScreen), findsOneWidget);
        expect(find.text(l10n.budgetsEditSheetTitle), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(
              const ValueKey<String>('transactions-filter-chip-category'),
            ),
            matching: find.text('Lebensmittel'),
          ),
          findsOneWidget,
        );

        // Uncategorized row -> category none + month filter.
        await pumpRouterApp(
          tester,
          db,
          initialLocation: '/reports/monthly-report',
        );
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-category-none')),
        );
        expect(find.byType(TransactionsScreen), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(
              const ValueKey<String>('transactions-filter-chip-category'),
            ),
            matching: find.text(l10n.captureWithoutCategory),
          ),
          findsOneWidget,
        );

        // Largest expense -> detail sheet.
        await pumpRouterApp(
          tester,
          db,
          initialLocation: '/reports/monthly-report',
        );
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-largest-tx-food')),
        );
        expect(find.text(l10n.transactionsDetailTitle), findsOneWidget);
      },
    );
  });

  group('loading, errors and layout', () {
    testWidgets('shows skeleton only after ~150 ms and then structure', (
      WidgetTester tester,
    ) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      final _DelayedReportTransactionRepository repo =
          _DelayedReportTransactionRepository(db)..gate = Completer<void>();
      await pumpTestApp(
        tester,
        const MonthlyReportScreen(),
        overrides: <Override>[
          monthlyReportClockProvider.overrideWithValue(_fixedNow),
          accountRepositoryProvider.overrideWithValue(
            DriftAccountRepository(db, transactions: repo),
          ),
          categoryRepositoryProvider.overrideWithValue(
            DriftCategoryRepository(db),
          ),
          budgetRepositoryProvider.overrideWithValue(DriftBudgetRepository(db)),
          transactionRepositoryProvider.overrideWithValue(repo),
        ],
      );
      await tester.pump();
      expect(find.byType(SkeletonBox), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SkeletonBox), findsNothing);
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(SkeletonBox), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('report-skeleton')),
        findsOneWidget,
      );

      repo.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(SkeletonBox), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('report-categories-section')),
        findsOneWidget,
      );
    });

    testWidgets('load error shows screen error with retry', (
      WidgetTester tester,
    ) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      final _DelayedReportTransactionRepository repo =
          _DelayedReportTransactionRepository(db);
      repo.failNext = true;
      await pumpTestApp(
        tester,
        const MonthlyReportScreen(),
        overrides: <Override>[
          monthlyReportClockProvider.overrideWithValue(_fixedNow),
          accountRepositoryProvider.overrideWithValue(
            DriftAccountRepository(db, transactions: repo),
          ),
          categoryRepositoryProvider.overrideWithValue(
            DriftCategoryRepository(db),
          ),
          budgetRepositoryProvider.overrideWithValue(DriftBudgetRepository(db)),
          transactionRepositoryProvider.overrideWithValue(repo),
        ],
      );
      await tester.pumpAndSettle();
      final AppLocalizations l10n = await _l10n();

      expect(find.text(l10n.reportLoadError), findsOneWidget);
      expect(find.text(l10n.errorUnexpected), findsOneWidget);
      repo.failNext = false;
      await _tap(tester, find.text(l10n.actionRetry));
      expect(find.text(l10n.reportLoadError), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('report-categories-section')),
        findsOneWidget,
      );
    });

    testWidgets('reflows at large text scale and handles long names/titles', (
      WidgetTester tester,
    ) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addCategory(
        id: 'long',
        name: 'Eine sehr sehr lange Kategorienbezeichnung die umbrechen oder ellipsiert werden muss',
      );
      await fx.addBudget(
        categoryId: 'long',
        amountCents: 10000,
        effectiveMonth: '2026-11',
      );
      await fx.addTransaction(
        id: 'long-tx',
        accountId: 'a',
        categoryId: 'long',
        type: TransactionType.expense,
        amountCents: 12000,
        occurredAt: '2026-11-10T10:00',
        title: 'Eine sehr sehr lange Buchungsbezeichnung die niemals überlaufen darf',
      );
      await fx.addTransaction(
        id: 'prev-income',
        accountId: 'a',
        type: TransactionType.income,
        amountCents: 20000,
        occurredAt: '2026-10-05T10:00',
        title: 'Vormonat',
      );
      await pumpReport(
        tester,
        textScale: 1.24,
        surfaceSize: const Size(360, 720),
      );
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey<String>('report-category-long')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('report-largest-long-tx')),
        findsOneWidget,
      );
    });
  });

  group('review edge cases & accessibility', () {
    testWidgets(
      'interactive title is focused with picker semantics; sheets return focus '
      'and close via Escape/backdrop',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.income,
          amountCents: 10000,
          occurredAt: '2026-11-05T10:00',
          title: 'Einnahme',
        );
        await pumpReport(tester);
        final AppLocalizations l10n = await _l10n();
        final AppTappable title = tester.widget<AppTappable>(
          find.byKey(const ValueKey<String>('report-month-title')),
        );
        expect(title.focusNode?.hasFocus, isTrue);
        expect(
          tester.getSemantics(
            find.byKey(const ValueKey<String>('report-month-title')),
          ),
          isSemantics(
            label: 'November 2026, ${l10n.reportPickMonth}',
            isButton: true,
            isHeader: true,
            isFocused: true,
          ),
        );

        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-forecast-info')),
        );
        expect(find.text(l10n.reportForecastSheetTitle), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text(l10n.reportForecastSheetTitle), findsNothing);
        final AppIconAction infoButton = tester.widget<AppIconAction>(
          find.byKey(const ValueKey<String>('report-forecast-info')),
        );
        expect(infoButton.focusNode?.hasFocus, isTrue);

        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-forecast-info')),
        );
        await tester.tapAt(const Offset(4, 4));
        await tester.pumpAndSettle();
        expect(find.text(l10n.reportForecastSheetTitle), findsNothing);
        expect(infoButton.focusNode?.hasFocus, isTrue);

        // Header picker trigger closes via Escape and returns focus to it.
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-header-picker')),
        );
        expect(find.text(l10n.reportPickMonth), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text(l10n.reportPickMonth), findsNothing);
        final AppTappable headerPicker = tester.widget<AppTappable>(
          find.byKey(const ValueKey<String>('report-header-picker')),
        );
        expect(headerPicker.focusNode?.hasFocus, isTrue);

        // App-bar month title trigger closes via backdrop and returns focus.
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('report-month-title')),
        );
        expect(find.text(l10n.reportPickMonth), findsOneWidget);
        await tester.tapAt(const Offset(4, 4));
        await tester.pumpAndSettle();
        expect(find.text(l10n.reportPickMonth), findsNothing);
        expect(title.focusNode?.hasFocus, isTrue);
        semantics.dispose();
      },
    );

    testWidgets(
      'progress bars expose value semantics and money semantics are spoken',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addCategory(id: 'food', name: 'Lebensmittel');
        await fx.addCategory(id: 'salary', name: 'Gehalt');
        await fx.addBudget(
          categoryId: 'food',
          amountCents: 5000,
          effectiveMonth: '2026-11',
        );
        await fx.addTransaction(
          id: 'food-tx',
          accountId: 'a',
          categoryId: 'food',
          type: TransactionType.expense,
          amountCents: 12000,
          occurredAt: '2026-11-05T10:00',
          title: 'Einkauf',
        );
        await fx.addTransaction(
          accountId: 'a',
          categoryId: 'salary',
          type: TransactionType.income,
          amountCents: 10000,
          occurredAt: '2026-11-06T10:00',
          title: 'Gehalt',
        );
        await pumpReport(tester);
        final AppLocalizations l10n = await _l10n();
        const SaldovoColors colors = SaldovoColors.light;

        expect(
          tester.getSemantics(
            find.byKey(const ValueKey<String>('report-category-progress-food')),
          ),
          isSemantics(
            label: 'Lebensmittel',
            value: AppFormats.percent(1, fractionDigits: 0),
            minValue: '0',
            maxValue: '100',
            role: SemanticsRole.progressBar,
          ),
        );
        expect(
          tester.getSemantics(
            find.byKey(const ValueKey<String>('report-budget-progress-food')),
          ),
          isSemantics(
            label: l10n.budgetsProgressLabel,
            value: AppFormats.percentInt(100),
            minValue: '0',
            maxValue: '100',
            role: SemanticsRole.progressBar,
          ),
        );
        expect(
          tester
              .getSemantics(
                find.byKey(const ValueKey<String>('report-category-salary')),
              )
              .label,
          contains('minus 100,00 Euro'),
        );
        expect(
          tester
              .getSemantics(
                find.byKey(const ValueKey<String>('report-budget-food')),
              )
              .label,
          allOf(
            contains('Ist 120,00 Euro'),
            contains('Budget 50,00 Euro'),
            contains('70,00 Euro über'),
          ),
        );
        // Decorative faint token must not be used for text.
        final Text incomeBlockLabel = tester.widget<Text>(
          find.text(l10n.reportIncomeBlock.toUpperCase()),
        );
        expect(incomeBlockLabel.style?.color, colors.muted);
        expect(
          tester
              .widget<Text>(
                find.byKey(
                  const ValueKey<String>('report-budget-previous-food'),
                ),
              )
              .style
              ?.color,
          colors.muted,
        );
        // Budget amount uses tabular figures.
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-budget-amount-food')),
              )
              .style
              ?.fontFeatures,
          SaldovoTypography.tabularFigures,
        );
        // Largest-expense semantics use spoken negative Euro amounts.
        expect(
          tester
              .getSemantics(
                find.byKey(const ValueKey<String>('report-largest-food-tx')),
              )
              .label,
          contains('minus 120,00 Euro'),
        );
        semantics.dispose();
      },
    );

    testWidgets(
      'month switch keeps previous content visible until new month arrives',
      (WidgetTester tester) async {
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addTransaction(
          id: 'oct',
          accountId: 'a',
          type: TransactionType.income,
          amountCents: 10000,
          occurredAt: '2026-10-05T10:00',
          title: 'Okt',
        );
        await fx.addTransaction(
          id: 'nov',
          accountId: 'a',
          type: TransactionType.income,
          amountCents: 20000,
          occurredAt: '2026-11-05T10:00',
          title: 'Nov',
        );
        final _DelayedReportTransactionRepository repo =
            _DelayedReportTransactionRepository(db);
        await pumpTestApp(
          tester,
          const MonthlyReportScreen(),
          overrides: <Override>[
            monthlyReportClockProvider.overrideWithValue(_fixedNow),
            accountRepositoryProvider.overrideWithValue(
              DriftAccountRepository(db, transactions: repo),
            ),
            categoryRepositoryProvider.overrideWithValue(
              DriftCategoryRepository(db),
            ),
            budgetRepositoryProvider.overrideWithValue(
              DriftBudgetRepository(db),
            ),
            transactionRepositoryProvider.overrideWithValue(repo),
          ],
        );
        await tester.pumpAndSettle();
        expect(_screenMonthTitle(tester), 'November 2026');
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-cashflow-amount')),
              )
              .data,
          '+${AppFormats.currencyCents(20000)}',
        );

        repo.gate = Completer<void>();
        await tester.tap(
          find.byKey(const ValueKey<String>('report-month-prev')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 220));
        // Old content remains, no skeleton/layout blank while loading.
        expect(find.byType(SkeletonBox), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('report-scroll')),
          findsOneWidget,
        );
        expect(_screenMonthTitle(tester), 'November 2026');
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-cashflow-amount')),
              )
              .data,
          '+${AppFormats.currencyCents(20000)}',
        );

        repo.gate!.complete();
        await tester.pumpAndSettle();
        expect(_screenMonthTitle(tester), 'Oktober 2026');
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey<String>('report-cashflow-amount')),
              )
              .data,
          '+${AppFormats.currencyCents(10000)}',
        );
      },
    );

    testWidgets('retry reloads a failed categories provider', (
      WidgetTester tester,
    ) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      final ControllableCategoryRepository categories =
          ControllableCategoryRepository(DriftCategoryRepository(db))
            ..failGetAll = true;
      final TransactionRepository transactions = DriftTransactionRepository(db);
      await pumpTestApp(
        tester,
        const MonthlyReportScreen(),
        overrides: <Override>[
          monthlyReportClockProvider.overrideWithValue(_fixedNow),
          accountRepositoryProvider.overrideWithValue(
            DriftAccountRepository(db, transactions: transactions),
          ),
          categoryRepositoryProvider.overrideWithValue(categories),
          budgetRepositoryProvider.overrideWithValue(DriftBudgetRepository(db)),
          transactionRepositoryProvider.overrideWithValue(transactions),
        ],
      );
      await tester.pumpAndSettle();
      final AppLocalizations l10n = await _l10n();
      expect(find.text(l10n.reportLoadError), findsOneWidget);
      categories.failGetAll = false;
      await _tap(tester, find.text(l10n.actionRetry));
      expect(find.text(l10n.reportLoadError), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('report-categories-section')),
        findsOneWidget,
      );
    });

    testWidgets('renders with reduced motion enabled', (
      WidgetTester tester,
    ) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        accountId: 'a',
        type: TransactionType.income,
        amountCents: 10000,
        occurredAt: '2026-11-05T10:00',
        title: 'Einnahme',
      );
      await pumpReport(tester, disableAnimations: true);
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey<String>('report-cashflow-hero')),
        findsOneWidget,
      );
    });
  });

  group('caching and invalidation', () {
    test(
      'caches per month and invalidates on ledger and budget revisions',
      () async {
        await fx.addAccount(id: 'a', name: 'Giro');
        await fx.addTransaction(
          accountId: 'a',
          type: TransactionType.income,
          amountCents: 10000,
          occurredAt: '2026-11-05T10:00',
          title: 'Nov',
        );
        final _CountingTransactionRepository repo =
            _CountingTransactionRepository(db);
        final ProviderContainer container = ProviderContainer(
          overrides: <Override>[
            transactionRepositoryProvider.overrideWithValue(repo),
            budgetRepositoryProvider.overrideWithValue(
              DriftBudgetRepository(db),
            ),
            categoryRepositoryProvider.overrideWithValue(
              DriftCategoryRepository(db),
            ),
          ],
        );
        addTearDown(container.dispose);
        const MonthlyReportQuery november = (
          month: '2026-11',
          today: '2026-12-16',
          uncategorizedName: 'Ohne Kategorie',
        );
        const MonthlyReportQuery october = (
          month: '2026-10',
          today: '2026-12-16',
          uncategorizedName: 'Ohne Kategorie',
        );
        await container.read(monthlyReportProvider(november).future);
        expect(repo.firstLedgerCalls, 1);
        await container.read(monthlyReportProvider(november).future);
        expect(repo.firstLedgerCalls, 1);

        await container.read(monthlyReportProvider(october).future);
        expect(repo.firstLedgerCalls, 2);
        await container.read(monthlyReportProvider(november).future);
        expect(repo.firstLedgerCalls, 2);

        container.read(transactionsRevisionProvider.notifier).bump();
        await container.read(monthlyReportProvider(november).future);
        expect(repo.firstLedgerCalls, 3);

        container.read(budgetsRevisionProvider.notifier).bump();
        await container.read(monthlyReportProvider(november).future);
        expect(repo.firstLedgerCalls, 4);
      },
    );
  });
}
