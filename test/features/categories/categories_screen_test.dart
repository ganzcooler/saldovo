import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/categories/domain/category.dart';
import 'package:saldovo/features/categories/presentation/categories_screen.dart';
import 'package:saldovo/features/categories/presentation/category_form_screen.dart';
import 'package:saldovo/features/categories/presentation/category_presentation.dart';
import 'package:saldovo/features/recurring/data/drift_recurring_repository.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';

import '../../helpers/controllable_category_repository.dart';
import '../../helpers/controllable_recurring_repository.dart';
import '../../helpers/database_fixture.dart';
import '../../helpers/router_app.dart';

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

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

void main() {
  late AppDatabase db;
  late DbFixture fx;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
  });

  tearDown(() => db.close());

  testWidgets('empty state shows full CTA and hides sections; + stays', (
    WidgetTester tester,
  ) async {
    await pumpRouterApp(tester, db, initialLocation: '/more/entry/categories');
    final AppLocalizations l10n = await _l10n();
    expect(find.byType(CategoriesScreen), findsOneWidget);
    expect(find.text(l10n.categoriesEmptyTitle), findsOneWidget);
    expect(
      find.text('Kategorien ordnen Ausgaben und Einnahmen.'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(FilledButton, l10n.categoriesCreate),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('categories-create-button')),
      findsOneWidget,
    );
    expect(find.text(l10n.categoriesSectionActive.toUpperCase()), findsNothing);
    expect(
      find.text(l10n.categoriesSectionArchived.toUpperCase()),
      findsNothing,
    );

    await _tap(
      tester,
      find.widgetWithText(FilledButton, l10n.categoriesCreate),
    );
    expect(find.byType(CategoryFormScreen), findsOneWidget);
  });

  testWidgets(
    'shows active and archived sections sorted german alphabetically with '
    'archived badges and no delete or drag actions',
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
        id: 'c-moehre',
        name: 'Möhre',
        icon: 'restaurant',
        color: '#3D6B8C',
      );
      await fx.addCategory(
        id: 'a-zebra',
        name: 'Zebra',
        icon: 'category',
        color: '#5F6862',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addCategory(
        id: 'a-alpha',
        name: 'Alpha',
        icon: 'home',
        color: '#7A5C99',
        archivedAt: DateTime.utc(2026, 1, 2),
      );

      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/more/entry/categories',
      );
      final AppLocalizations l10n = await _l10n();

      expect(
        find.text(l10n.categoriesSectionActive.toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.text(l10n.categoriesSectionArchived.toUpperCase()),
        findsOneWidget,
      );
      expect(find.text('Apfel'), findsOneWidget);
      expect(find.text('Möhre'), findsOneWidget);
      expect(find.text('Zoo'), findsOneWidget);
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('Zebra'), findsOneWidget);
      expect(find.text(l10n.categoriesArchivedBadge), findsNWidgets(2));
      expect(find.bySemanticsLabel(l10n.accountsDragHandle), findsNothing);
      expect(find.byType(ReorderableDragStartListener), findsNothing);

      // Active section before archived section; German order inside each.
      expect(
        tester.getTopLeft(find.text('Apfel')).dy,
        lessThan(tester.getTopLeft(find.text('Möhre')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Möhre')).dy,
        lessThan(tester.getTopLeft(find.text('Zoo')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Zoo')).dy,
        lessThan(tester.getTopLeft(find.text('Alpha')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Alpha')).dy,
        lessThan(tester.getTopLeft(find.text('Zebra')).dy),
      );

      // Row shows decorative icon and colour.
      final CategoryRow row = await db
          .select(db.categories)
          .get()
          .then(
            (List<CategoryRow> rows) =>
                rows.singleWhere((r) => r.id == 'c-apfel'),
          );
      expect(row.color, '#1E5B45');
      expect(
        find.byKey(const ValueKey<String>('category-row-c-apfel')),
        findsOneWidget,
      );
      expect(find.byIcon(categoryIconData('shopping_cart')), findsOneWidget);
      expect(find.byIcon(categoryIconData('flight')), findsOneWidget);

      // Overflow offers only archive for active and restore for archived.
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('category-overflow-c-apfel')),
      );
      expect(find.text(l10n.actionArchive), findsOneWidget);
      expect(find.text(l10n.actionRestore), findsNothing);
      expect(find.text('Löschen'), findsNothing);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('category-overflow-a-alpha')),
      );
      expect(find.text(l10n.actionRestore), findsOneWidget);
      expect(find.text(l10n.actionArchive), findsNothing);
      expect(find.text('Löschen'), findsNothing);
    },
  );

  testWidgets('only archived categories show compact hint and + stays', (
    WidgetTester tester,
  ) async {
    await fx.addCategory(
      id: 'old',
      name: 'Altkategorie',
      archivedAt: DateTime.utc(2026, 1, 1),
    );
    await pumpRouterApp(tester, db, initialLocation: '/more/entry/categories');
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.categoriesOnlyArchivedTitle), findsOneWidget);
    expect(find.text(l10n.categoriesOnlyArchivedDescription), findsOneWidget);
    expect(
      find.text(l10n.categoriesSectionArchived.toUpperCase()),
      findsOneWidget,
    );
    expect(find.text(l10n.categoriesSectionActive.toUpperCase()), findsNothing);
    expect(find.text('Altkategorie'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('categories-create-button')),
      findsOneWidget,
    );
  });

  testWidgets('load error offers retry and recovers', (
    WidgetTester tester,
  ) async {
    await fx.addCategory(id: 'c', name: 'Wohnen');
    final ControllableCategoryRepository repo = ControllableCategoryRepository(
      DriftCategoryRepository(db),
    )..failGetAll = true;
    await pumpRouterApp(
      tester,
      db,
      initialLocation: '/more/entry/categories',
      categoryRepository: repo,
    );
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.categoriesLoadError), findsOneWidget);
    expect(find.text(l10n.actionRetry), findsOneWidget);
    repo.failGetAll = false;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.text('Wohnen'), findsOneWidget);
    expect(find.text(l10n.categoriesLoadError), findsNothing);
  });

  testWidgets(
    'archive failure keeps row with inline banner and retry completes',
    (WidgetTester tester) async {
      await fx.addCategory(id: 'c', name: 'Wohnen');
      final ControllableCategoryRepository repo =
          ControllableCategoryRepository(DriftCategoryRepository(db))
            ..failArchive = true;
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/more/entry/categories',
        categoryRepository: repo,
      );
      final AppLocalizations l10n = await _l10n();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('category-overflow-c')),
      );
      await _tap(tester, find.text(l10n.actionArchive));
      expect(find.text(l10n.categoriesArchiveDialogTitle), findsOneWidget);
      expect(find.text(l10n.recurringArchivePauseCount(0)), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('category-archive-confirm')),
      );
      expect(find.text(l10n.errorStorage), findsOneWidget);
      expect(find.text('Wohnen'), findsOneWidget);
      expect(find.text(l10n.categoriesArchivedBadge), findsNothing);

      repo.failArchive = false;
      await _tap(tester, find.text(l10n.actionRetry));
      expect(find.text(l10n.errorStorage), findsNothing);
      expect(find.text(l10n.categoriesArchivedBadge), findsOneWidget);
      expect(
        (await DriftCategoryRepository(db).getById('c'))?.archivedAt,
        isNotNull,
      );
    },
  );

  testWidgets(
    'archive dialog names affected rules, pauses them and restore does not '
    'resume them',
    (WidgetTester tester) async {
      final String accountId = (await fx.addAccount(id: 'a', name: 'Giro')).id;
      await fx.addCategory(id: 'c', name: 'Wohnen');
      await fx.addCategory(id: 'other', name: 'Freizeit');
      await fx.addRecurringRule(
        id: 'r-active',
        accountId: accountId,
        categoryId: 'c',
        startDate: '2026-12-24',
        anchorMonth: 12,
        anchorDay: 24,
        nextDueDate: '2026-12-24',
      );
      await fx.addRecurringRule(
        id: 'r-other',
        accountId: accountId,
        categoryId: 'other',
        startDate: '2026-12-24',
        anchorMonth: 12,
        anchorDay: 24,
        nextDueDate: '2026-12-24',
      );
      await fx.addRecurringRule(
        id: 'r-ended',
        accountId: accountId,
        categoryId: 'c',
        startDate: '2026-01-01',
        anchorMonth: 1,
        anchorDay: 1,
        nextDueDate: '2027-01-01',
        endDate: '2026-12-31',
      );
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/more/entry/categories',
      );
      final AppLocalizations l10n = await _l10n();

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('category-overflow-c')),
      );
      await _tap(tester, find.text(l10n.actionArchive));
      expect(find.text(l10n.categoriesArchiveDialogTitle), findsOneWidget);
      expect(find.text(l10n.recurringArchivePauseCount(1)), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('category-archive-cancel')),
      );
      expect(
        (await DriftCategoryRepository(db).getById('c'))?.archivedAt,
        isNull,
      );
      expect(
        (await db.select(db.recurringRules).get())
            .firstWhere((row) => row.id == 'r-active')
            .paused,
        isFalse,
      );

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('category-overflow-c')),
      );
      await _tap(tester, find.text(l10n.actionArchive));
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('category-archive-confirm')),
      );
      expect(
        (await DriftCategoryRepository(db).getById('c'))?.archivedAt,
        isNotNull,
      );
      final Map<String, bool> paused = <String, bool>{
        for (final RecurringRuleRow row
            in await db.select(db.recurringRules).get())
          row.id: row.paused,
      };
      expect(paused['r-active'], isTrue);
      expect(paused['r-other'], isFalse);
      expect(paused['r-ended'], isFalse);
      expect(find.text(l10n.categoriesArchivedBadge), findsOneWidget);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('category-overflow-c')),
      );
      await _tap(tester, find.text(l10n.actionRestore));
      expect(
        (await DriftCategoryRepository(db).getById('c'))?.archivedAt,
        isNull,
      );
      expect(
        (await db.select(db.recurringRules).get())
            .firstWhere((row) => row.id == 'r-active')
            .paused,
        isTrue,
      );
    },
  );

  testWidgets(
    'archive rule-count read failure shows inline error and retries the flow',
    (WidgetTester tester) async {
      await fx.addCategory(id: 'c', name: 'Wohnen');
      final ControllableRecurringRepository recurring =
          ControllableRecurringRepository(
            DriftRecurringRepository(db, DriftTransactionRepository(db)),
          )..failGetAll = true;
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/more/entry/categories',
        recurringRepository: recurring,
      );
      final AppLocalizations l10n = await _l10n();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('category-overflow-c')),
      );
      await _tap(tester, find.text(l10n.actionArchive));
      expect(find.text(l10n.errorStorage), findsOneWidget);
      expect(find.text(l10n.categoriesArchiveDialogTitle), findsNothing);
      expect(
        (await DriftCategoryRepository(db).getById('c'))?.archivedAt,
        isNull,
      );

      recurring.failGetAll = false;
      await _tap(tester, find.text(l10n.actionRetry));
      expect(find.text(l10n.categoriesArchiveDialogTitle), findsOneWidget);
      expect(find.text(l10n.recurringArchivePauseCount(0)), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('category-archive-confirm')),
      );
      expect(
        (await DriftCategoryRepository(db).getById('c'))?.archivedAt,
        isNotNull,
      );
      expect(find.text(l10n.errorStorage), findsNothing);
    },
  );

  testWidgets(
    'archive refreshes cached providers even when the screen is disposed '
    'before the write completes',
    (WidgetTester tester) async {
      await fx.addCategory(id: 'c', name: 'Wohnen');
      final ControllableCategoryRepository repo =
          ControllableCategoryRepository(DriftCategoryRepository(db));
      final Completer<void> gate = Completer<void>();
      repo.archiveGate = gate;
      final GoRouter router = await pumpRouterApp(
        tester,
        db,
        initialLocation: '/more',
        categoryRepository: repo,
      );
      unawaited(router.push('/more/entry/categories'));
      await tester.pumpAndSettle();
      final AppLocalizations l10n = await _l10n();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('category-overflow-c')),
      );
      await _tap(tester, find.text(l10n.actionArchive));
      await tester.tap(
        find.byKey(const ValueKey<String>('category-archive-confirm')),
      );
      await tester.pump();
      expect(find.byType(CategoriesScreen), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(CategoriesScreen), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      unawaited(router.push('/more/entry/categories'));
      await tester.pumpAndSettle();
      expect(find.text(l10n.categoriesArchivedBadge), findsOneWidget);
    },
  );

  testWidgets(
    'restore failure keeps archived row with inline banner and retry completes',
    (WidgetTester tester) async {
      await fx.addCategory(
        id: 'c',
        name: 'Alt',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      final ControllableCategoryRepository repo =
          ControllableCategoryRepository(DriftCategoryRepository(db))
            ..failRestore = true;
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/more/entry/categories',
        categoryRepository: repo,
      );
      final AppLocalizations l10n = await _l10n();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('category-overflow-c')),
      );
      await _tap(tester, find.text(l10n.actionRestore));
      expect(find.text(l10n.errorStorage), findsOneWidget);
      expect(find.text('Alt'), findsOneWidget);
      expect(find.text(l10n.categoriesArchivedBadge), findsOneWidget);

      repo.failRestore = false;
      await _tap(tester, find.text(l10n.actionRetry));
      expect(find.text(l10n.errorStorage), findsNothing);
      expect(find.text(l10n.categoriesArchivedBadge), findsNothing);
      expect(
        tester.getTopLeft(find.text('Alt')).dy,
        greaterThan(
          tester
              .getTopLeft(find.text(l10n.categoriesSectionActive.toUpperCase()))
              .dy,
        ),
      );
      expect(
        (await DriftCategoryRepository(db).getById('c'))?.archivedAt,
        isNull,
      );
    },
  );

  testWidgets('create, edit, rename and archive flow updates list and rows', (
    WidgetTester tester,
  ) async {
    await fx.addCategory(
      id: 'archived',
      name: 'Altkategorie',
      archivedAt: DateTime.utc(2026, 1, 1),
    );
    await pumpRouterApp(tester, db, initialLocation: '/more/entry/categories');
    final AppLocalizations l10n = await _l10n();

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('categories-create-button')),
    );
    expect(find.text(l10n.categoryFormTitle), findsOneWidget);
    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('category-name-field')),
      'Freizeit',
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('category-icon-flight')),
    );
    await _tap(tester, find.text(l10n.categoryColorBlue));
    await _tap(tester, find.text(l10n.actionSave));
    expect(find.byType(CategoriesScreen), findsOneWidget);
    expect(find.text('Freizeit'), findsOneWidget);
    final List<Category> created = (await DriftCategoryRepository(
      db,
    ).getAll()).where((Category c) => c.name == 'Freizeit').toList();
    expect(created, hasLength(1));
    expect(created.single.icon, 'flight');
    expect(created.single.color, '#3D6B8C');

    // Duplicate against archived stays inline with input preserved.
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('categories-create-button')),
    );
    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('category-name-field')),
      '  ALTKATEGORIE ',
    );
    await _tap(tester, find.text(l10n.actionSave));
    expect(find.text(l10n.categoryNameDuplicate), findsOneWidget);
    expect(find.byType(CategoryFormScreen), findsOneWidget);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('category-name-field')),
          )
          .controller
          ?.text,
      '  ALTKATEGORIE ',
    );

    // Go back and edit the created category.
    await _tap(tester, find.bySemanticsLabel(l10n.actionBack));
    expect(find.byType(CategoriesScreen), findsOneWidget);
    await _tap(
      tester,
      find.byKey(ValueKey<String>('category-row-${created.single.id}')),
    );
    expect(find.text(l10n.categoryEditTitle), findsOneWidget);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('category-name-field')),
          )
          .controller
          ?.text,
      'Freizeit',
    );
    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('category-name-field')),
      'Hobbys',
    );
    await _tap(tester, find.text(l10n.actionSave));
    expect(find.byType(CategoriesScreen), findsOneWidget);
    expect(find.text('Hobbys'), findsOneWidget);
    expect(find.text('Freizeit'), findsNothing);
    expect(
      (await DriftCategoryRepository(db).getById(created.single.id))?.name,
      'Hobbys',
    );

    // Archive and restore from overflow.
    await _tap(
      tester,
      find.byKey(ValueKey<String>('category-overflow-${created.single.id}')),
    );
    await _tap(tester, find.text(l10n.actionArchive));
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('category-archive-confirm')),
    );
    expect(
      (await DriftCategoryRepository(db).getById(created.single.id))
          ?.archivedAt,
      isNotNull,
    );
    await _tap(
      tester,
      find.byKey(ValueKey<String>('category-overflow-${created.single.id}')),
    );
    await _tap(tester, find.text(l10n.actionRestore));
    expect(
      (await DriftCategoryRepository(db).getById(created.single.id))
          ?.archivedAt,
      isNull,
    );
  });

  testWidgets(
    'categories and form reflow at 200 % text in narrow portrait and landscape',
    (WidgetTester tester) async {
      await fx.addCategory(
        id: 'long',
        name: 'Langnamige Kategorie mit Zusatz',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addCategory(id: 'active', name: 'Lebensmittel und Haushalt');
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/more/entry/categories',
        textScale: 2,
        surfaceSize: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('categories-create-button')),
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
