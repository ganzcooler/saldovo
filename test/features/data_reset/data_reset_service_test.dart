import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/backup/data/restore_file_system.dart';
import 'package:saldovo/features/data_reset/data/data_reset_service.dart';
import 'package:saldovo/features/data_reset/data/device_data_reset_store.dart';
import 'package:saldovo/features/data_reset/domain/data_reset_store.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/domain/user_preferences.dart';

import '../../helpers/database_fixture.dart';

enum _ResetStep {
  markPending,
  clearDeviceSettings,
  deleteRestoreArtifacts,
  closeLiveDatabase,
  deleteLiveDatabase,
  deleteLogs,
  deleteBackupCache,
  openFreshDatabase,
  clearPending,
}

class _InterruptingStore implements DataResetStore {
  _InterruptingStore(this._delegate, this._interruptAfter);

  final DataResetStore _delegate;
  final _ResetStep? _interruptAfter;

  Future<void> _run(_ResetStep step, Future<void> Function() action) async {
    await action();
    if (_interruptAfter == step) {
      throw const StorageFailure();
    }
  }

  @override
  Future<bool> isPending() => _delegate.isPending();

  @override
  Future<void> markPending() =>
      _run(_ResetStep.markPending, _delegate.markPending);

  @override
  Future<void> clearDeviceSettings() =>
      _run(_ResetStep.clearDeviceSettings, _delegate.clearDeviceSettings);

  @override
  Future<void> deleteRestoreArtifacts() =>
      _run(_ResetStep.deleteRestoreArtifacts, _delegate.deleteRestoreArtifacts);

  @override
  Future<void> deleteLiveDatabase() =>
      _run(_ResetStep.deleteLiveDatabase, _delegate.deleteLiveDatabase);

  @override
  Future<void> deleteLogs() =>
      _run(_ResetStep.deleteLogs, _delegate.deleteLogs);

  @override
  Future<void> deleteBackupCache() =>
      _run(_ResetStep.deleteBackupCache, _delegate.deleteBackupCache);

