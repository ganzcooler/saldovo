import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/domain/name_key.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/accounts/domain/account_opening.dart';
import 'package:saldovo/features/categories/domain/category_palette.dart';
import 'package:saldovo/features/categories/domain/default_categories.dart';
import 'package:saldovo/features/onboarding/data/drift_onboarding_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../helpers/database_fixture.dart';

final RegExp _uuidV7 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

Future<int> _count(AppDatabase db, String table) async {
  final QueryRow row = await db
      .customSelect('SELECT COUNT(*) AS c FROM $table')
      .getSingle();
  return row.read<int>('c');
}

void main() {
  late AppDatabase db;
  late DriftOnboardingRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    repo = DriftOnboardingRepository(db);
  });

  tearDown(() => db.close());

  test(
    'opening a fresh database seeds nothing and leaves onboarding open',
    () async {
      expect(await _count(db, 'accounts'), 0);
      expect(await _count(db, 'categories'), 0);
      expect(await _count(db, 'transactions'), 0);
      expect(await _count(db, 'user_preferences'), 0);
    },
  );

  test(
    'completeWithAccount creates account, opening balance, 16 categories and '
    'completes onboarding atomically',
    () async {
      await repo.completeWithAccount(
        const AccountOpening(
          name: 'Girokonto',
          type: AccountType.asset,
          icon: AccountIcon.bank,
          iban: 'de89 3704 0044 0532 0130 00',
          openingBalanceCents: 123456,
          openingBalanceDate: '2026-12-10',
        ),
      );

      final List<AccountRow> accounts = await db.select(db.accounts).get();
      expect(accounts, hasLength(1));
      final AccountRow account = accounts.single;
      expect(account.name, 'Girokonto');
      expect(account.nameKey, 'girokonto');
      expect(account.type, 'asset');
      expect(account.icon, 'bank');
      expect(account.sortOrder, 0);
      expect(account.iban, 'DE89370400440532013000');
      expect(account.archivedAt, isNull);

      final List<TransactionRow> transactions = await db
          .select(db.transactions)
          .get();
      expect(transactions, hasLength(1));
      final TransactionRow opening = transactions.single;
      expect(opening.type, TransactionType.adjustment.name);
      expect(opening.amountCents, 123456);
      expect(opening.occurredAt, '2026-12-10T00:00');
      expect(opening.accountId, account.id);
      expect(opening.title, 'Anfangsbestand');
      expect(opening.categoryId, isNull);
      expect(opening.payee, isNull);
      expect(opening.targetAccountId, isNull);
      expect(opening.deletedAt, isNull);

      final List<CategoryRow> categories = await db.select(db.categories).get();
      expect(categories, hasLength(16));
      expect(
        categories.map((CategoryRow category) => category.name).toSet(),
        defaultCategoryTemplates.map((template) => template.name).toSet(),
      );
      for (final DefaultCategoryTemplate template in defaultCategoryTemplates) {
        final CategoryRow category = categories.singleWhere(
          (CategoryRow row) => row.name == template.name,
        );
        expect(category.icon, template.icon);
        expect(category.archivedAt, isNull);
        expect(category.color, isNotNull);
        expect(CategoryPalette.colors, contains(category.color));
        expect(_uuidV7.hasMatch(category.id), isTrue, reason: category.id);
        expect(category.nameKey, normalizeNameKey(template.name));
      }
      expect(
        categories.map((CategoryRow row) => row.id).toSet(),
        hasLength(16),
      );

      final UserPreferencesRow prefs = await db
          .select(db.userPreferencesTable)
          .getSingle();
      expect(prefs.onboardingCompleted, isTrue);

      expect(await _count(db, 'budgets'), 0);
      expect(await _count(db, 'recurring_rules'), 0);
      expect(await _count(db, 'import_batches'), 0);
    },
  );

  test('zero or missing opening balance creates no transaction', () async {
    await repo.completeWithAccount(
      const AccountOpening(
        name: 'Kreditkarte',
        type: AccountType.liability,
        icon: AccountIcon.card,
        openingBalanceCents: 0,
      ),
    );
    expect(await _count(db, 'transactions'), 0);
    expect(await _count(db, 'accounts'), 1);
    expect(await _count(db, 'categories'), 16);
  });

  test('negative opening balance is stored signed for liabilities', () async {
    await repo.completeWithAccount(
      const AccountOpening(
        name: 'Kreditkarte',
        type: AccountType.liability,
        icon: AccountIcon.card,
        openingBalanceCents: -50000,
        openingBalanceDate: '2026-12-01',
      ),
    );
    final TransactionRow opening = await db.select(db.transactions).getSingle();
    expect(opening.amountCents, -50000);
    expect(opening.occurredAt, '2026-12-01T00:00');
  });

  test('completeWithoutAccount sets onboarding completed and seeds categories '
      'without account or transaction', () async {
    await repo.completeWithoutAccount();
    expect(await _count(db, 'accounts'), 0);
    expect(await _count(db, 'transactions'), 0);
    expect(await _count(db, 'categories'), 16);
    final UserPreferencesRow prefs = await db
        .select(db.userPreferencesTable)
        .getSingle();
    expect(prefs.onboardingCompleted, isTrue);
  });

  test(
    'completion is idempotent for repeated calls and creates no duplicates',
    () async {
      await repo.completeWithoutAccount();
      await repo.completeWithoutAccount();
      await repo.completeWithAccount(
        const AccountOpening(
          name: 'Zweites Konto',
          type: AccountType.asset,
          icon: AccountIcon.bank,
          openingBalanceCents: 1000,
          openingBalanceDate: '2026-12-10',
        ),
      );
      expect(await _count(db, 'accounts'), 0);
      expect(await _count(db, 'transactions'), 0);
      expect(await _count(db, 'categories'), 16);
      await db.close();

      final AppDatabase second = AppDatabase(NativeDatabase.memory());
      addTearDown(second.close);
      await second.ensureReady();
      final DriftOnboardingRepository secondRepo = DriftOnboardingRepository(
        second,
      );
      const AccountOpening opening = AccountOpening(
        name: 'Girokonto',
        type: AccountType.asset,
        icon: AccountIcon.bank,
      );
      await secondRepo.completeWithAccount(opening);
      await secondRepo.completeWithAccount(opening);
      await secondRepo.completeWithoutAccount();
      expect(await _count(second, 'accounts'), 1);
      expect(await _count(second, 'transactions'), 0);
      expect(await _count(second, 'categories'), 16);
    },
  );

  test(
    'renaming and archiving all categories does not trigger another seed',
    () async {
      await repo.completeWithoutAccount();
      final List<CategoryRow> categories = await db.select(db.categories).get();
      for (final CategoryRow category in categories) {
        await (db.update(
          db.categories,
        )..where((Categories table) => table.id.equals(category.id))).write(
          CategoriesCompanion(
            name: Value('Umbenannt ${category.id}'),
            nameKey: Value('umbenannt ${category.id}'),
            archivedAt: const Value('2026-12-10T10:00:00.000Z'),
          ),
        );
      }
      await repo.completeWithoutAccount();
      expect(await _count(db, 'categories'), 16);
      expect(
        (await db.select(db.categories).get()).every(
          (CategoryRow category) =>
              category.name.startsWith('Umbenannt ') &&
              category.archivedAt != null,
        ),
        isTrue,
      );
    },
  );

  test('a failure while seeding rolls back account, opening balance and '
      'preferences completely', () async {
    await rawInsert(
      db,
      'CREATE TRIGGER fail_categories BEFORE INSERT ON categories '
      "BEGIN SELECT RAISE(ABORT, 'boom'); END",
    );
    await expectLater(
      repo.completeWithAccount(
        const AccountOpening(
          name: 'Girokonto',
          type: AccountType.asset,
          icon: AccountIcon.bank,
          openingBalanceCents: 5000,
          openingBalanceDate: '2026-12-10',
        ),
      ),
      throwsA(isA<StorageFailure>()),
    );
    expect(await _count(db, 'accounts'), 0);
    expect(await _count(db, 'transactions'), 0);
    expect(await _count(db, 'categories'), 0);
    final List<UserPreferencesRow> prefs = await db
        .select(db.userPreferencesTable)
        .get();
    expect(
      prefs.where((UserPreferencesRow row) => row.onboardingCompleted),
      isEmpty,
    );
  });

  test('a failure while writing the opening balance rolls back the account and '
      'seed', () async {
    await rawInsert(
      db,
      'CREATE TRIGGER fail_transactions BEFORE INSERT ON transactions '
      "BEGIN SELECT RAISE(ABORT, 'boom'); END",
    );
    await expectLater(
      repo.completeWithAccount(
        const AccountOpening(
          name: 'Girokonto',
          type: AccountType.asset,
          icon: AccountIcon.bank,
          openingBalanceCents: 5000,
          openingBalanceDate: '2026-12-10',
        ),
      ),
      throwsA(isA<StorageFailure>()),
    );
    expect(await _count(db, 'accounts'), 0);
    expect(await _count(db, 'transactions'), 0);
    expect(await _count(db, 'categories'), 0);
    expect(
      (await db.select(db.userPreferencesTable).get()).where(
        (UserPreferencesRow row) => row.onboardingCompleted,
      ),
      isEmpty,
    );
  });

  test(
    'rejects duplicate names including archived accounts and duplicate IBANs '
    'without partial writes',
    () async {
      final DbFixture fx = DbFixture(db);
      await fx.addAccount(
        name: 'Girokonto',
        archivedAt: DateTime.utc(2026, 12, 1),
        iban: 'DE89370400440532013000',
      );
      await expectLater(
        repo.completeWithAccount(
          const AccountOpening(
            name: '  girokonto  ',
            type: AccountType.asset,
            icon: AccountIcon.bank,
          ),
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure failure) => failure.field,
            'field',
            'nameDuplicate',
          ),
        ),
      );
      await expectLater(
        repo.completeWithAccount(
          const AccountOpening(
            name: 'Andere Bank',
            type: AccountType.asset,
            icon: AccountIcon.bank,
            iban: 'de89 3704 0044 0532 0130 00',
          ),
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure failure) => failure.field,
            'field',
            'ibanDuplicate',
          ),
        ),
      );
      expect(await _count(db, 'accounts'), 1);
      expect(await _count(db, 'categories'), 0);
      expect(
        (await db.select(db.userPreferencesTable).get()).where(
          (UserPreferencesRow row) => row.onboardingCompleted,
        ),
        isEmpty,
      );
    },
  );

  test('rejects future opening balance dates', () async {
    await expectLater(
      repo.completeWithAccount(
        const AccountOpening(
          name: 'Girokonto',
          type: AccountType.asset,
          icon: AccountIcon.bank,
          openingBalanceCents: 1000,
          openingBalanceDate: '2999-01-01',
        ),
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (ValidationFailure failure) => failure.field,
          'field',
          'openingBalanceDate',
        ),
      ),
    );
    expect(await _count(db, 'accounts'), 0);
    expect(await _count(db, 'categories'), 0);
  });
}
