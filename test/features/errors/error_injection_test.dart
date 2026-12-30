import 'package:drift/drift.dart' show QueryRow;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/app/bootstrap/bootstrap_controller.dart';
import 'package:saldovo/app/bootstrap/bootstrap_state.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/data/user_preferences_repository_provider.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../helpers/database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SQLITE_FULL maps to StorageFailure.full, rolls back FTS and rows, and '
      'retry succeeds after space is available', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.ensureReady();
    final DbFixture fx = DbFixture(db);
    await fx.addAccount(id: 'a', name: 'Girokonto');
    await fx.addCategory(id: 'c', name: 'Lebensmittel');
    final DriftTransactionRepository repository = DriftTransactionRepository(
      db,
    );
    final QueryRow pagesRow = await db
        .customSelect('PRAGMA page_count')
        .getSingle();
    final int pages = pagesRow.read<int>('page_count');
    await db.customStatement('PRAGMA max_page_count = $pages');

    final Transaction huge = Transaction(
      id: 'full-tx',
      type: TransactionType.expense,
      amountCents: 100,
      occurredAt: '2026-12-10T10:00',
      accountId: 'a',
      categoryId: 'c',
      title: 'Große Notiz',
      note: 'x' * 400000,
    );
    await expectLater(
      repository.insert(huge, now: DateTime(2026, 12, 25, 12)),
      throwsA(
        isA<StorageFailure>().having(
          (StorageFailure failure) => failure.kind,
          'kind',
          StorageFailureKind.full,
        ),
      ),
    );
    final QueryRow countAfterFailure = await db
        .customSelect(
          "SELECT COUNT(*) AS c FROM transactions WHERE id = 'full-tx'",
        )
        .getSingle();
    expect(countAfterFailure.read<int>('c'), 0);
    expect((await repository.listPage(search: 'Große Notiz')).items, isEmpty);
    await db.checkFtsIntegrity();

    // Free space again: the exact retry is idempotent and succeeds.
    await db.customStatement('PRAGMA max_page_count = 100000');
    await repository.insert(huge, now: DateTime(2026, 12, 25, 12));
    final List<Transaction> rows = (await repository.listPage(
      search: 'Große Notiz',
    )).items;
    expect(rows, hasLength(1));
    expect(rows.single.id, 'full-tx');
    await db.checkFtsIntegrity();
  });

  test('bootstrap database error reaches failure state without data and retry '
      'recovers with the same database', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.ensureReady();
    int attempts = 0;
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        appDatabaseOpenerProvider.overrideWithValue(() async {
          attempts++;
          if (attempts == 1) {
            throw SqliteException(
              extendedResultCode: 26,
              message: 'file is not a database',
            );
          }
          return db;
        }),
        userPreferencesRepositoryProvider.overrideWithValue(
          DriftUserPreferencesRepository(db),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(bootstrapControllerProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(
      container.read(bootstrapControllerProvider).stage,
      BootstrapStage.failure,
    );
    expect(attempts, 1);

    await container.read(bootstrapControllerProvider.notifier).retry();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(
      container.read(bootstrapControllerProvider).stage,
      BootstrapStage.ready,
    );
    expect(attempts, 2);
  });
}