  @override
  Future<void> clearPending() =>
      _run(_ResetStep.clearPending, _delegate.clearPending);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory support;
  late Directory temp;
  late File liveFile;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    support = await Directory.systemTemp.createTemp('saldovo-reset-support-');
    temp = await Directory.systemTemp.createTemp('saldovo-reset-temp-');
    liveFile = File(p.join(support.path, 'saldovo.sqlite'));
  });

  tearDown(() async {
    for (final Directory dir in <Directory>[support, temp]) {
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    }
  });

  DeviceDataResetStore realStore() {
    return DeviceDataResetStore(
      supportDirectory: () async => support,
      temporaryDirectory: () async => temp,
    );
  }

  Future<void> seedOldWorld() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'app_lock_enabled': true,
      'app_lock_timeout_seconds': 300,
      'biometric_enabled': true,
      'last_backup_at': '2026-12-20T10:00:00.000Z',
    });
    final AppDatabase old = AppDatabase.open(liveFile);
    await old.ensureReady();
    final DbFixture fx = DbFixture(old);
    final account = await fx.addAccount(name: 'Altes Konto');
    final category = await fx.addCategory(name: 'Alte Kategorie');
    await fx.addTransaction(
      accountId: account.id,
      categoryId: category.id,
      title: 'Alte Buchung',
      deletedAt: DateTime.utc(2026, 12, 1),
    );
    await fx.addBudget(
      categoryId: category.id,
      effectiveMonth: '2026-12',
      deletedAt: DateTime.utc(2026, 12, 2),
    );
    await fx.addRecurringRule(
      accountId: account.id,
      categoryId: category.id,
      deletedAt: DateTime.utc(2026, 12, 3),
    );
    final batch = await fx.addImportBatch(accountId: account.id);
    await rawInsert(
      old,
      'INSERT INTO import_problems '
      '(id, import_batch_id, row_number, severity, code, message, raw_excerpt) '
      'VALUES (?, ?, ?, ?, ?, ?, ?)',
      <Object?>[
        '01900000-0000-7000-8000-000000000901',
        batch.id,
        2,
        'warning',
        'DATE_FALLBACK',
        'Datum unklar',
        '02.12.2026;Markt',
      ],
    );
    await rawInsert(
      old,
      'INSERT INTO import_mapping_templates '
      '(id, header_signature, mapping_snapshot, fallback_category_id) '
      'VALUES (?, ?, ?, ?)',
      <Object?>[
        '01900000-0000-7000-8000-000000000902',
        'date|amount|title',
        '{"formatVersion":1}',
        category.id,
      ],
    );
    await DriftUserPreferencesRepository(old).setThemeMode(AppThemeMode.dark);
    await DriftUserPreferencesRepository(old).setTextScale(largeTextScale);
    await DriftUserPreferencesRepository(old).setOnboardingCompleted(true);
    await old.close();

    final RestoreFileSystem fileSystem = RestoreFileSystem(
      supportDirectory: () async => support,
    );
    final RestorePaths paths = await fileSystem.paths();
    for (final String path in <String>[
      paths.staged,
      '${paths.staged}-wal',
      paths.backup,
      '${paths.backup}-shm',
      paths.journal,
    ]) {
      File(path).writeAsStringSync('artifact');
    }
    File('${paths.live}-wal').writeAsStringSync('live-wal');
    final Directory logs = Directory(p.join(support.path, 'logs'))
      ..createSync(recursive: true);
    File(p.join(logs.path, 'saldovo-0.log')).writeAsStringSync('log');
    final Directory backups = Directory(p.join(temp.path, 'backups'))
      ..createSync(recursive: true);
    File(p.join(backups.path, 'backup.saldovo')).writeAsStringSync('backup');
  }

  Future<void> expectCleanFreshWorld(AppDatabase fresh) async {
    expect(await realStore().isPending(), isFalse);
    await fresh.ensureReady();
    expect(await fresh.select(fresh.accounts).get(), isEmpty);
    expect(await fresh.select(fresh.categories).get(), isEmpty);
    expect(await fresh.select(fresh.transactions).get(), isEmpty);
    expect(await fresh.select(fresh.budgets).get(), isEmpty);
    expect(await fresh.select(fresh.recurringRules).get(), isEmpty);
    expect(await fresh.select(fresh.importBatches).get(), isEmpty);
    expect(await fresh.select(fresh.importProblems).get(), isEmpty);
    expect(await fresh.select(fresh.importMappingTemplates).get(), isEmpty);
    final prefs = await DriftUserPreferencesRepository(fresh).get();
    expect(prefs.onboardingCompleted, isFalse);
    expect(prefs.themeMode, AppThemeMode.system);
    expect(prefs.textScale, minTextScale);
    expect(
      fresh
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name = 'transactions_fts'",
          )
          .get(),
      completion(hasLength(1)),
    );

    final RestorePaths paths = RestorePaths.inDirectory(support.path);
    for (final String path in <String>[
      paths.staged,
      '${paths.staged}-wal',
      paths.backup,
      '${paths.backup}-shm',
      paths.journal,
      p.join(support.path, 'logs'),
      p.join(temp.path, 'backups'),
    ]) {
      expect(
        FileSystemEntity.typeSync(path),
        FileSystemEntityType.notFound,
        reason: path,
      );
    }
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    expect(preferences.getKeys(), isEmpty);
  }

  test('Data Reset clears all data, settings, logs, cache and restore '
      'artifacts and creates a fresh schema database', () async {
    await seedOldWorld();
    AppDatabase? active = AppDatabase.open(liveFile);
    await active.ensureReady();
    final DeviceDataResetStore store = realStore();
    final DataResetService service = DataResetService(
      store: store,
      closeLiveDatabase: () async {
        await active?.close();
        active = null;
      },
      openFreshDatabase: () async => AppDatabase.open(liveFile),
    );

    final AppDatabase fresh = await service.reset();
    addTearDown(fresh.close);

    expect(active, isNull);
    expect(await fresh.select(fresh.accounts).get(), isEmpty);
    await expectCleanFreshWorld(fresh);
  });

  for (final _ResetStep step in _ResetStep.values) {
    test('crash after ${step.name} is recovered by resuming reset '
        'idempotently', () async {
      await seedOldWorld();
      AppDatabase? active = AppDatabase.open(liveFile);
      await active.ensureReady();
      final DeviceDataResetStore delegate = realStore();

      Future<DataResetService> serviceFor(_ResetStep? interruptAt) async {
        return DataResetService(
          store: _InterruptingStore(delegate, interruptAt),
          closeLiveDatabase: () async {
            await active?.close();
            active = null;
            if (interruptAt == _ResetStep.closeLiveDatabase) {
              throw const StorageFailure();
            }
          },
          openFreshDatabase: () async {
            final AppDatabase opened = AppDatabase.open(liveFile);
            await opened.ensureReady();
            if (interruptAt == _ResetStep.openFreshDatabase) {
              await opened.close();
              throw const StorageFailure();
            }
            return opened;
          },
        );
      }

      final DataResetService interrupted = await serviceFor(step);
      await expectLater(interrupted.reset(), throwsA(isA<StorageFailure>()));

      final bool markerStillPending = await delegate.isPending();
      expect(
        markerStillPending,
        step != _ResetStep.clearPending,
        reason: 'marker should only be removed by clearPending',
      );

      final DataResetService resumed = await serviceFor(null);
      final AppDatabase fresh = await resumed.reset();
      addTearDown(fresh.close);
      await expectCleanFreshWorld(fresh);
    });
  }

  test('failure before clearing reset_pending closes the fresh database and '
      'leaves the marker pending for retry', () async {
    await seedOldWorld();
    final DeviceDataResetStore delegate = realStore();
    int freshOpenCount = 0;
    final DataResetService service = DataResetService(
      store: _FailBeforeClearPendingStore(delegate),
      closeLiveDatabase: () async {},
      openFreshDatabase: () async {
        freshOpenCount++;
        return AppDatabase.open(liveFile);
      },
    );

    await expectLater(service.reset(), throwsA(isA<StorageFailure>()));
    expect(await delegate.isPending(), isTrue);
    expect(freshOpenCount, 1);

    final AppDatabase fresh = await DataResetService(
      store: delegate,
      closeLiveDatabase: () async {},
      openFreshDatabase: () async => AppDatabase.open(liveFile),
    ).reset();
    addTearDown(fresh.close);
    expect(freshOpenCount, 1);
    await expectCleanFreshWorld(fresh);
  });
}

class _FailBeforeClearPendingStore implements DataResetStore {
  _FailBeforeClearPendingStore(this._delegate);

  final DataResetStore _delegate;

  @override
  Future<bool> isPending() => _delegate.isPending();

  @override
  Future<void> markPending() => _delegate.markPending();

  @override
  Future<void> clearDeviceSettings() => _delegate.clearDeviceSettings();

  @override
  Future<void> deleteRestoreArtifacts() => _delegate.deleteRestoreArtifacts();

  @override
  Future<void> deleteLiveDatabase() => _delegate.deleteLiveDatabase();

  @override
  Future<void> deleteLogs() => _delegate.deleteLogs();

  @override
  Future<void> deleteBackupCache() => _delegate.deleteBackupCache();

  @override
  Future<void> clearPending() async {
    throw const StorageFailure();
  }
}
