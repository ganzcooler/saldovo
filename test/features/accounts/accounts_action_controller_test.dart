import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/accounts/data/account_repository_provider.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/accounts/presentation/accounts_action_controller.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';

import '../../helpers/controllable_account_repository.dart';
import '../../helpers/database_fixture.dart';

class _ErroringAccountRepository extends ControllableAccountRepository {
  _ErroringAccountRepository(super.delegate);

  bool failArchiveWithError = false;

  @override
  Future<void> archive({required String id, required DateTime archivedAt}) {
    if (failArchiveWithError) {
      return Future<void>.error(StateError('programming error'));
    }
    return super.archive(id: id, archivedAt: archivedAt);
  }
}

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late _ErroringAccountRepository repo;
  late ProviderContainer container;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    repo = _ErroringAccountRepository(
      DriftAccountRepository(db, transactions: DriftTransactionRepository(db)),
    );
    container = ProviderContainer(
      overrides: <Override>[accountRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
  });

  tearDown(() => db.close());

  test(
    'moveBy reorders assets, persists order and clears busy/error',
    () async {
      await fx.addAccount(id: 'a', name: 'Alpha', sortOrder: 0);
      await fx.addAccount(id: 'b', name: 'Beta', sortOrder: 1);
      final List<Account> assets = (await DriftAccountRepository(db).getAll())
          .where((Account account) => account.type == AccountType.asset)
          .toList();
      final Account beta = assets.firstWhere(
        (Account account) => account.id == 'b',
      );
      final AccountsActionController controller = container.read(
        accountsActionControllerProvider.notifier,
      );

      final int? position = await controller.moveBy(
        account: beta,
        group: assets,
        delta: -1,
      );

      expect(position, 1);
      final List<Account> reordered =
          (await DriftAccountRepository(db).getAll())
              .where((Account account) => account.type == AccountType.asset)
              .toList();
      expect(reordered.map((Account account) => account.id).toList(), <String>[
        'b',
        'a',
      ]);
      final AccountsActionState state = container.read(
        accountsActionControllerProvider,
      );
      expect(state.busy, isFalse);
      expect(state.actionError, isNull);
    },
  );

  test(
    'archive failure stores StorageFailure and retry archives the account',
    () async {
      final Account account = await fx.addAccount(id: 'a', name: 'Giro');
      final DateTime archivedAt = DateTime.utc(2026, 12, 30);
      repo.failArchive = true;
      final AccountsActionController controller = container.read(
        accountsActionControllerProvider.notifier,
      );

      final bool archived = await controller.archive(
        account: account,
        archivedAt: archivedAt,
        confirm: () async => true,
      );

      expect(archived, isFalse);
      AccountsActionState state = container.read(
        accountsActionControllerProvider,
      );
      expect(state.busy, isFalse);
      expect(state.actionError, isA<StorageFailure>());

      repo.failArchive = false;
      expect(await controller.retry(), isTrue);

      state = container.read(accountsActionControllerProvider);
      expect(state.busy, isFalse);
      expect(state.actionError, isNull);
      expect(
        (await DriftAccountRepository(db).getById('a'))?.archivedAt,
        isNotNull,
      );
    },
  );

  test('declined confirmation does not archive or set an error', () async {
    final Account account = await fx.addAccount(id: 'a', name: 'Giro');
    repo.failArchive = true;
    final AccountsActionController controller = container.read(
      accountsActionControllerProvider.notifier,
    );

    final bool archived = await controller.archive(
      account: account,
      archivedAt: DateTime.utc(2026, 12, 30),
      confirm: () async => false,
    );

    expect(archived, isFalse);
    final AccountsActionState state = container.read(
      accountsActionControllerProvider,
    );
    expect(state.busy, isFalse);
    expect(state.actionError, isNull);
    expect((await DriftAccountRepository(db).getById('a'))?.archivedAt, isNull);
  });

  test('restore failure stores StorageFailure and retry restores', () async {
    final Account account = await fx.addAccount(
      id: 'a',
      name: 'Alt',
      archivedAt: DateTime.utc(2026, 1, 1),
    );
    repo.failRestore = true;
    final AccountsActionController controller = container.read(
      accountsActionControllerProvider.notifier,
    );

    expect(await controller.restore(account: account), isFalse);
    AccountsActionState state = container.read(
      accountsActionControllerProvider,
    );
    expect(state.busy, isFalse);
    expect(state.actionError, isA<StorageFailure>());

    repo.failRestore = false;
    expect(await controller.retry(), isTrue);

    state = container.read(accountsActionControllerProvider);
    expect(state.busy, isFalse);
    expect(state.actionError, isNull);
    expect((await DriftAccountRepository(db).getById('a'))?.archivedAt, isNull);
  });

  test('confirmation failure stores error and retry re-runs archive', () async {
    final Account account = await fx.addAccount(id: 'a', name: 'Giro');
    int confirmCalls = 0;
    final AccountsActionController controller = container.read(
      accountsActionControllerProvider.notifier,
    );

    final bool archived = await controller.archive(
      account: account,
      archivedAt: DateTime.utc(2026, 12, 30),
      confirm: () async {
        confirmCalls++;
        if (confirmCalls == 1) {
          throw const StorageFailure();
        }
        return true;
      },
    );

    expect(archived, isFalse);
    AccountsActionState state = container.read(
      accountsActionControllerProvider,
    );
    expect(state.busy, isFalse);
    expect(state.actionError, isA<StorageFailure>());
    expect((await DriftAccountRepository(db).getById('a'))?.archivedAt, isNull);

    expect(await controller.retry(), isTrue);
    expect(confirmCalls, 2);
    state = container.read(accountsActionControllerProvider);
    expect(state.actionError, isNull);
    expect(
      (await DriftAccountRepository(db).getById('a'))?.archivedAt,
      isNotNull,
    );
  });

  test('reset clears error and retry state', () async {
    final Account account = await fx.addAccount(id: 'a', name: 'Giro');
    int confirmCalls = 0;
    final AccountsActionController controller = container.read(
      accountsActionControllerProvider.notifier,
    );

    expect(
      await controller.archive(
        account: account,
        archivedAt: DateTime.utc(2026, 12, 30),
        confirm: () async {
          confirmCalls++;
          throw const StorageFailure();
        },
      ),
      isFalse,
    );
    expect(
      container.read(accountsActionControllerProvider).actionError,
      isA<StorageFailure>(),
    );

    controller.reset();

    final AccountsActionState state = container.read(
      accountsActionControllerProvider,
    );
    expect(state.busy, isFalse);
    expect(state.actionError, isNull);
    expect(await controller.retry(), isFalse);
    expect(confirmCalls, 1);
    expect((await DriftAccountRepository(db).getById('a'))?.archivedAt, isNull);
  });

  test('programming error propagates and clears busy state', () async {
    final Account account = await fx.addAccount(id: 'a', name: 'Giro');
    repo.failArchiveWithError = true;
    final AccountsActionController controller = container.read(
      accountsActionControllerProvider.notifier,
    );

    await expectLater(
      controller.archive(
        account: account,
        archivedAt: DateTime.utc(2026, 12, 30),
        confirm: () async => true,
      ),
      throwsA(isA<StateError>()),
    );

    final AccountsActionState state = container.read(
      accountsActionControllerProvider,
    );
    expect(state.busy, isFalse);
    expect(state.actionError, isNull);
    expect(await controller.retry(), isFalse);
    expect((await DriftAccountRepository(db).getById('a'))?.archivedAt, isNull);
  });
}
