import 'dart:ui' show SemanticsRole;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/theme/app_colors.dart';
import 'package:saldovo/features/budgets/data/budget_repository_provider.dart';
import 'package:saldovo/features/budgets/data/drift_budget_repository.dart';
import 'package:saldovo/features/budgets/domain/budget.dart';
import 'package:saldovo/features/budgets/domain/budget_repository.dart';
import 'package:saldovo/features/budgets/presentation/budgets_screen.dart';
import 'package:saldovo/features/categories/data/category_repository_provider.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/categories/presentation/categories_screen.dart';
import 'package:saldovo/features/categories/presentation/category_queries.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/presentation/ledger_refresh.dart';

import '../../helpers/controllable_budget_repository.dart';
import '../../helpers/database_fixture.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/router_app.dart';

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

DateTime _fixedNow() => DateTime(2026, 12, 24, 12);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enterText(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pump();
}

Future<void> _pumpBudgets(
  WidgetTester tester,
  AppDatabase db, {
  DateTime Function()? clock,
  BudgetRepository? budgetRepository,
  double textScale = 1,
  Size? surfaceSize,
}) async {
  final BudgetRepository budgets =
      budgetRepository ?? DriftBudgetRepository(db);
  await pumpTestApp(
    tester,
    const BudgetsScreen(),
    textScale: textScale,
    surfaceSize: surfaceSize,
    overrides: <Override>[
      budgetsClockProvider.overrideWithValue(clock ?? _fixedNow),
      budgetRepositoryProvider.overrideWithValue(budgets),
      categoryRepositoryProvider.overrideWithValue(DriftCategoryRepository(db)),
    ],
  );
  await tester.pumpAndSettle();
}

Finder _row(String categoryId) =>
    find.byKey(ValueKey<String>('budget-row-$categoryId'));

Finder _rowText(String categoryId, String text) =>
    find.descendant(of: _row(categoryId), matching: find.text(text));

