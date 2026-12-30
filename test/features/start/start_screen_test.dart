import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/theme/app_colors.dart';
import 'package:saldovo/core/widgets/delayed_skeleton.dart';
import 'package:saldovo/features/accounts/data/account_repository_provider.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/accounts/domain/account_repository.dart';
import 'package:saldovo/features/accounts/presentation/account_detail_screen.dart';
import 'package:saldovo/features/budgets/data/budget_repository_provider.dart';
import 'package:saldovo/features/budgets/data/drift_budget_repository.dart';
import 'package:saldovo/features/budgets/domain/budget_repository.dart';
import 'package:saldovo/features/categories/data/category_repository_provider.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/categories/domain/category_repository.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/data/transaction_repository_provider.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';
import 'package:saldovo/features/transactions/presentation/capture_screen.dart';
import 'package:saldovo/features/transactions/presentation/transactions_revision.dart';
import 'package:saldovo/features/transactions/presentation/transactions_screen.dart';

import '../../helpers/controllable_account_repository.dart';
import '../../helpers/database_fixture.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/router_app.dart';

DateTime _fixedNow() => DateTime(2026, 12, 24, 12);

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _descendantText(Key key, String text) {
  return find.descendant(of: find.byKey(key), matching: find.text(text));
}

class _DelayedStatsTransactionRepository extends DriftTransactionRepository {
  _DelayedStatsTransactionRepository(super.db);

  final Completer<void> gate = Completer<void>();

