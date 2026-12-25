import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Batch, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/logging/app_logger.dart';
import 'package:saldovo/core/logging/log_formatter.dart';
import 'package:saldovo/core/logging/log_sinks.dart';
import 'package:saldovo/features/backup/data/backup_export_service.dart';
import 'package:saldovo/features/backup/data/drift_backup_snapshot_reader.dart';
import 'package:saldovo/features/backup/data/isolate_backup_crypto_engine.dart';
import 'package:saldovo/features/backup/domain/backup_crypto.dart';
import 'package:saldovo/features/backup/domain/backup_export_models.dart';
import 'package:saldovo/features/backup/domain/backup_format.dart';
import 'package:saldovo/features/backup/domain/backup_snapshot.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/domain/user_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/backup_fakes.dart';
import '../../helpers/database_fixture.dart';

class _CapturingSink implements LogSink {
  final List<LogRecord> records = <LogRecord>[];

  @override
  void write(LogRecord record) => records.add(record);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('empty database round-trips as a valid zero-count backup', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final DriftBackupSnapshotReader reader = DriftBackupSnapshotReader(db);
    final BackupSnapshot snapshot = await reader.readSnapshot();
    final DateTime now = DateTime.utc(2026, 12, 25, 10, 15);
    final EncryptedBackup encrypted = await encryptBackupFile(
      snapshot: snapshot,
      metadata: BackupMetadata(
        createdAt: now,
        exportedAt: now,
        appVersion: '1.0.0',
        buildNumber: 1,
        schemaVersion: AppDatabase.currentSchemaVersion,
      ),
      passphrase: 'correct horse battery staple',
      profile: BackupKdfProfile.minimum,
    );
    final DecodedBackupFile decoded = await decryptBackupFile(
      bytes: encrypted.bytes,
      passphrase: 'correct horse battery staple',
    );
    final Map<String, Object?> counts =
        decoded.payload['counts']! as Map<String, Object?>;
    expect(counts.values, everyElement(0));
    final Map<String, Object?> data =
        decoded.payload['data']! as Map<String, Object?>;
    for (final String key in backupPayloadTableKeys) {
      expect(data[key], isEmpty, reason: key);
    }
    expect(
      encrypted.fileName,
      matches(RegExp(r'^saldovo-backup-\d{8}-\d{6}\.saldovo$')),
    );
  });

  test(
    '50k transactions round-trip without row_id and within limits',
    () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final DbFixture fx = DbFixture(db);
      final account = await fx.addAccount(name: 'Girokonto');
      final category = await fx.addCategory(name: 'Lebensmittel');
      final DateTime now = DateTime.utc(2026, 12, 25, 10, 15);
      await DriftUserPreferencesRepository(db).setThemeMode(AppThemeMode.dark);
      await DriftUserPreferencesRepository(db).setTextScale(largeTextScale);
      await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);

      const int count = 50000;
      await db.batch((Batch batch) {
        for (int i = 0; i < count; i++) {
          final String day = (i % 28 + 1).toString().padLeft(2, '0');
          final String month = (i % 12 + 1).toString().padLeft(2, '0');
          final String year = (2020 + i % 7).toString();
          batch.insert(
            db.transactions,
            TransactionsCompanion.insert(
              id: '01900000-0000-7000-8000-${i.toString().padLeft(12, '0')}',
              type: 'expense',
              amountCents: 100 + i % 5000,
              occurredAt: '$year-$month-${day}T10:00',
              accountId: account.id,
              categoryId: Value(category.id),
              title: 'Buchung $i',
              deletedAt: Value(
                i % 1000 == 0 ? '2026-01-01T00:00:00.000Z' : null,
              ),
            ),
          );
        }
      });

      final DriftBackupSnapshotReader reader = DriftBackupSnapshotReader(db);
      final BackupSnapshot snapshot = await reader.readSnapshot();
      expect(snapshot.counts['transactions'], count);
      final EncryptedBackup encrypted = await encryptBackupFile(
        snapshot: snapshot,
        metadata: BackupMetadata(
          createdAt: now,
          exportedAt: now,
          appVersion: '1.0.0',
          buildNumber: 1,
          schemaVersion: AppDatabase.currentSchemaVersion,
        ),
        passphrase: 'correct horse battery staple',
      );
      expect(
        encrypted.bytes.length,
        lessThanOrEqualTo(BackupFormat.maxBackupFileBytes),
      );
      final DecodedBackupFile decoded = await decryptBackupFile(
        bytes: encrypted.bytes,
        passphrase: 'correct horse battery staple',
      );
      final Map<String, Object?> counts =
          decoded.payload['counts']! as Map<String, Object?>;
      expect(counts['transactions'], count);
      expect(counts['accounts'], 1);
      expect(counts['categories'], 1);
      expect(counts['userPreferences'], 1);
      final Map<String, Object?> data =
          decoded.payload['data']! as Map<String, Object?>;
      final List<Object?> transactions = data['transactions']! as List<Object?>;
      expect(transactions, hasLength(count));
      final Map<String, Object?> first =
          transactions.first! as Map<String, Object?>;
      expect(first.keys, isNot(contains('row_id')));
      expect(first['title'], 'Buchung 0');
      expect(first['deleted_at'], '2026-01-01T00:00:00.000Z');
      final Map<String, Object?> last =
          transactions.last! as Map<String, Object?>;
      expect(last['title'], 'Buchung 49999');
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'header, filename and logs never contain financial data or passphrase',
    () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final DbFixture fx = DbFixture(db);
      final account = await fx.addAccount(name: 'Geheimkonto Nord');
      final category = await fx.addCategory(name: 'Geheimkategorie');
      await fx.addTransaction(
        accountId: account.id,
        categoryId: category.id,
        title: 'Geheimarztbesuch',
        payee: 'Geheimempfänger',
        note: 'Geheimnotiz',
        amountCents: 123456,
      );
      await DriftUserPreferencesRepository(db).setThemeMode(AppThemeMode.dark);
      SharedPreferences.setMockInitialValues(<String, Object>{
        'app_lock_enabled': true,
        'last_backup_at': '2026-01-01T00:00:00.000Z',
      });

      final _CapturingSink sink = _CapturingSink();
      AppLogging.configureForTesting(sinks: <LogSink>[sink]);
      addTearDown(AppLogging.resetForTesting);

      final FakeBackupTempStore tempStore = FakeBackupTempStore();
      final FakeBackupFileActions actions = FakeBackupFileActions()
        ..shareError = Exception('Geheimkonto Nord 123456');
      final BackupExportService service = BackupExportService(
        snapshotReader: DriftBackupSnapshotReader(db),
        cryptoEngine: const IsolateBackupCryptoEngine(),
        tempStore: tempStore,
        fileActions: actions,
        statusRepository: FakeBackupStatusRepository(),
        storagePreflight: FakeBackupStoragePreflight(),
        appInfoReader: FakeBackupAppInfoReader(),
        clock: () => DateTime.utc(2026, 12, 25, 10, 15),
      );
      await expectLater(
        service.export(
          passphrase: 'Correct Horse Geheim 123',
          target: BackupExportTarget.share,
          cancelToken: BackupCancelToken(),
        ),
        throwsA(anything),
      );

      final Uint8List bytes = tempStore.writtenBytes.single;
      final Map<String, Object?> container =
          jsonDecode(utf8.decode(bytes)) as Map<String, Object?>;
      // Inspect the plaintext header only (excluding the random ciphertext).
      final Map<String, Object?> header = Map<String, Object?>.from(container)
        ..remove('payload');
      final String headerText = jsonEncode(header);
      for (final String secret in <String>[
        'Geheimkonto',
        'Geheimkategorie',
        'Geheimarztbesuch',
        'Geheimempfänger',
        'Geheimnotiz',
        'Correct Horse Geheim 123',
        '123456',
      ]) {
        expect(headerText, isNot(contains(secret)));
      }
      expect(
        tempStore.written.single.fileName,
        'saldovo-backup-20261225-101500.saldovo',
      );
      expect(tempStore.written.single.fileName, isNot(contains('Geheim')));

      final String logs = sink.records.map(formatLogRecord).join('\n');
      for (final String secret in <String>[
        'Geheimkonto',
        'Geheimkategorie',
        'Geheimarztbesuch',
        'Geheimempfänger',
        'Geheimnotiz',
        'Correct Horse Geheim 123',
      ]) {
        expect(logs, isNot(contains(secret)));
      }
      expect(logs, contains('backup.export_failed'));

      // Device-bound settings (App Lock, last backup time) are not DB/export
      // preferences and cannot leak into the payload data tables.
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('app_lock_enabled'), isTrue);
      final BackupSnapshot snapshot = await DriftBackupSnapshotReader(db)
          .readSnapshot();
      expect(snapshot.tables['userPreferences']!.single.keys, <String>[
        'id',
        'theme_mode',
        'text_scale',
        'onboarding_completed',
      ]);
      expect(snapshot.tables.keys, isNot(contains('shared_preferences')));
    },
  );
}
