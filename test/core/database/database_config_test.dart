import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:saldovo/core/database/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SQLite configuration', () {
    test('file database uses WAL, FULL, FKs, timeout, cache and memory temp '
        'without mmap_size', () async {
      final Directory temp = await Directory.systemTemp.createTemp(
        'saldovo-db-config-',
      );
      addTearDown(() async {
        if (await temp.exists()) {
          await temp.delete(recursive: true);
        }
      });
      final File file = File(p.join(temp.path, 'saldovo.sqlite'));
      final AppDatabase db = AppDatabase.open(file);
      addTearDown(db.close);

      await db.ensureReady();

      Future<Object?> pragma(String name) async {
        final row = await db.customSelect('PRAGMA $name').getSingle();
        return row.data.values.first;
      }

      expect(await pragma('journal_mode'), 'wal');
      expect(await pragma('synchronous'), 2); // FULL
      expect(await pragma('foreign_keys'), 1);
      expect(await pragma('busy_timeout'), 5000);
      expect(await pragma('cache_size'), -8000);
      expect(await pragma('temp_store'), 2); // MEMORY
      expect(
        DatabasePragmas.statements.join('\n'),
        isNot(contains('mmap_size')),
      );
      expect(file.existsSync(), isTrue);
      expect(db.schemaVersion, 1);
    });

    test('in-memory database also gets connection pragmas', () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ensureReady();

      final row = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(row.data.values.first, 1);
      final busy = await db.customSelect('PRAGMA busy_timeout').getSingle();
      expect(busy.data.values.first, 5000);
    });
  });

  group('Schema v1', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.ensureReady();
    });

    tearDown(() => db.close());

    test(
      'contains all logical tables, indexes, view, FTS and triggers',
      () async {
        final List<String> objects =
            (await db
                    .customSelect(
                      "SELECT type, name FROM sqlite_master "
                      "WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
                    )
                    .get())
                .map(
                  (row) =>
                      '${row.read<String>('type')}:${row.read<String>('name')}',
                )
                .toList();

        for (final String table in LogicalBackupTables.names) {
          expect(objects, contains('table:$table'));
        }
        expect(objects, contains('table:transactions_fts'));
        expect(objects, contains('view:transactions_search_view'));
        for (final String trigger in <String>[
          'transactions_ai',
          'transactions_ad',
          'transactions_au',
          'categories_au_name',
          'accounts_au_name',
        ]) {
          expect(objects, contains('trigger:$trigger'));
        }
        for (final String index in <String>[
          'idx_accounts_iban',
          'idx_recurring_due',
          'idx_import_problems_batch',
          'idx_budget_category_month',
          'idx_tx_occurred',
          'idx_tx_account_running',
          'idx_tx_target_running',
          'idx_tx_category_occurred',
          'idx_tx_type_occurred',
          'idx_tx_recurring_occurrence',
          'idx_tx_import_dedupe',
          'idx_tx_import_batch',
        ]) {
          expect(objects, contains('index:$index'));
        }
        // FTS data, view and triggers are derived, not logical backup tables.
        expect(LogicalBackupTables.names, isNot(contains('transactions_fts')));
        expect(
          LogicalBackupTables.names,
          isNot(contains('transactions_search_view')),
        );
        expect(LogicalBackupTables.names.length, 9);
      },
    );

    test(
      'fresh creation seeds no data and starts at schema version 1',
      () async {
        expect(db.schemaVersion, 1);
        for (final String table in LogicalBackupTables.names) {
          final row = await db
              .customSelect('SELECT COUNT(*) AS c FROM $table')
              .getSingle();
          expect(row.read<int>('c'), 0, reason: '$table must be empty');
        }
      },
    );

    test('checked-in schema snapshot matches schema v1', () {
      final File snapshot = File(
        p.join('lib', 'core', 'database', 'schemas', 'drift_schema_v1.json'),
      );
      expect(snapshot.existsSync(), isTrue);
      final Map<String, Object?> json =
          jsonDecode(snapshot.readAsStringSync()) as Map<String, Object?>;
      final List<Object?> entities = json['entities']! as List<Object?>;
      final Set<String> tables = entities
          .cast<Map<String, Object?>>()
          .where((Map<String, Object?> entity) => entity['type'] == 'table')
          .map(
            (Map<String, Object?> entity) =>
                (entity['data']! as Map<String, Object?>)['name']! as String,
          )
          .toSet();
      expect(tables, containsAll(LogicalBackupTables.names));
      expect(tables, isNot(contains('transactions_fts')));
    });

    test('FTS integrity check and rebuild run on an empty database', () async {
      await db.checkFtsIntegrity();
      await db.rebuildFts();
      await db.checkFtsIntegrity();
    });
  });
}
