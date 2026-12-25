import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../../helpers/database_fixture.dart';
import '../../helpers/performance_seed.dart';

void main() {
  group('schema version and migrations', () {
    late Directory temp;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('saldovo-migration-');
    });

    tearDown(() async {
      if (await temp.exists()) {
        await temp.delete(recursive: true);
      }
    });

    // Schema v1 is the only released version, so there is no upgrade path to
    // exercise yet. These tests cover fresh v1 creation and the 50k-data/FK/FTS
    // rebuild gate that every future migration must also satisfy.
    test('fresh file database records schema version 1 and no destructive '
        'fallback exists', () async {
      final File file = File(p.join(temp.path, 'saldovo.sqlite'));
      final AppDatabase db = AppDatabase.open(file);
      await db.ensureReady();
      expect(db.schemaVersion, 1);
      final row = await db.customSelect('PRAGMA user_version').getSingle();
      expect(row.data.values.first, 1);
      final DbFixture fx = DbFixture(db);
      await fx.addAccount(id: 'keep-account', name: 'Girokonto');
      await db.close();

      // Pretend a newer database schema exists: opening must fail instead of
      // destroying/recreating the existing data.
      final sqlite.Database raw = sqlite.sqlite3.open(file.path);
      raw.execute('PRAGMA user_version = 2');
      raw.close();

      final AppDatabase reopened = AppDatabase.open(file);
      await expectLater(
        reopened.ensureReady(),
        throwsA(
          predicate((Object error) => error.toString().contains('downgrade')),
        ),
      );
      await reopened.close();

      final sqlite.Database verify = sqlite.sqlite3.open(file.path);
      final sqlite.ResultSet result = verify.select(
        'SELECT COUNT(*) AS c FROM accounts',
      );
      expect(result.single['c'], 1);
      verify.close();
    });

    test('has a checked-in schema snapshot for every released version', () {
      for (
        int version = 1;
        version <= AppDatabase.currentSchemaVersion;
        version++
      ) {
        expect(
          File(
            p.join(
              'lib',
              'core',
              'database',
              'schemas',
              'drift_schema_v$version.json',
            ),
          ).existsSync(),
          isTrue,
          reason: 'schema snapshot v$version',
        );
      }
    });

    test(
      'v1 schema handles 50k transactions with foreign_key_check, FTS '
      'rebuild and integrity checks (no upgrade exists yet)',
      () async {
        final File file = File(p.join(temp.path, 'saldovo-50k.sqlite'));
        final AppDatabase db = AppDatabase.open(file);
        addTearDown(db.close);
        await db.ensureReady();
        final PerformanceSeed seed = await seedPerformanceDatabase(db);
        expect(seed.transactionCount, 50000);

        final countRow = await db
            .customSelect('SELECT COUNT(*) AS c FROM transactions')
            .getSingle();
        expect(countRow.read<int>('c'), 50000);
        expect(await db.foreignKeyViolations(), isEmpty);
        final integrity = await db
            .customSelect('PRAGMA integrity_check')
            .getSingle();
        expect(integrity.data.values.first, 'ok');
        await db.checkFtsIntegrity();

        await db.rebuildFts();
        await db.checkFtsIntegrity();

        final TransactionRepository repository = DriftTransactionRepository(db);
        final TransactionPage page = await repository.listPage(
          search: 'Kaffee 404',
          limit: 50,
        );
        expect(page.items, isNotEmpty);
        expect(
          page.items.map((transaction) => transaction.title),
          contains('Kaffee 404'),
        );
      },
      timeout: const Timeout(Duration(minutes: 3)),
      tags: 'benchmark',
    );
  });
}
