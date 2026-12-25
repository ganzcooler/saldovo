import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saldovo/features/data_reset/data/device_data_reset_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory support;
  late Directory temp;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    support = await Directory.systemTemp.createTemp('saldovo-reset-support-');
    temp = await Directory.systemTemp.createTemp('saldovo-reset-temp-');
  });

  tearDown(() async {
    for (final Directory dir in <Directory>[support, temp]) {
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    }
  });

  DeviceDataResetStore createStore() {
    return DeviceDataResetStore(
      supportDirectory: () async => support,
      temporaryDirectory: () async => temp,
    );
  }

  test('marks and clears the device-local reset marker', () async {
    final DeviceDataResetStore store = createStore();
    expect(await store.isPending(), isFalse);

    await store.markPending();
    expect(await store.isPending(), isTrue);

    await store.clearPending();
    expect(await store.isPending(), isFalse);
  });

  test('clearDeviceSettings removes every key except reset_pending', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'app_lock_enabled': true,
      'app_lock_timeout_seconds': 300,
      'biometric_enabled': true,
      'last_backup_at': '2026-12-20T10:00:00.000Z',
      'custom_key': 'value',
    });
    final DeviceDataResetStore store = createStore();
    await store.markPending();

    await store.clearDeviceSettings();

    final SharedPreferences preferences = await SharedPreferences.getInstance();
    expect(preferences.getKeys(), <String>{'reset_pending'});
    expect(preferences.getBool('reset_pending'), isTrue);
  });

  test('deletes restore journal, staging and pre-restore artifacts with '
      'sidecars but keeps the live database', () async {
    final Map<String, String> files = <String, String>{
      'saldovo.sqlite': 'live',
      'saldovo.sqlite-wal': 'live-wal',
      'saldovo.restore.sqlite': 'staged',
      'saldovo.restore.sqlite-wal': 'staged-wal',
      'saldovo.restore.sqlite-shm': 'staged-shm',
      'saldovo.pre-restore.sqlite': 'backup',
      'saldovo.pre-restore.sqlite-wal': 'backup-wal',
      'restore.journal': '{}',
    };
    for (final MapEntry<String, String> entry in files.entries) {
      File(p.join(support.path, entry.key)).writeAsStringSync(entry.value);
    }
    final DeviceDataResetStore store = createStore();

    await store.deleteRestoreArtifacts();

    expect(File(p.join(support.path, 'saldovo.sqlite')).existsSync(), isTrue);
    expect(
      File(p.join(support.path, 'saldovo.sqlite-wal')).existsSync(),
      isTrue,
    );
    for (final String name in <String>[
      'saldovo.restore.sqlite',
      'saldovo.restore.sqlite-wal',
      'saldovo.restore.sqlite-shm',
      'saldovo.pre-restore.sqlite',
      'saldovo.pre-restore.sqlite-wal',
      'restore.journal',
    ]) {
      expect(
        File(p.join(support.path, name)).existsSync(),
        isFalse,
        reason: name,
      );
    }
  });

  test('deletes live database and all SQLite sidecars', () async {
    for (final String name in <String>[
      'saldovo.sqlite',
      'saldovo.sqlite-wal',
      'saldovo.sqlite-shm',
    ]) {
      File(p.join(support.path, name)).writeAsStringSync('x');
    }
    final DeviceDataResetStore store = createStore();

    await store.deleteLiveDatabase();

    expect(support.listSync().whereType<File>(), isEmpty);
  });

  test('deletes diagnostic logs and temporary diagnostic exports', () async {
    final Directory logs = Directory(p.join(support.path, 'logs'))
      ..createSync(recursive: true);
    File(p.join(logs.path, 'saldovo-0.log')).writeAsStringSync('log');
    File(p.join(logs.path, 'nested.tmp')).writeAsStringSync('tmp');
    File(p.join(temp.path, 'saldovo-diagnostics-20261225-101500.txt'))
        .writeAsStringSync('export');
    File(p.join(temp.path, 'unrelated.txt')).writeAsStringSync('keep');
    final DeviceDataResetStore store = createStore();

    await store.deleteLogs();

    expect(logs.existsSync(), isFalse);
    expect(
      File(p.join(temp.path, 'saldovo-diagnostics-20261225-101500.txt'))
          .existsSync(),
      isFalse,
    );
    expect(File(p.join(temp.path, 'unrelated.txt')).existsSync(), isTrue);
  });

  test('deletes cached backups and shared backup cache directories', () async {
    final Directory backups = Directory(p.join(temp.path, 'backups'))
      ..createSync(recursive: true);
    File(p.join(backups.path, 'backup.saldovo')).writeAsStringSync('x');
    final Directory share = Directory(p.join(temp.path, 'share_plus'))
      ..createSync(recursive: true);
    File(p.join(share.path, 'shared.saldovo')).writeAsStringSync('x');
    File(p.join(temp.path, 'other.txt')).writeAsStringSync('keep');
    final DeviceDataResetStore store = createStore();

    await store.deleteBackupCache();

    expect(backups.existsSync(), isFalse);
    expect(share.existsSync(), isFalse);
    expect(File(p.join(temp.path, 'other.txt')).existsSync(), isTrue);
  });

  test('all delete operations are idempotent when paths are missing', () async {
    final DeviceDataResetStore store = createStore();

    await store.deleteRestoreArtifacts();
    await store.deleteLiveDatabase();
    await store.deleteLogs();
    await store.deleteBackupCache();
    await store.clearDeviceSettings();
    await store.clearPending();
  });
}
