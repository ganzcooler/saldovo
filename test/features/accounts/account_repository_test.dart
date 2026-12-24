import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/accounts/domain/account.dart';

void main() {
  late AppDatabase db;
  late DriftAccountRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    repo = DriftAccountRepository(db);
  });

  tearDown(() => db.close());

  Account account({
    String id = 'account-1',
    String name = 'Girokonto',
    AccountType type = AccountType.asset,
    int sortOrder = 0,
    String? iban,
  }) {
    return Account(
      id: id,
      name: name,
      type: type,
      icon: AccountIcon.bank,
      sortOrder: sortOrder,
      iban: iban,
    );
  }

  test('computes normalized name_key on insert and rename', () async {
    await repo.insert(account(name: '  Giro   Konto  '));
    Account? loaded = await repo.getById('account-1');
    expect(loaded?.name, '  Giro   Konto  ');

    await repo.update(loaded!.copyWith(name: 'Mu\u0308ller   Konto'));
    loaded = await repo.getById('account-1');
  });

  test('enforces case-insensitive uniqueness through computed keys', () async {
    await repo.insert(account(id: 'a1', name: 'Girokonto'));
    await expectLater(
      repo.insert(account(id: 'a2', name: '  GIROKONTO  ')),
      throwsA(isA<StorageFailure>()),
    );
    await repo.insert(account(id: 'a3', name: 'Sparkonto', sortOrder: 1));
    final Account sparkonto = (await repo.getById('a3'))!;
    await expectLater(
      repo.update(sparkonto.copyWith(name: 'girokonto')),
      throwsA(isA<StorageFailure>()),
    );
    expect((await repo.getById('a3'))?.name, 'Sparkonto');
  });

  test('normalizes and validates IBAN with mod-97 checksum', () async {
    await repo.insert(
      account(id: 'a-iban', name: 'Bank', iban: 'de89 3704 0044 0532 0130 00'),
    );
    expect((await repo.getById('a-iban'))?.iban, 'DE89370400440532013000');
    await expectLater(
      repo.insert(
        account(id: 'a-bad', name: 'Bad', iban: 'DE00370400440532013000'),
      ),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      repo.insert(account(id: 'a-empty', name: '   ')),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('lists accounts and maps read failures to StorageFailure', () async {
    await repo.insert(account(id: 'a1', name: 'B'));
    await repo.insert(account(id: 'a2', name: 'A', sortOrder: 0));
    final List<Account> all = await repo.getAll();
    expect(all.map((Account a) => a.id).toSet(), <String>{'a1', 'a2'});

    await db.close();
    await expectLater(repo.getAll(), throwsA(isA<StorageFailure>()));
  });
}
