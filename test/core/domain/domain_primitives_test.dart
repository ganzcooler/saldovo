import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/domain/name_key.dart';
import 'package:saldovo/core/ids/uuid_v7.dart';
import 'package:saldovo/core/time/wall_clock.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../helpers/database_fixture.dart';

void main() {
  group('identifiers', () {
    test('generateUuidV7 emits RFC 4122 version 7 identifiers', () {
      final RegExp pattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      final Set<String> ids = <String>{};
      for (int i = 0; i < 50; i++) {
        final String id = generateUuidV7();
        expect(pattern.hasMatch(id), isTrue, reason: id);
        ids.add(id);
      }
      expect(ids.length, 50);
    });

    test('UUIDv4 identifiers from older backups remain valid', () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ensureReady();
      final DbFixture fx = DbFixture(db);
      const String uuidV4 = 'f47ac10b-58cc-4372-a567-0e02b2c3d479';
      final account = await fx.addAccount(id: uuidV4, name: 'Altbestand');
      expect(account.id, uuidV4);
      final Transaction transaction = await fx.addTransaction(
        id: '9c5b94b1-35de-4912-8c4e-4f5d6f3a2b1c',
        accountId: account.id,
        title: 'Alt',
      );
      expect(
        (await DriftTransactionRepository(db).getById(transaction.id))?.id,
        transaction.id,
      );
    });
  });

  group('wall clock and lifecycle timestamps', () {
    test('formats local minute timestamps and lifecycle UTC timestamps', () {
      final DateTime local = DateTime(2026, 12, 9, 8, 5);
      expect(WallClock.formatMinute(local), '2026-12-09T08:05');
      expect(WallClock.formatDate(local), '2026-12-09');
      expect(WallClock.formatMonth(local), '2026-12');

      final DateTime utc = DateTime.utc(2026, 12, 9, 8, 5, 4, 123, 456);
      final String formatted = WallClock.formatUtc(utc);
      expect(formatted, '2026-12-09T08:05:04.123Z');
      expect(formatted.length, 24);
      expect(
        WallClock.parseUtc(formatted),
        DateTime.utc(2026, 12, 9, 8, 5, 4, 123),
      );
    });

    test('recognises format checks used by the schema', () {
      expect(WallClock.isValidMinute('2026-01-31T23:59'), isTrue);
      expect(WallClock.isValidMinute('2026-01-31'), isFalse);
      expect(WallClock.isValidDate('2026-01-31'), isTrue);
      expect(WallClock.isValidDate('2026-1-31'), isFalse);
      expect(WallClock.isValidMonth('2026-01'), isTrue);
      expect(WallClock.isValidMonth('2026-1'), isFalse);
    });
  });

  test(
    'normalizeNameKey applies NFC, trim, whitespace collapse and lower case',
    () {
      expect(normalizeNameKey('  Mu\u0308ller   Konto  '), 'müller konto');
      expect(normalizeNameKey('MÜLLER Konto'), 'müller konto');
      expect(normalizeNameKey('Straße'), 'straße');
    },
  );

  test('schema has no audit timestamps or change log', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.ensureReady();
    for (final String table in LogicalBackupTables.names) {
      final List<String> columns =
          (await db.customSelect('PRAGMA table_info($table)').get())
              .map((row) => row.read<String>('name'))
              .toList();
      expect(columns, isNot(contains('created_at')), reason: table);
      expect(columns, isNot(contains('updated_at')), reason: table);
    }
    final row = await db
        .customSelect(
          "SELECT COUNT(*) AS c FROM sqlite_master "
          "WHERE name LIKE '%change_log%' OR name LIKE '%audit%'",
        )
        .getSingle();
    expect(row.read<int>('c'), 0);
  });
}