  @override
  Future<TransactionPeriodTotals> periodTotals({
    required String fromDate,
    required String toDate,
  }) async {
    await gate.future;
    return super.periodTotals(fromDate: fromDate, toDate: toDate);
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

  Future<void> pumpStart(
    WidgetTester tester, {
    DateTime Function()? clock,
    AccountRepository? accountRepository,
    CategoryRepository? categoryRepository,
    BudgetRepository? budgetRepository,
    TransactionRepository? transactionRepository,
    double textScale = 1,
    Size? surfaceSize,
  }) async {
    final TransactionRepository transactions =
        transactionRepository ?? DriftTransactionRepository(db);
    final AccountRepository accounts =
        accountRepository ??
        DriftAccountRepository(db, transactions: transactions);
    final CategoryRepository categories =
        categoryRepository ?? DriftCategoryRepository(db);
    final BudgetRepository budgets =
        budgetRepository ?? DriftBudgetRepository(db);
    await pumpTestApp(
      tester,
      StartScreen(clock: clock ?? _fixedNow),
      textScale: textScale,
      surfaceSize: surfaceSize,
      overrides: <Override>[
        accountRepositoryProvider.overrideWithValue(accounts),
        categoryRepositoryProvider.overrideWithValue(categories),
        budgetRepositoryProvider.overrideWithValue(budgets),
        transactionRepositoryProvider.overrideWithValue(transactions),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('without accounts shows header, zero hero and account CTA', (
    WidgetTester tester,
  ) async {
    await pumpStart(tester);
    final AppLocalizations l10n = await _l10n();

    expect(find.text(l10n.startRunningMonth), findsOneWidget);
    expect(find.text('Dezember 2026'), findsOneWidget);
    expect(find.text(l10n.startLocalBadge), findsOneWidget);
    expect(find.text(l10n.startNoAccountsTitle), findsOneWidget);
    expect(find.text(l10n.startNoAccountsDescription), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, l10n.onboardingCreateAccount),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('start-hero-amount')))
          .data,
      AppFormats.currencyCents(0),
    );
    expect(
      find.byKey(const ValueKey<String>('start-categories-section')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('start-recent-section')),
      findsNothing,
    );
  });

  testWidgets(
    'shows active accounts two-column with signed balances and net worth '
    'including archived accounts',
    (WidgetTester tester) async {
      final Account asset = await fx.addAccount(
        id: 'asset',
        name: 'Girokonto',
        sortOrder: 0,
      );
      final Account liability = await fx.addAccount(
        id: 'liability',
        name: 'Kreditkarte',
        type: AccountType.liability,
        icon: AccountIcon.card,
        sortOrder: 0,
      );
      await fx.addAccount(
        id: 'archived',
        name: 'Altkonto',
        sortOrder: 1,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addTransaction(
        accountId: asset.id,
        type: TransactionType.income,
        amountCents: 10000,
      );
      await fx.addTransaction(
        accountId: asset.id,
        type: TransactionType.expense,
        amountCents: 2500,
      );
      await fx.addTransaction(
        accountId: liability.id,
        type: TransactionType.expense,
        amountCents: 3000,
      );
      await fx.addTransaction(
        accountId: 'archived',
        type: TransactionType.income,
        amountCents: 2000,
      );

      await pumpStart(tester);
      final AppLocalizations l10n = await _l10n();

      expect(find.text('Girokonto'), findsOneWidget);
      expect(find.text('Kreditkarte'), findsOneWidget);
      expect(find.text('Altkonto'), findsNothing);
      expect(
        _descendantText(
          const ValueKey<String>('start-account-asset'),
          AppFormats.currencyCents(7500),
        ),
        findsOneWidget,
      );
      expect(
        _descendantText(
          const ValueKey<String>('start-account-liability'),
          AppFormats.currencyCents(-3000),
        ),
        findsOneWidget,
      );
      expect(
        _descendantText(
          const ValueKey<String>('start-net-worth'),
          AppFormats.currencyCents(6500),
        ),
        findsOneWidget,
      );
      expect(find.text(l10n.startNetWorthTitle.toUpperCase()), findsOneWidget);

      final Offset giro = tester.getTopLeft(find.text('Girokonto'));
      final Offset karte = tester.getTopLeft(find.text('Kreditkarte'));
      expect(karte.dx, greaterThan(giro.dx + 50));
      expect((karte.dy - giro.dy).abs(), lessThan(1));
    },
  );

  testWidgets('accounts grid uses two columns on phone width', (
    WidgetTester tester,
  ) async {
    for (int index = 0; index < 4; index++) {
      final String id = String.fromCharCode('a'.codeUnitAt(0) + index);
      await fx.addAccount(id: id, name: 'Konto $id', sortOrder: index);
    }
    await pumpStart(tester, surfaceSize: const Size(390, 800));

    final Set<double> topDys = <double>{
      for (final String id in <String>['a', 'b', 'c', 'd'])
        tester.getTopLeft(find.byKey(ValueKey<String>('start-account-$id'))).dy,
    };
    expect(topDys, hasLength(2));
  });

  testWidgets('accounts grid expands to four columns on wide width', (
    WidgetTester tester,
  ) async {
    for (int index = 0; index < 4; index++) {
      final String id = String.fromCharCode('a'.codeUnitAt(0) + index);
      await fx.addAccount(id: id, name: 'Konto $id', sortOrder: index);
    }
    await pumpStart(tester, surfaceSize: const Size(1024, 800));

    final Set<double> topDys = <double>{
      for (final String id in <String>['a', 'b', 'c', 'd'])
        tester.getTopLeft(find.byKey(ValueKey<String>('start-account-$id'))).dy,
    };
    expect(topDys, hasLength(1));
    final Size firstCard = tester.getSize(
      find.byKey(const ValueKey<String>('start-account-a')),
    );
    expect(firstCard.width, greaterThanOrEqualTo(140));
  });

  testWidgets('accounts grid keeps three columns on fractional width', (
    WidgetTester tester,
  ) async {
    for (int index = 0; index < 3; index++) {
      final String id = String.fromCharCode('a'.codeUnitAt(0) + index);
      await fx.addAccount(id: id, name: 'Konto $id', sortOrder: index);
    }
    await pumpStart(tester, surfaceSize: const Size(476.8, 800));

    final Set<double> topDys = <double>{
      for (final String id in <String>['a', 'b', 'c'])
        tester.getTopLeft(find.byKey(ValueKey<String>('start-account-$id'))).dy,
    };
    expect(topDys, hasLength(1));
  });

  testWidgets(
    'accounts grid stays single-column-safe at narrow width with large text',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Girokonto');
      await pumpStart(tester, surfaceSize: const Size(320, 800), textScale: 2);

      expect(tester.takeException(), isNull);
      final Size card = tester.getSize(
        find.byKey(const ValueKey<String>('start-account-a')),
      );
      expect(card.width, greaterThan(0));
    },
  );

  testWidgets('only archived accounts show active-empty hint and net worth', (
    WidgetTester tester,
  ) async {
    final Account archived = await fx.addAccount(
      id: 'archived',
      name: 'Altkonto',
      archivedAt: DateTime.utc(2026, 1, 1),
    );
    await fx.addTransaction(
      accountId: archived.id,
      type: TransactionType.income,
      amountCents: 4200,
    );
    await pumpStart(tester);
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.startActiveAccountsEmpty), findsOneWidget);
    expect(find.text('Altkonto'), findsNothing);
    expect(
      _descendantText(
        const ValueKey<String>('start-net-worth'),
        AppFormats.currencyCents(4200),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'phase A shows expenses hero, stand date and expense comparison',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'giro', name: 'Girokonto');
      await fx.addCategory(id: 'food', name: 'Lebensmittel');
      await fx.addTransaction(
        id: 'dec-expense',
        accountId: 'giro',
        categoryId: 'food',
        type: TransactionType.expense,
        amountCents: 5000,
        occurredAt: '2026-12-10T10:00',
      );
      await fx.addTransaction(
        id: 'nov-expense',
        accountId: 'giro',
        categoryId: 'food',
        type: TransactionType.expense,
        amountCents: 4000,
        occurredAt: '2026-11-12T10:00',
      );
      await pumpStart(tester);

      const Key heroKey = ValueKey<String>('start-hero');
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('start-hero-amount')))
            .data,
        AppFormats.currencyCents(5000),
      );
      expect(_descendantText(heroKey, 'Im Dezember bisher'), findsOneWidget);
      expect(
        _descendantText(const ValueKey<String>('start-hero-badge'), 'Ausgaben'),
        findsOneWidget,
      );
      expect(
        _descendantText(
          heroKey,
          'Einnahmen noch nicht erfasst · Stand 24. Dezember',
        ),
        findsOneWidget,
      );
      expect(_descendantText(heroKey, 'noch keine Einnahmen'), findsOneWidget);
      expect(
        _descendantText(heroKey, AppFormats.currencyCents(0)),
        findsOneWidget,
      );
      expect(
        _descendantText(heroKey, AppFormats.currencyCents(-5000)),
        findsOneWidget,
      );
      expect(_descendantText(heroKey, '+25,0 %'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(heroKey),
          matching: find.textContaining('Sparquote'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(heroKey),
          matching: find.text('Cashflow'),
        ),
        findsNothing,
      );
      expect(
        find.text('Ausgaben pro Kategorie · Vergleich: 1.–24. November'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'phase B shows cashflow hero with comparison period and savings rate',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'giro', name: 'Girokonto');
      await fx.addTransaction(
        accountId: 'giro',
        type: TransactionType.income,
        amountCents: 10000,
        occurredAt: '2026-12-02T10:00',
      );
      await fx.addTransaction(
        accountId: 'giro',
        type: TransactionType.expense,
        amountCents: 5000,
        occurredAt: '2026-12-03T10:00',
      );
      await fx.addTransaction(
        accountId: 'giro',
        type: TransactionType.income,
        amountCents: 10000,
        occurredAt: '2026-11-05T10:00',
      );
      await fx.addTransaction(
        accountId: 'giro',
        type: TransactionType.expense,
        amountCents: 6000,
        occurredAt: '2026-11-10T10:00',
      );
      await pumpStart(tester);

      const Key heroKey = ValueKey<String>('start-hero');
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('start-hero-amount')))
            .data,
        '+${AppFormats.currencyCents(5000)}',
      );
      expect(
        _descendantText(const ValueKey<String>('start-hero-badge'), 'Cashflow'),
        findsOneWidget,
      );
      expect(
        _descendantText(
          heroKey,
          '+25,0 % vs. 1.–24. November · 50,0 % Sparquote',
        ),
        findsOneWidget,
      );
      expect(
        _descendantText(heroKey, '+${AppFormats.currencyCents(10000)}'),
        findsOneWidget,
      );
      expect(
        _descendantText(heroKey, AppFormats.currencyCents(-5000)),
        findsOneWidget,
      );
      expect(_descendantText(heroKey, '+100,0 %'), findsNothing);
    },
  );

  testWidgets(
    'a refund as first income switches to phase B and nets the category',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'giro', name: 'Girokonto');
      await fx.addCategory(id: 'food', name: 'Lebensmittel');
      await fx.addTransaction(
        accountId: 'giro',
        categoryId: 'food',
        type: TransactionType.expense,
        amountCents: 10000,
        occurredAt: '2026-12-03T10:00',
      );
      await fx.addTransaction(
        accountId: 'giro',
        categoryId: 'food',
        type: TransactionType.income,
        amountCents: 2500,
        occurredAt: '2026-12-04T10:00',
      );
      await pumpStart(tester);

      const Key heroKey = ValueKey<String>('start-hero');
      expect(
        _descendantText(const ValueKey<String>('start-hero-badge'), 'Cashflow'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('start-hero-amount')))
            .data,
        AppFormats.currencyCents(-7500),
      );
      expect(
        find.descendant(
          of: find.byKey(heroKey),
          matching: find.textContaining('Sparquote'),
        ),
        findsOneWidget,
      );
      expect(
        _descendantText(
          const ValueKey<String>('start-category-food'),
          AppFormats.currencyCents(7500),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('comparison caps the previous period at the previous month end', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'giro', name: 'Girokonto');
    await fx.addTransaction(
      accountId: 'giro',
      type: TransactionType.income,
      amountCents: 10000,
      occurredAt: '2026-03-05T10:00',
    );
    await fx.addTransaction(
      accountId: 'giro',
      type: TransactionType.income,
      amountCents: 5000,
      occurredAt: '2026-02-28T10:00',
    );
    await fx.addTransaction(
      accountId: 'giro',
      type: TransactionType.income,
      amountCents: 10000,
      occurredAt: '2026-01-31T10:00',
    );
    await pumpStart(tester, clock: () => DateTime(2026, 3, 31, 12));

    const Key heroKey = ValueKey<String>('start-hero');
    expect(_descendantText(heroKey, 'Im März bisher'), findsOneWidget);
    expect(
      _descendantText(
        heroKey,
        '+100,0 % vs. 1.–28. Februar · 100,0 % Sparquote',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'comparison with negative previous cashflow uses absolute baseline',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'giro', name: 'Girokonto');
      await fx.addTransaction(
        accountId: 'giro',
        type: TransactionType.income,
        amountCents: 10000,
        occurredAt: '2026-12-02T10:00',
      );
      await fx.addTransaction(
        accountId: 'giro',
        type: TransactionType.expense,
        amountCents: 15000,
        occurredAt: '2026-12-03T10:00',
      );
      await fx.addTransaction(
        accountId: 'giro',
        type: TransactionType.income,
        amountCents: 1000,
        occurredAt: '2026-11-05T10:00',
      );
      await fx.addTransaction(
        accountId: 'giro',
        type: TransactionType.expense,
        amountCents: 11000,
        occurredAt: '2026-11-06T10:00',
      );
      await pumpStart(tester);

      expect(
        _descendantText(
          const ValueKey('start-hero'),
          '+50,0 % vs. 1.–24. November · −50,0 % Sparquote',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('phase switches when the first income is added', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'giro', name: 'Girokonto');
    await fx.addTransaction(
      accountId: 'giro',
      type: TransactionType.expense,
      amountCents: 5000,
      occurredAt: '2026-12-10T10:00',
    );
    await pumpStart(tester);
    expect(
      _descendantText(const ValueKey('start-hero-badge'), 'Ausgaben'),
      findsOneWidget,
    );

    await fx.addTransaction(
      accountId: 'giro',
      type: TransactionType.income,
      amountCents: 20000,
      occurredAt: '2026-12-11T10:00',
    );
    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(StartScreen)),
    );
    container.read(transactionsRevisionProvider.notifier).bump();
    await tester.pumpAndSettle();

    expect(
      _descendantText(const ValueKey('start-hero-badge'), 'Cashflow'),
      findsOneWidget,
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('start-hero-amount'))).data,
      '+${AppFormats.currencyCents(15000)}',
    );
  });

  testWidgets(
    'categories show top 6 plus budgeted rows deduplicated capped at 10 and '
    'sorted by actual descending',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'giro', name: 'Girokonto');
      for (int i = 1; i <= 12; i++) {
        await fx.addCategory(id: 'c$i', name: 'Kategorie $i');
        await fx.addTransaction(
          accountId: 'giro',
          categoryId: 'c$i',
          type: TransactionType.expense,
          amountCents: (13 - i) * 1000,
          occurredAt: '2026-12-05T10:00',
        );
      }
      for (final String id in <String>['c1', 'c7', 'c8', 'c9', 'c10', 'c11']) {
        await fx.addBudget(
          categoryId: id,
          amountCents: 20000,
          effectiveMonth: '2026-12',
        );
      }
      await pumpStart(tester);

      for (int i = 1; i <= 10; i++) {
        expect(
          find.byKey(ValueKey<String>('start-category-c$i')),
          findsOneWidget,
          reason: 'c$i should be shown',
        );
      }
      expect(
        find.byKey(const ValueKey<String>('start-category-c11')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('start-category-c12')),
        findsNothing,
      );
      final Finder c1 = find.byKey(const ValueKey<String>('start-category-c1'));
      expect(
        find.descendant(
          of: c1,
          matching: find.byKey(const ValueKey('start-budget-amount-c1')),
        ),
        findsOneWidget,
      );
      for (int i = 1; i < 10; i++) {
        final Offset current = tester.getTopLeft(
          find.byKey(ValueKey<String>('start-category-c$i')),
        );
        final Offset next = tester.getTopLeft(
          find.byKey(ValueKey<String>('start-category-c${i + 1}')),
        );
        expect(current.dy, lessThan(next.dy));
      }
    },
  );

  testWidgets(
    'archived category with budget appears at zero with badge and without '
    'separate budget empty state',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'giro', name: 'Girokonto');
      await fx.addCategory(
        id: 'archived',
        name: 'Alt',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addBudget(
        categoryId: 'archived',
        amountCents: 5000,
        effectiveMonth: '2026-12',
      );
      await pumpStart(tester);
      final AppLocalizations l10n = await _l10n();

      final Finder row = find.byKey(
        const ValueKey<String>('start-category-archived'),
      );
      expect(row, findsOneWidget);
      expect(
        _descendantText(
          const ValueKey<String>('start-category-archived'),
          l10n.categoriesArchivedBadge,
        ),
        findsOneWidget,
      );
      expect(
        _descendantText(
          const ValueKey<String>('start-category-archived'),
          AppFormats.currencyCents(0),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('start-budget-amount-archived'),
              ),
            )
            .data,
        AppFormats.currencyCents(5000),
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('start-budget-remaining-archived'),
              ),
            )
            .data,
        '${AppFormats.currencyCents(5000)} übrig',
      );
      expect(find.text(l10n.budgetsEmptyTitle), findsNothing);
    },
  );

  testWidgets(
    'budget rows use primary green normally and warm accent tokens over budget',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'giro', name: 'Girokonto');
      await fx.addCategory(id: 'over', name: 'Über');
      await fx.addCategory(id: 'under', name: 'Unter');
      await fx.addCategory(id: 'plain', name: 'Ohne Budget');
      await fx.addBudget(
        categoryId: 'over',
        amountCents: 10000,
        effectiveMonth: '2026-12',
      );
      await fx.addBudget(
        categoryId: 'under',
        amountCents: 20000,
        effectiveMonth: '2026-12',
      );
      await fx.addTransaction(
        accountId: 'giro',
        categoryId: 'over',
        amountCents: 12000,
        occurredAt: '2026-12-05T10:00',
      );
      await fx.addTransaction(
        accountId: 'giro',
        categoryId: 'under',
        amountCents: 4000,
        occurredAt: '2026-12-06T10:00',
      );
      await fx.addTransaction(
        accountId: 'giro',
        categoryId: 'plain',
        amountCents: 6000,
        occurredAt: '2026-12-07T10:00',
      );
      await pumpStart(tester);

      const SaldovoColors colors = SaldovoColors.light;
      final LinearProgressIndicator overBar = tester
          .widget<LinearProgressIndicator>(
            find.byKey(const ValueKey<String>('start-category-bar-over')),
          );
      expect(overBar.value, 1);
      expect(overBar.color, colors.accent);
      final Text overPercent = tester.widget<Text>(
        find.byKey(const ValueKey<String>('start-budget-percent-over')),
      );
      expect(overPercent.data, AppFormats.percentInt(120));
      expect(overPercent.style?.color, colors.accentText);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('start-budget-remaining-over')),
            )
            .data,
        '${AppFormats.currencyCents(2000)} über',
      );

      final LinearProgressIndicator underBar = tester
          .widget<LinearProgressIndicator>(
            find.byKey(const ValueKey<String>('start-category-bar-under')),
          );
      expect(underBar.value, closeTo(0.2, 0.0001));
      expect(underBar.color, colors.primary);
      final Text underPercent = tester.widget<Text>(
        find.byKey(const ValueKey<String>('start-budget-percent-under')),
      );
      expect(underPercent.style?.color, colors.primary);
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('start-budget-remaining-under'),
              ),
            )
            .data,
        '${AppFormats.currencyCents(16000)} übrig',
      );

      final LinearProgressIndicator plainBar = tester
          .widget<LinearProgressIndicator>(
            find.byKey(const ValueKey<String>('start-category-bar-plain')),
          );
      expect(plainBar.value, closeTo(0.5, 0.0001));
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('start-category-comparison-plain'),
              ),
            )
            .data,
        'neu',
      );
    },
  );

  testWidgets(
    'recent bookings show up to five newest rows with day, details, badges '
    'and signed amounts',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'giro', name: 'Girokonto');
      await fx.addAccount(id: 'savings', name: 'Tagesgeld', sortOrder: 1);
      await fx.addCategory(id: 'food', name: 'Lebensmittel');
      for (int day = 1; day <= 7; day++) {
        await fx.addTransaction(
          id: 'tx-$day',
          accountId: 'giro',
          categoryId: 'food',
          type: TransactionType.expense,
          amountCents: day * 100,
          occurredAt: '2026-12-0${day}T10:00',
          title: 'Buchung $day',
        );
      }
      await fx.addTransaction(
        id: 'tx-transfer',
        accountId: 'giro',
        targetAccountId: 'savings',
        type: TransactionType.transfer,
        amountCents: 5000,
        occurredAt: '2026-12-08T10:00',
        title: 'Sparen',
      );
      await fx.addTransaction(
        id: 'tx-adjustment',
        accountId: 'giro',
        type: TransactionType.adjustment,
        amountCents: 1000,
        occurredAt: '2026-12-09T10:00',
        title: 'Saldenabgleich',
      );
      await pumpStart(tester);
      final AppLocalizations l10n = await _l10n();

      expect(
        find.byKey(const ValueKey<String>('start-recent-tx-adjustment')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('start-recent-tx-transfer')),
        findsOneWidget,
      );
      for (int day = 5; day <= 7; day++) {
        expect(
          find.byKey(ValueKey<String>('start-recent-tx-$day')),
          findsOneWidget,
        );
      }
      for (int day = 1; day <= 4; day++) {
        expect(
          find.byKey(ValueKey<String>('start-recent-tx-$day')),
          findsNothing,
        );
      }
      expect(
        _descendantText(
          const ValueKey<String>('start-recent-tx-7'),
          '7. Dezember · Lebensmittel · Girokonto',
        ),
        findsOneWidget,
      );
      expect(
        _descendantText(
          const ValueKey<String>('start-recent-tx-transfer'),
          '8. Dezember · Girokonto → Tagesgeld',
        ),
        findsOneWidget,
      );
      expect(
        _descendantText(
          const ValueKey<String>('start-recent-tx-adjustment'),
          l10n.adjustmentBadge,
        ),
        findsOneWidget,
      );
      expect(
        _descendantText(
          const ValueKey<String>('start-recent-tx-7'),
          AppFormats.currencyCents(-700),
        ),
        findsOneWidget,
      );
      expect(
        _descendantText(
          const ValueKey<String>('start-recent-tx-transfer'),
          AppFormats.currencyCents(5000),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'finds net worth last with current month delta including adjustments and '
    'archived accounts',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'giro', name: 'Girokonto');
      await fx.addAccount(
        id: 'archived',
        name: 'Altkonto',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addTransaction(
        id: 'nov-active',
        accountId: 'giro',
        type: TransactionType.income,
        amountCents: 10000,
        occurredAt: '2026-11-10T10:00',
      );
      await fx.addTransaction(
        id: 'nov-archived',
        accountId: 'archived',
        type: TransactionType.income,
        amountCents: 5000,
        occurredAt: '2026-11-11T10:00',
      );
      await fx.addTransaction(
        id: 'dec-adjustment',
        accountId: 'giro',
        type: TransactionType.adjustment,
        amountCents: 1000,
        occurredAt: '2026-12-05T10:00',
        title: 'Saldenabgleich',
      );
      await fx.addTransaction(
        id: 'dec-expense',
        accountId: 'giro',
        type: TransactionType.expense,
        amountCents: 500,
        occurredAt: '2026-12-06T10:00',
      );
      await pumpStart(tester);

      expect(
        _descendantText(
          const ValueKey<String>('start-net-worth'),
          AppFormats.currencyCents(15500),
        ),
        findsOneWidget,
      );
      expect(
        _descendantText(
          const ValueKey<String>('start-net-worth'),
          '+${AppFormats.currencyCents(500)} im Dezember',
        ),
        findsOneWidget,
      );
      final double recentTop = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('start-recent-section')),
          )
          .dy;
      final double netWorthTop = tester
          .getTopLeft(find.byKey(const ValueKey<String>('start-net-worth')))
          .dy;
      expect(netWorthTop, greaterThan(recentTop));
    },
  );

  testWidgets(
    'empty month keeps accounts and net worth and shows empty states',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'giro', name: 'Girokonto');
      await fx.addTransaction(
        accountId: 'giro',
        type: TransactionType.income,
        amountCents: 10000,
        occurredAt: '2026-11-10T10:00',
      );
      await pumpStart(tester);
      final AppLocalizations l10n = await _l10n();

      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('start-hero-amount')))
            .data,
        AppFormats.currencyCents(0),
      );
      expect(find.text('Noch keine Buchungen im Dezember'), findsOneWidget);
      expect(find.text('Girokonto'), findsOneWidget);
      expect(
        _descendantText(
          const ValueKey<String>('start-net-worth'),
          AppFormats.currencyCents(10000),
        ),
        findsOneWidget,
      );
      expect(find.text(l10n.startCategoriesEmptyTitle), findsOneWidget);
      expect(find.text(l10n.startRecentEmptyTitle), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, l10n.transactionsCreateFirst),
        findsOneWidget,
      );
    },
  );

  testWidgets('tapping an account card opens the account detail', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'giro', name: 'Girokonto');
    await pumpRouterApp(tester, db, initialLocation: '/start');
    await _tap(tester, find.text('Girokonto'));
    expect(find.byType(AccountDetailScreen), findsOneWidget);
  });

  testWidgets(
    'category tap opens filtered transactions, Alle opens unfiltered',
    (WidgetTester tester) async {
      final DateTime now = DateTime.now();
      final String date =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}T10:00';
      await fx.addAccount(id: 'giro', name: 'Girokonto');
      await fx.addCategory(id: 'food', name: 'Lebensmittel');
      await fx.addTransaction(
        id: 'tx',
        accountId: 'giro',
        categoryId: 'food',
        amountCents: 1000,
        occurredAt: date,
        title: 'Einkauf',
      );
      final router = await pumpRouterApp(tester, db, initialLocation: '/start');

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('start-category-food')),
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

      router.go('/start');
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('start-categories-all')),
      );
      expect(find.byType(TransactionsScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-period')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-category')),
        findsNothing,
      );
    },
  );

  testWidgets('budget row tap opens filtered list, not the budget editor', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime.now();
    final String date =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}T10:00';
    await fx.addAccount(id: 'giro', name: 'Girokonto');
    await fx.addCategory(id: 'food', name: 'Lebensmittel');
    await fx.addBudget(
      categoryId: 'food',
      amountCents: 10000,
      effectiveMonth: '${now.year}-${now.month.toString().padLeft(2, '0')}',
    );
    await fx.addTransaction(
      accountId: 'giro',
      categoryId: 'food',
      amountCents: 1000,
      occurredAt: date,
      title: 'Einkauf',
    );
    await pumpRouterApp(tester, db, initialLocation: '/start');
    final AppLocalizations l10n = await _l10n();

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('start-category-food')),
    );
    expect(find.byType(TransactionsScreen), findsOneWidget);
    expect(find.text(l10n.budgetsEditSheetTitle), findsNothing);
  });

  testWidgets('editing a budget refreshes the start page categories', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime.now();
    final String month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final String date =
        '$month-'
        '${now.day.toString().padLeft(2, '0')}T10:00';
    await fx.addAccount(id: 'giro', name: 'Girokonto');
    await fx.addCategory(id: 'food', name: 'Lebensmittel');
    await fx.addBudget(
      categoryId: 'food',
      amountCents: 10000,
      effectiveMonth: month,
    );
    await fx.addTransaction(
      accountId: 'giro',
      categoryId: 'food',
      amountCents: 2000,
      occurredAt: date,
      title: 'Einkauf',
    );
    final router = await pumpRouterApp(tester, db, initialLocation: '/start');
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('start-budget-amount-food')),
          )
          .data,
      AppFormats.currencyCents(10000),
    );

    router.go('/more/entry/budgets');
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const ValueKey<String>('budget-row-food')));
    final Finder amountField = find.byKey(
      const ValueKey<String>('budget-amount-field'),
    );
    await tester.enterText(amountField, '250,00');
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('budget-save-button')),
    );
    router.go('/start');
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('start-budget-amount-food')),
          )
          .data,
      AppFormats.currencyCents(25000),
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('start-budget-remaining-food')),
          )
          .data,
      '${AppFormats.currencyCents(23000)} übrig',
    );
  });

  testWidgets('recent tap opens detail and recent Alle opens list', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime.now();
    final String date =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}T10:00';
    await fx.addAccount(id: 'giro', name: 'Girokonto');
    await fx.addTransaction(
      id: 'tx',
      accountId: 'giro',
      amountCents: 1000,
      occurredAt: date,
      title: 'Einkauf',
    );
    await pumpRouterApp(tester, db, initialLocation: '/start');
    final AppLocalizations l10n = await _l10n();

    await _tap(tester, find.byKey(const ValueKey<String>('start-recent-tx')));
    expect(find.text(l10n.transactionsDetailTitle), findsOneWidget);
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const ValueKey<String>('start-recent-all')));
    expect(find.byType(TransactionsScreen), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('transactions-filter-chip-period')),
      findsNothing,
    );
  });

  testWidgets('recent empty CTA opens capture', (WidgetTester tester) async {
    await fx.addAccount(id: 'giro', name: 'Girokonto');
    await fx.addTransaction(
      accountId: 'giro',
      type: TransactionType.income,
      amountCents: 10000,
      occurredAt: '2020-01-10T10:00',
    );
    await pumpRouterApp(tester, db, initialLocation: '/start');
    final AppLocalizations l10n = await _l10n();
    await _tap(
      tester,
      find.widgetWithText(FilledButton, l10n.transactionsCreateFirst),
    );
    expect(find.byType(CaptureScreen), findsOneWidget);
  });

  testWidgets(
    'editing an adjustment updates the start overview balance and net worth',
    (WidgetTester tester) async {
      final DateTime now = DateTime.now();
      final String date =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}T09:00';
      await fx.addAccount(id: 'giro', name: 'Girokonto');
      await fx.addTransaction(
        id: 'opening',
        accountId: 'giro',
        type: TransactionType.adjustment,
        amountCents: 10000,
        occurredAt: date,
        title: 'Anfangsbestand',
      );
      await pumpRouterApp(tester, db, initialLocation: '/start');
      expect(
        _descendantText(
          const ValueKey<String>('start-account-giro'),
          AppFormats.currencyCents(10000),
        ),
        findsOneWidget,
      );

      await _tap(tester, find.text('Girokonto'));
      expect(find.byType(AccountDetailScreen), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('account-tx-opening')),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('adjustment-amount-field')),
        '150',
      );
      final Finder save = find.byKey(
        const ValueKey<String>('adjustment-save-button'),
      );
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await _tap(tester, save);

      await _tap(tester, find.bySemanticsLabel('Zurück'));
      expect(find.byType(StartScreen), findsOneWidget);
      expect(
        _descendantText(
          const ValueKey<String>('start-account-giro'),
          AppFormats.currencyCents(15000),
        ),
        findsOneWidget,
      );
      expect(
        _descendantText(
          const ValueKey<String>('start-net-worth'),
          AppFormats.currencyCents(15000),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('loading skeleton waits ~150 ms and then shows structure', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'giro', name: 'Girokonto');
    final _DelayedStatsTransactionRepository repo =
        _DelayedStatsTransactionRepository(db);
    await pumpTestApp(
      tester,
      const StartScreen(clock: _fixedNow),
      overrides: <Override>[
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
      find.byKey(const ValueKey<String>('start-skeleton')),
      findsOneWidget,
    );

    repo.gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonBox), findsNothing);
    expect(find.text('Girokonto'), findsOneWidget);
  });

  testWidgets('load error shows screen error with retry', (
    WidgetTester tester,
  ) async {
    final TransactionRepository transactions = DriftTransactionRepository(db);
    final ControllableAccountRepository accounts =
        ControllableAccountRepository(
          DriftAccountRepository(db, transactions: transactions),
        )..failGetAll = true;
    await pumpStart(tester, accountRepository: accounts);
    final AppLocalizations l10n = await _l10n();

    expect(find.text(l10n.startLoadError), findsOneWidget);
    expect(find.text(l10n.errorUnexpected), findsOneWidget);
    accounts.failGetAll = false;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.text(l10n.startLoadError), findsNothing);
    expect(find.text(l10n.startNoAccountsTitle), findsOneWidget);
  });

  testWidgets('start page reflows at large text scale', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'giro', name: 'Girokonto');
    await fx.addCategory(id: 'food', name: 'Lebensmittel');
    await fx.addBudget(
      categoryId: 'food',
      amountCents: 10000,
      effectiveMonth: '2026-12',
    );
    await fx.addTransaction(
      accountId: 'giro',
      categoryId: 'food',
      amountCents: 12000,
      occurredAt: '2026-12-05T10:00',
    );
    await pumpStart(tester, textScale: 1.24, surfaceSize: const Size(360, 720));
    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey<String>('start-category-food')),
      findsOneWidget,
    );
  });
}
