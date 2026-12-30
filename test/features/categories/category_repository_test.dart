import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/budgets/data/drift_budget_repository.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/categories/domain/category.dart';
import 'package:saldovo/features/recurring/data/drift_recurring_repository.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';

import '../../helpers/database_fixture.dart';

final RegExp _uuidV7 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late DriftCategoryRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    repo = DriftCategoryRepository(db);
  });

  tearDown(() => db.close());

  Category category({
    String id = 'category-1',
    String name = 'Lebensmittel',
    String? icon = 'category',
    String? color = '#1E5B45',
  }) {
    return Category(id: id, name: name, icon: icon, color: color);
  }

  test('computes normalized name_key on insert and rename', () async {
    await repo.insert(category(name: '  Lebens   Mittel  '));
    Category? loaded = await repo.getById('category-1');
    expect(loaded?.name, '  Lebens   Mittel  ');
    CategoryRow row = await db.select(db.categories).getSingle();
    expect(row.nameKey, 'lebens mittel');

    await repo.update(loaded!.copyWith(name: 'Wohnen & Haushalt'));
    loaded = await repo.getById('category-1');
    expect(loaded?.name, 'Wohnen & Haushalt');
    row = await db.select(db.categories).getSingle();
    expect(row.nameKey, 'wohnen & haushalt');
  });

  test('create normalizes name_key with NFC, trim, whitespace collapse and '
      'lowercase while assigning UUIDv7', () async {
    final Category created = await repo.create(
      name: '  Mu\u0308ller   &\t So\u0308hne  ',
      icon: 'shopping_cart',
      color: '#1E5B45',
    );
    expect(_uuidV7.hasMatch(created.id), isTrue, reason: created.id);
    expect(created.name, '  Mu\u0308ller   &\t So\u0308hne  ');
    expect(created.icon, 'shopping_cart');
    expect(created.color, '#1E5B45');
    expect(created.archivedAt, isNull);
    final CategoryRow row = await db.select(db.categories).getSingle();
    expect(row.nameKey, 'müller & söhne');
    expect(row.id, created.id);
  });

  test('rejects blank category names', () async {
    await expectLater(
      repo.insert(category(name: '   ')),
      throwsA(
        isA<ValidationFailure>().having(
          (ValidationFailure f) => f.field,
          'field',
          'name',
        ),
      ),
    );
    await expectLater(
      repo.create(name: ' \t ', icon: 'category', color: '#1E5B45'),
      throwsA(
        isA<ValidationFailure>().having(
          (ValidationFailure f) => f.field,
          'field',
          'name',
        ),
      ),
    );
  });

  test(
    'enforces case-insensitive uniqueness and propagates closed-db errors',
    () async {
      await repo.insert(category(id: 'c1', name: 'Mobilität'));
      await expectLater(
        repo.insert(category(id: 'c2', name: '  MOBILITÄT ')),
        throwsA(isA<StorageFailure>()),
      );
      final List<Category> all = await repo.getAll();
      expect(all.single.id, 'c1');

      await db.close();
      await expectLater(repo.getById('c1'), throwsA(isA<StateError>()));
    },
  );

  group('create and updateDetails', () {
    test('rejects duplicates across active and archived categories', () async {
      final Category active = await repo.create(
        name: 'Mobilität',
        icon: 'directions_car',
        color: '#3D6B8C',
      );
      await fx.addCategory(
        id: 'archived',
        name: 'Altkategorie',
        archivedAt: DateTime.utc(2026, 1, 1),
      );

      await expectLater(
        repo.create(name: '  MOBILITÄT ', icon: 'category', color: '#1E5B45'),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'nameDuplicate',
          ),
        ),
      );
      await expectLater(
        repo.create(name: 'ALTKATEGORIE', icon: 'category', color: '#1E5B45'),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'nameDuplicate',
          ),
        ),
      );
      await expectLater(
        repo.updateDetails(
          id: active.id,
          name: '  altkategorie ',
          icon: 'category',
          color: '#1E5B45',
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'nameDuplicate',
          ),
        ),
      );

      // Keeping the same name and changing icon/color is allowed.
      final Category same = await repo.updateDetails(
        id: active.id,
        name: '  MOBILITÄT ',
        icon: 'category',
        color: '#B4763B',
      );
      expect(same.icon, 'category');
      expect(same.color, '#B4763B');
      expect(same.name, '  MOBILITÄT ');
      expect((await repo.getById(active.id))?.color, '#B4763B');
      await expectLater(
        repo.updateDetails(
          id: 'missing',
          name: 'X',
          icon: 'category',
          color: '#1E5B45',
        ),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('rejects icons and colors outside the curated sets', () async {
      await expectLater(
        repo.create(name: 'Frei', icon: 'rocket', color: '#1E5B45'),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'icon',
          ),
        ),
      );
      await expectLater(
        repo.create(name: 'Frei', icon: 'category', color: '#123456'),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'color',
          ),
        ),
      );
      final Category created = await repo.create(
        name: 'Frei',
        icon: 'category',
        color: '#b4763b',
      );
      expect(created.color, '#B4763B');
      expect(await db.select(db.categories).get(), hasLength(1));
      await expectLater(
        repo.updateDetails(
          id: created.id,
          name: 'Frei',
          icon: 'category',
          color: '#FFFFFF',
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'color',
          ),
        ),
      );
    });
  });

  group('archive and restore', () {
    test('archive is idempotent and keeps bookings, budgets and current name '
        'accessible; restore makes it active again', () async {
      final Category created = await repo.create(
        name: 'Wohnen',
        icon: 'home',
        color: '#1E5B45',
      );
      final account = await fx.addAccount(id: 'acc', name: 'Giro');
      await fx.addTransaction(
        id: 'tx',
        accountId: account.id,
        categoryId: created.id,
        title: 'Miete',
      );
      await fx.addBudget(
        id: 'budget',
        categoryId: created.id,
        effectiveMonth: '2026-12',
      );

      final DateTime archivedAt = DateTime.utc(2026, 12, 24, 10);
      await repo.archive(id: created.id, archivedAt: archivedAt);
      Category archived = (await repo.getById(created.id))!;
      expect(archived.archivedAt, archivedAt);
      expect(
        (await db.select(db.transactions).get()).single.categoryId,
        created.id,
      );
      expect(
        (await DriftBudgetRepository(db).activeVersionsForCategory(created.id))
            .single
            .id,
        'budget',
      );

      // Archive keeps the first timestamp.
      await repo.archive(
        id: created.id,
        archivedAt: DateTime.utc(2026, 12, 25),
      );
      archived = (await repo.getById(created.id))!;
      expect(archived.archivedAt, archivedAt);

      await repo.restore(id: created.id);
      expect((await repo.getById(created.id))?.archivedAt, isNull);
      await repo.restore(id: created.id);
      expect((await repo.getById(created.id))?.archivedAt, isNull);

      await expectLater(
        repo.archive(id: 'missing', archivedAt: archivedAt),
        throwsA(isA<NotFoundFailure>()),
      );
      await expectLater(
        repo.restore(id: 'missing'),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('archive auto-pauses affected active recurring rules and restore '
        'does not resume them', () async {
      final Category category = await repo.create(
        name: 'Wohnen',
        icon: 'home',
        color: '#1E5B45',
      );
      final Category other = await repo.create(
        name: 'Freizeit',
        icon: 'flight',
        color: '#3D6B8C',
      );
      final account = await fx.addAccount(id: 'acc', name: 'Giro');
      await fx.addRecurringRule(
        id: 'category-rule',
        accountId: account.id,
        categoryId: category.id,
        startDate: '2026-01-01',
        anchorMonth: 1,
        anchorDay: 1,
        nextDueDate: '2026-01-01',
      );
      await fx.addRecurringRule(
        id: 'other-rule',
        accountId: account.id,
        categoryId: other.id,
        startDate: '2026-01-01',
        anchorMonth: 1,
        anchorDay: 1,
        nextDueDate: '2026-01-01',
      );
      await fx.addRecurringRule(
        id: 'manual-paused',
        accountId: account.id,
        categoryId: category.id,
        startDate: '2026-01-01',
        anchorMonth: 1,
        anchorDay: 1,
        nextDueDate: '2026-01-01',
        paused: true,
      );
      await fx.addRecurringRule(
        id: 'ended-rule',
        accountId: account.id,
        categoryId: category.id,
        startDate: '2025-01-01',
        anchorMonth: 1,
        anchorDay: 1,
        nextDueDate: '2026-01-01',
        endDate: '2025-12-31',
      );
      await fx.addRecurringRule(
        id: 'deleted-rule',
        accountId: account.id,
        categoryId: category.id,
        startDate: '2026-01-01',
        anchorMonth: 1,
        anchorDay: 1,
        nextDueDate: '2026-01-01',
        deletedAt: DateTime.utc(2026, 1, 1),
      );

      await repo.archive(id: category.id, archivedAt: DateTime.utc(2026, 1, 2));
      final Map<String, bool> paused = <String, bool>{
        for (final RecurringRuleRow row
            in await db.select(db.recurringRules).get())
          row.id: row.paused,
      };
      expect(paused['category-rule'], isTrue);
      expect(paused['other-rule'], isFalse);
      expect(paused['manual-paused'], isTrue);
      expect(paused['ended-rule'], isFalse);
      expect(paused['deleted-rule'], isFalse);

      await repo.restore(id: category.id);
      final Map<String, bool> afterRestore = <String, bool>{
        for (final RecurringRuleRow row
            in await db.select(db.recurringRules).get())
          row.id: row.paused,
      };
      expect(afterRestore['category-rule'], isTrue);
      expect(afterRestore['other-rule'], isFalse);
      final DriftRecurringRepository recurring = DriftRecurringRepository(
        db,
        DriftTransactionRepository(db),
      );
      expect(await recurring.catchUpDue(today: '2026-01-01'), 1);
      final rows = await db
          .customSelect(
            'SELECT recurring_rule_id FROM transactions '
            'WHERE recurring_rule_id IS NOT NULL',
          )
          .get();
      expect(
        rows.map((row) => row.read<String>('recurring_rule_id')).toList(),
        <String>['other-rule'],
      );
    });

    test('rename keeps booking and budget references and updates search under '
        'the new name', () async {
      final Category created = await repo.create(
        name: 'Wohnen',
        icon: 'home',
        color: '#1E5B45',
      );
      final account = await fx.addAccount(id: 'acc', name: 'Giro');
      await fx.addTransaction(
        id: 'tx',
        accountId: account.id,
        categoryId: created.id,
        title: 'Miete',
      );
      await fx.addBudget(
        id: 'budget',
        categoryId: created.id,
        effectiveMonth: '2026-12',
      );

      final Category renamed = await repo.updateDetails(
        id: created.id,
        name: 'Haushalt',
        icon: 'cleaning_services',
        color: '#4D7B5C',
      );
      expect(renamed.id, created.id);
      expect(renamed.name, 'Haushalt');
      expect(renamed.icon, 'cleaning_services');
      expect(renamed.color, '#4D7B5C');
      expect(
        (await db.select(db.transactions).get()).single.categoryId,
        created.id,
      );
      expect((await db.select(db.budgets).get()).single.categoryId, created.id);

      final DriftTransactionRepository transactions =
          DriftTransactionRepository(db);
      final TransactionPage byNewName = await transactions.listPage(
        search: 'Haushalt',
      );
      expect(byNewName.items.map((Transaction t) => t.id), <String>['tx']);
      expect((await transactions.listPage(search: 'Wohnen')).items, isEmpty);
    });
  });
}