void main() {
  late AppDatabase db;
  late DbFixture fx;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
  });

  tearDown(() => db.close());

  testWidgets(
    'empty state shows full CTA and adding a budget uses sorted active '
    'categories without budgets',
    (WidgetTester tester) async {
      await fx.addCategory(
        id: 'c-zoo',
        name: 'Zoo',
        icon: 'flight',
        color: '#B4763B',
      );
      await fx.addCategory(
        id: 'c-apfel',
        name: 'Apfel',
        icon: 'shopping_cart',
        color: '#1E5B45',
      );
      await fx.addCategory(
        id: 'c-archived',
        name: 'Alt',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await _pumpBudgets(tester, db);
      final AppLocalizations l10n = await _l10n();

      expect(find.byType(BudgetsScreen), findsOneWidget);
      expect(find.text(l10n.budgetsEmptyTitle), findsOneWidget);
      expect(find.text(l10n.budgetsEmptyDescription), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, l10n.budgetsAdd),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(l10n.budgetsLoadError), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('budgets-add-button')),
        findsOneWidget,
      );

      await _tap(tester, find.widgetWithText(FilledButton, l10n.budgetsAdd));
      expect(
        find.byKey(const ValueKey('budget-add-category-c-apfel')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('budget-add-category-c-zoo')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('budget-add-category-c-archived')),
        findsNothing,
      );
      expect(
        tester
            .getTopLeft(
              find.byKey(const ValueKey('budget-add-category-c-apfel')),
            )
            .dy,
        lessThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('budget-add-category-c-zoo')),
              )
              .dy,
        ),
      );

      await _tap(
        tester,
        find.byKey(const ValueKey('budget-add-category-c-apfel')),
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey('budget-amount-field')),
        '250,50',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('budget-save-button')),
      );
      expect(find.byType(BudgetsScreen), findsOneWidget);
      expect(_row('c-apfel'), findsOneWidget);
      expect(_rowText('c-apfel', 'Apfel'), findsOneWidget);
      expect(
        _rowText('c-apfel', AppFormats.currencyCents(25050)),
        findsWidgets,
      );
      expect(_rowText('c-apfel', AppFormats.currencyCents(0)), findsOneWidget);
      expect(_rowText('c-apfel', AppFormats.percentInt(0)), findsOneWidget);
      final List<Budget> active = await DriftBudgetRepository(db)
          .activeVersionsForCategory('c-apfel');
      expect(active, hasLength(1));
      expect(active.single.amountCents, 25050);
      expect(active.single.effectiveMonth, '2026-12');
    },
  );

  testWidgets('list sorts German alphabetically and computes net consumption, '
      'remaining and percent with accent styling only over budget', (
    WidgetTester tester,
  ) async {
    await fx.addCategory(
      id: 'c-zoo',
      name: 'Zoo',
      icon: 'flight',
      color: '#B4763B',
    );
    await fx.addCategory(
      id: 'c-moehre',
      name: 'Möhre',
      icon: 'restaurant',
      color: '#3D6B8C',
    );
    await fx.addCategory(
      id: 'c-apfel',
      name: 'Apfel',
      icon: 'shopping_cart',
      color: '#1E5B45',
    );
    await fx.addBudget(
      categoryId: 'c-zoo',
      amountCents: 10000,
      effectiveMonth: '2026-12',
    );
    await fx.addBudget(
      categoryId: 'c-moehre',
      amountCents: 20000,
      effectiveMonth: '2026-12',
    );
    await fx.addBudget(
      categoryId: 'c-apfel',
      amountCents: 10000,
      effectiveMonth: '2026-12',
    );
    final String accountId = (await fx.addAccount(name: 'Giro')).id;
    await fx.addTransaction(
      accountId: accountId,
      categoryId: 'c-apfel',
      amountCents: 12000,
      occurredAt: '2026-12-03T10:00',
    );
    await fx.addTransaction(
      accountId: accountId,
      categoryId: 'c-moehre',
      amountCents: 5000,
      occurredAt: '2026-12-04T10:00',
    );
    await fx.addTransaction(
      accountId: accountId,
      categoryId: 'c-moehre',
      type: TransactionType.income,
      amountCents: 1000,
      occurredAt: '2026-12-05T10:00',
    );
    // Ignored by budgets: deleted booking, transfer, adjustment and
    // uncategorized booking.
    await fx.addTransaction(
      accountId: accountId,
      categoryId: 'c-zoo',
      amountCents: 5000,
      occurredAt: '2026-12-06T10:00',
      deletedAt: DateTime.utc(2026, 12, 7),
    );
    await fx.addTransaction(
      accountId: accountId,
      amountCents: 4000,
      occurredAt: '2026-12-08T10:00',
    );
    await fx.addTransaction(
      accountId: accountId,
      type: TransactionType.adjustment,
      amountCents: 3000,
      occurredAt: '2026-12-09T10:00',
    );

    final SemanticsHandle semantics = tester.ensureSemantics();
    await _pumpBudgets(tester, db);
    final AppLocalizations l10n = await _l10n();

    expect(
      tester.getSemantics(
        find.byKey(const ValueKey('budget-progress-c-apfel')),
      ),
      isSemantics(
        label: l10n.budgetsProgressLabel,
        value: AppFormats.percentInt(100),
        role: SemanticsRole.progressBar,
      ),
    );
    expect(
      tester.getSemantics(
        find.byKey(const ValueKey('budget-progress-c-moehre')),
      ),
      isSemantics(
        label: l10n.budgetsProgressLabel,
        value: AppFormats.percentInt(20),
        role: SemanticsRole.progressBar,
      ),
    );
    expect(
      tester.getSemantics(find.byKey(const ValueKey('budget-progress-c-zoo'))),
      isSemantics(
        label: l10n.budgetsProgressLabel,
        value: AppFormats.percentInt(0),
        role: SemanticsRole.progressBar,
      ),
    );

    expect(
      tester.getTopLeft(_row('c-apfel')).dy,
      lessThan(tester.getTopLeft(_row('c-moehre')).dy),
    );
    expect(
      tester.getTopLeft(_row('c-moehre')).dy,
      lessThan(tester.getTopLeft(_row('c-zoo')).dy),
    );

    // Apfel: 120,00 € consumption over 100,00 € budget.
    expect(_rowText('c-apfel', l10n.budgetsBudgetLabel), findsOneWidget);
    expect(
      _rowText('c-apfel', AppFormats.currencyCents(10000)),
      findsOneWidget,
    );
    expect(
      _rowText('c-apfel', AppFormats.currencyCents(12000)),
      findsOneWidget,
    );
    expect(
      _rowText('c-apfel', AppFormats.currencyCents(-2000)),
      findsOneWidget,
    );
    expect(_rowText('c-apfel', AppFormats.percentInt(120)), findsOneWidget);

    // Möhre: net 40,00 € consumption against 200,00 € budget.
    expect(
      _rowText('c-moehre', AppFormats.currencyCents(4000)),
      findsOneWidget,
    );
    expect(
      _rowText('c-moehre', AppFormats.currencyCents(16000)),
      findsOneWidget,
    );
    expect(_rowText('c-moehre', AppFormats.percentInt(20)), findsOneWidget);

    // Zoo: no consumption.
    expect(_rowText('c-zoo', AppFormats.currencyCents(0)), findsOneWidget);
    expect(_rowText('c-zoo', AppFormats.percentInt(0)), findsOneWidget);

    const SaldovoColors colors = SaldovoColors.light;
    final LinearProgressIndicator apfelBar = tester
        .widget<LinearProgressIndicator>(
          find.byKey(const ValueKey('budget-bar-c-apfel')),
        );
    expect(apfelBar.value, 1);
    expect(apfelBar.color, colors.accent);
    final Text apfelPercent = tester.widget<Text>(
      _rowText('c-apfel', AppFormats.percentInt(120)),
    );
    expect(apfelPercent.style?.color, colors.accentText);
    final Text apfelRemaining = tester.widget<Text>(
      _rowText('c-apfel', AppFormats.currencyCents(-2000)),
    );
    expect(apfelRemaining.style?.color, colors.accentText);

    final LinearProgressIndicator moehreBar = tester
        .widget<LinearProgressIndicator>(
          find.byKey(const ValueKey('budget-bar-c-moehre')),
        );
    expect(moehreBar.value, closeTo(0.2, 0.0001));
    expect(moehreBar.color, colors.primary);
    final Text moehrePercent = tester.widget<Text>(
      _rowText('c-moehre', AppFormats.percentInt(20)),
    );
    expect(moehrePercent.style?.color, colors.primary);

    final LinearProgressIndicator zooBar = tester
        .widget<LinearProgressIndicator>(
          find.byKey(const ValueKey('budget-bar-c-zoo')),
        );
    expect(zooBar.value, 0);
    expect(zooBar.color, colors.primary);
    semantics.dispose();
  });

  testWidgets(
    'archived category with budget shows badge, stays editable and deletable, '
    'and is not offered when adding',
    (WidgetTester tester) async {
      await fx.addCategory(
        id: 'c-archived',
        name: 'Alt',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addCategory(id: 'c-active', name: 'Neu');
      await fx.addBudget(
        id: 'b-old',
        categoryId: 'c-archived',
        amountCents: 20000,
        effectiveMonth: '2026-11',
      );
      await fx.addBudget(
        id: 'b-current',
        categoryId: 'c-archived',
        amountCents: 30000,
        effectiveMonth: '2026-12',
      );
      await _pumpBudgets(tester, db);
      final AppLocalizations l10n = await _l10n();

      expect(_row('c-archived'), findsOneWidget);
      expect(
        find.descendant(
          of: _row('c-archived'),
          matching: find.text(l10n.categoriesArchivedBadge),
        ),
        findsOneWidget,
      );

      await _tap(tester, _row('c-archived'));
      expect(find.text(l10n.budgetsEditSheetTitle), findsOneWidget);
      expect(
        find.byKey(const ValueKey('budget-add-category-c-archived')),
        findsNothing,
      );
      final TextField editField = tester.widget<TextField>(
        find.byKey(const ValueKey('budget-amount-field')),
      );
      expect(editField.controller?.text, '300,00');
      await _enterText(
        tester,
        find.byKey(const ValueKey('budget-amount-field')),
        '450,00',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('budget-save-button')),
      );
      expect(
        _rowText('c-archived', AppFormats.currencyCents(45000)),
        findsWidgets,
      );
      final DriftBudgetRepository repo = DriftBudgetRepository(db);
      expect(
        (await repo.effectiveForMonth(
          categoryId: 'c-archived',
          month: '2026-11',
        ))?.amountCents,
        20000,
      );
      expect(
        (await repo.effectiveForMonth(
          categoryId: 'c-archived',
          month: '2026-12',
        ))?.amountCents,
        45000,
      );

      await _tap(
        tester,
        find.byKey(const ValueKey('budget-overflow-c-archived')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey('budget-delete-c-archived')),
      );
      expect(_row('c-archived'), findsNothing);
      expect(await repo.activeVersionsForCategory('c-archived'), isEmpty);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('budgets-add-button')),
      );
      expect(
        find.byKey(const ValueKey('budget-add-category-c-active')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('budget-add-category-c-archived')),
        findsNothing,
      );
    },
  );

  testWidgets('add sheet validates amount > 0 and category selection', (
    WidgetTester tester,
  ) async {
    await fx.addCategory(id: 'c-food', name: 'Lebensmittel');
    await _pumpBudgets(tester, db);
    final AppLocalizations l10n = await _l10n();

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('budgets-add-button')),
    );
    await _enterText(
      tester,
      find.byKey(const ValueKey('budget-amount-field')),
      '0',
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('budget-save-button')),
    );
    expect(find.text(l10n.budgetsCategoryRequired), findsOneWidget);
    expect(find.text(l10n.budgetsAmountInvalid), findsOneWidget);
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      'budget-category-first',
    );
    expect(
      find.byKey(const ValueKey('budget-add-category-c-food')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('budget-amount-field')))
          .controller
          ?.text,
      '0',
    );

    await _tap(
      tester,
      find.byKey(const ValueKey('budget-add-category-c-food')),
    );
    await _enterText(
      tester,
      find.byKey(const ValueKey('budget-amount-field')),
      '12,34',
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('budget-save-button')),
    );
    expect(_row('c-food'), findsOneWidget);
    expect(_rowText('c-food', AppFormats.currencyCents(1234)), findsWidgets);
    expect(
      await DriftBudgetRepository(db).activeVersionsForCategory('c-food'),
      hasLength(1),
    );
  });

  testWidgets(
    'add sheet blocks when every active category already has a budget',
    (WidgetTester tester) async {
      await fx.addCategory(id: 'c-food', name: 'Lebensmittel');
      await fx.addBudget(
        categoryId: 'c-food',
        amountCents: 10000,
        effectiveMonth: '2026-12',
      );
      await _pumpBudgets(tester, db);
      final AppLocalizations l10n = await _l10n();

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('budgets-add-button')),
      );
      expect(find.text(l10n.budgetsNoFreeCategories), findsOneWidget);
      final TextField field = tester.widget<TextField>(
        find.byKey(const ValueKey('budget-amount-field')),
      );
      expect(field.enabled, isFalse);
      expect(
        find.byKey(const ValueKey<String>('budget-save-button')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('budgets-add-close')),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('budgets-add-close')),
      );
      expect(find.text(l10n.budgetsNoFreeCategories), findsNothing);
    },
  );

  testWidgets(
    'add sheet without active categories links to category management',
    (WidgetTester tester) async {
      await fx.addCategory(
        id: 'c-archived',
        name: 'Alt',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await pumpRouterApp(tester, db, initialLocation: '/more/entry/budgets');
      final AppLocalizations l10n = await _l10n();
      expect(find.byType(BudgetsScreen), findsOneWidget);
      expect(find.text(l10n.budgetsEmptyTitle), findsOneWidget);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('budgets-add-button')),
      );
      expect(find.text(l10n.budgetsNoActiveCategories), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('budget-save-button')),
        findsNothing,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('budgets-manage-categories')),
      );
      expect(find.byType(CategoriesScreen), findsOneWidget);
      expect(find.text('Alt'), findsOneWidget);
    },
  );

  testWidgets(
    'editing changes only the current month version and keeps category fixed',
    (WidgetTester tester) async {
      await fx.addCategory(id: 'c-food', name: 'Lebensmittel');
      await fx.addBudget(
        id: 'b-history',
        categoryId: 'c-food',
        amountCents: 30000,
        effectiveMonth: '2026-11',
      );
      await _pumpBudgets(tester, db);
      final AppLocalizations l10n = await _l10n();

      expect(_rowText('c-food', AppFormats.currencyCents(30000)), findsWidgets);
      await _tap(tester, _row('c-food'));
      expect(find.text(l10n.budgetsEditSheetTitle), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Lebensmittel'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('budget-add-category-c-food')),
        findsNothing,
      );
      final TextField field = tester.widget<TextField>(
        find.byKey(const ValueKey('budget-amount-field')),
      );
      expect(field.controller?.text, '300,00');

      await _enterText(
        tester,
        find.byKey(const ValueKey('budget-amount-field')),
        '450,00',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('budget-save-button')),
      );
      final DriftBudgetRepository repo = DriftBudgetRepository(db);
      expect(
        (await repo.effectiveForMonth(
          categoryId: 'c-food',
          month: '2026-11',
        ))?.amountCents,
        30000,
      );
      expect(
        (await repo.effectiveForMonth(
          categoryId: 'c-food',
          month: '2026-12',
        ))?.amountCents,
        45000,
      );
      expect(await repo.activeVersionsForCategory('c-food'), hasLength(2));
      final String currentId = (await repo.effectiveForMonth(
        categoryId: 'c-food',
        month: '2026-12',
      ))!.id;

      // A second edit in the same month updates that version in place.
      await _tap(tester, _row('c-food'));
      await _enterText(
        tester,
        find.byKey(const ValueKey('budget-amount-field')),
        '500,00',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('budget-save-button')),
      );
      final Budget updated = (await repo.effectiveForMonth(
        categoryId: 'c-food',
        month: '2026-12',
      ))!;
      expect(updated.id, currentId);
      expect(updated.amountCents, 50000);
      expect(await repo.activeVersionsForCategory('c-food'), hasLength(2));
      expect(_rowText('c-food', AppFormats.currencyCents(50000)), findsWidgets);
    },
  );

  testWidgets('edit sheet rejects zero amount and preserves input', (
    WidgetTester tester,
  ) async {
    await fx.addCategory(id: 'c-food', name: 'Lebensmittel');
    await fx.addBudget(
      categoryId: 'c-food',
      amountCents: 30000,
      effectiveMonth: '2026-12',
    );
    await _pumpBudgets(tester, db);
    final AppLocalizations l10n = await _l10n();

    await _tap(tester, _row('c-food'));
    await _enterText(
      tester,
      find.byKey(const ValueKey('budget-amount-field')),
      '0',
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('budget-save-button')),
    );
    expect(find.text(l10n.budgetsAmountInvalid), findsOneWidget);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'budget-amount');
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('budget-amount-field')))
          .controller
          ?.text,
      '0',
    );
    expect(find.text(l10n.budgetsEditSheetTitle), findsOneWidget);
  });

  testWidgets(
    'delete is immediate without dialog or undo, announces once via live '
    'region and allows recreating in the same month',
    (WidgetTester tester) async {
      await fx.addCategory(id: 'c-food', name: 'Lebensmittel');
      await fx.addBudget(
        id: 'b-old',
        categoryId: 'c-food',
        amountCents: 30000,
        effectiveMonth: '2026-11',
      );
      await fx.addBudget(
        id: 'b-current',
        categoryId: 'c-food',
        amountCents: 40000,
        effectiveMonth: '2026-12',
      );
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _pumpBudgets(tester, db);
      final AppLocalizations l10n = await _l10n();

      await _tap(tester, find.byKey(const ValueKey('budget-overflow-c-food')));
      await _tap(tester, find.byKey(const ValueKey('budget-delete-c-food')));

      expect(_row('c-food'), findsNothing);
      expect(find.text(l10n.actionUndo), findsNothing);
      expect(find.byType(Dialog), findsNothing);
      expect(find.text(l10n.budgetsDeletedMessage), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel(l10n.budgetsDeletedMessage)),
        isSemantics(label: l10n.budgetsDeletedMessage, isLiveRegion: true),
      );
      final DriftBudgetRepository repo = DriftBudgetRepository(db);
      expect(await repo.activeVersionsForCategory('c-food'), isEmpty);
      final List<BudgetRow> rows = (await db.select(db.budgets).get())
        ..sort((BudgetRow a, BudgetRow b) => a.id.compareTo(b.id));
      expect(rows, hasLength(2));
      expect(rows.every((BudgetRow row) => row.deletedAt != null), isTrue);

      // Recreating the same category in the same month starts a fresh history.
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('budgets-add-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey('budget-add-category-c-food')),
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey('budget-amount-field')),
        '350,00',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('budget-save-button')),
      );
      expect(_row('c-food'), findsOneWidget);
      expect(_rowText('c-food', AppFormats.currencyCents(35000)), findsWidgets);
      final List<Budget> active = await repo.activeVersionsForCategory(
        'c-food',
      );
      expect(active, hasLength(1));
      expect(active.single.id, isNot('b-current'));
      expect(active.single.amountCents, 35000);
      expect(active.single.effectiveMonth, '2026-12');
      semantics.dispose();
    },
  );

  testWidgets('load error offers retry and recovers', (
    WidgetTester tester,
  ) async {
    await fx.addCategory(id: 'c-food', name: 'Lebensmittel');
    await fx.addBudget(
      categoryId: 'c-food',
      amountCents: 20000,
      effectiveMonth: '2026-12',
    );
    final ControllableBudgetRepository repo = ControllableBudgetRepository(
      DriftBudgetRepository(db),
    )..failLoad = true;
    await _pumpBudgets(tester, db, budgetRepository: repo);
    final AppLocalizations l10n = await _l10n();

    expect(find.text(l10n.budgetsLoadError), findsOneWidget);
    expect(find.text(l10n.actionRetry), findsOneWidget);
    repo.failLoad = false;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.text(l10n.budgetsLoadError), findsNothing);
    expect(_row('c-food'), findsOneWidget);
  });

  testWidgets('add save failure keeps sheet inputs and retry completes', (
    WidgetTester tester,
  ) async {
    await fx.addCategory(id: 'c-food', name: 'Lebensmittel');
    final ControllableBudgetRepository repo = ControllableBudgetRepository(
      DriftBudgetRepository(db),
    )..failSetCurrent = true;
    await _pumpBudgets(tester, db, budgetRepository: repo);
    final AppLocalizations l10n = await _l10n();

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('budgets-add-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey('budget-add-category-c-food')),
    );
    await _enterText(
      tester,
      find.byKey(const ValueKey('budget-amount-field')),
      '123,45',
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('budget-save-button')),
    );
    expect(find.text(l10n.errorStorage), findsOneWidget);
    expect(find.text(l10n.budgetsAddSheetTitle), findsWidgets);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('budget-amount-field')))
          .controller
          ?.text,
      '123,45',
    );
    expect(
      find.byKey(const ValueKey('budget-add-category-c-food')),
      findsOneWidget,
    );

    repo.failSetCurrent = false;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.byKey(const ValueKey('budget-amount-field')), findsNothing);
    expect(_row('c-food'), findsOneWidget);
    expect(_rowText('c-food', AppFormats.currencyCents(12345)), findsWidgets);
  });

  testWidgets('edit save failure keeps sheet input and retry completes', (
    WidgetTester tester,
  ) async {
    await fx.addCategory(id: 'c-food', name: 'Lebensmittel');
    await fx.addBudget(
      categoryId: 'c-food',
      amountCents: 20000,
      effectiveMonth: '2026-12',
    );
    final ControllableBudgetRepository repo = ControllableBudgetRepository(
      DriftBudgetRepository(db),
    )..failSetCurrent = true;
    await _pumpBudgets(tester, db, budgetRepository: repo);
    final AppLocalizations l10n = await _l10n();

    await _tap(tester, _row('c-food'));
    await _enterText(
      tester,
      find.byKey(const ValueKey('budget-amount-field')),
      '250,00',
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('budget-save-button')),
    );
    expect(find.text(l10n.errorStorage), findsOneWidget);
    expect(find.text(l10n.budgetsEditSheetTitle), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('budget-amount-field')))
          .controller
          ?.text,
      '250,00',
    );

    repo.failSetCurrent = false;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.text(l10n.budgetsEditSheetTitle), findsNothing);
    expect(_rowText('c-food', AppFormats.currencyCents(25000)), findsWidgets);
  });

  testWidgets('delete failure keeps row with banner and retry completes', (
    WidgetTester tester,
  ) async {
    await fx.addCategory(id: 'c-food', name: 'Lebensmittel');
    await fx.addBudget(
      categoryId: 'c-food',
      amountCents: 20000,
      effectiveMonth: '2026-12',
    );
    final ControllableBudgetRepository repo = ControllableBudgetRepository(
      DriftBudgetRepository(db),
    )..failDelete = true;
    await _pumpBudgets(tester, db, budgetRepository: repo);
    final AppLocalizations l10n = await _l10n();

    await _tap(tester, find.byKey(const ValueKey('budget-overflow-c-food')));
    await _tap(tester, find.byKey(const ValueKey('budget-delete-c-food')));
    expect(find.text(l10n.budgetsDeleteError), findsOneWidget);
    expect(_row('c-food'), findsOneWidget);

    repo.failDelete = false;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.text(l10n.budgetsDeleteError), findsNothing);
    expect(_row('c-food'), findsNothing);
    expect(
      await DriftBudgetRepository(db).activeVersionsForCategory('c-food'),
      isEmpty,
    );
  });

  testWidgets(
    'consumption refreshes after ledger mutations while screen stays open',
    (WidgetTester tester) async {
      await fx.addCategory(id: 'c-food', name: 'Lebensmittel');
      await fx.addBudget(
        categoryId: 'c-food',
        amountCents: 20000,
        effectiveMonth: '2026-12',
      );
      final String accountId = (await fx.addAccount(name: 'Giro')).id;
      await _pumpBudgets(tester, db);
      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(BudgetsScreen)),
        listen: false,
      );
      expect(_rowText('c-food', AppFormats.currencyCents(0)), findsOneWidget);
      expect(_rowText('c-food', AppFormats.percentInt(0)), findsOneWidget);

      await fx.addTransaction(
        accountId: accountId,
        categoryId: 'c-food',
        amountCents: 7500,
        occurredAt: '2026-12-10T10:00',
      );
      refreshLedgerAfterMutation(container);
      await tester.pumpAndSettle();

      expect(
        _rowText('c-food', AppFormats.currencyCents(7500)),
        findsOneWidget,
      );
      expect(
        _rowText('c-food', AppFormats.currencyCents(12500)),
        findsOneWidget,
      );
      expect(_rowText('c-food', AppFormats.percentInt(38)), findsOneWidget);
    },
  );

  testWidgets(
    'renaming a category keeps the budget by id and shows the current name',
    (WidgetTester tester) async {
      await fx.addCategory(
        id: 'c-food',
        name: 'Lebensmittel',
        icon: 'shopping_cart',
        color: '#1E5B45',
      );
      await fx.addBudget(
        id: 'b-food',
        categoryId: 'c-food',
        amountCents: 20000,
        effectiveMonth: '2026-12',
      );
      await _pumpBudgets(tester, db);
      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(BudgetsScreen)),
        listen: false,
      );
      expect(_rowText('c-food', 'Lebensmittel'), findsOneWidget);

      await DriftCategoryRepository(db).updateDetails(
        id: 'c-food',
        name: 'Haushalt',
        icon: 'home',
        color: '#4D7B5C',
      );
      container.invalidate(allCategoriesProvider);
      await tester.pumpAndSettle();

      expect(_rowText('c-food', 'Haushalt'), findsOneWidget);
      expect(_row('c-food'), findsOneWidget);
      final List<BudgetRow> rows = await db.select(db.budgets).get();
      expect(rows, hasLength(1));
      expect(rows.single.id, 'b-food');
      expect(rows.single.categoryId, 'c-food');
    },
  );

  testWidgets(
    'budgets and add sheet reflow at 200 % text in narrow portrait and '
    'landscape',
    (WidgetTester tester) async {
      await fx.addCategory(
        id: 'c-long',
        name: 'Langnamige Kategorie mit Zusatz',
      );
      await fx.addCategory(id: 'c-free', name: 'Freie Kategorie');
      await fx.addBudget(
        categoryId: 'c-long',
        amountCents: 123456,
        effectiveMonth: '2026-12',
      );
      final String accountId = (await fx.addAccount(name: 'Giro')).id;
      await fx.addTransaction(
        accountId: accountId,
        categoryId: 'c-long',
        amountCents: 150000,
        occurredAt: '2026-12-10T10:00',
      );
      await _pumpBudgets(
        tester,
        db,
        textScale: 2,
        surfaceSize: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('budgets-add-button')),
      );
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(800, 400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(320, 568));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
