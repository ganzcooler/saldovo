import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saldovo/features/backup/data/device_backup_temp_store.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/backup/data/platform_backup_file_actions.dart';
import 'package:saldovo/features/backup/data/shared_preferences_backup_status_repository.dart';
import 'package:saldovo/features/backup/domain/backup_file_actions.dart';
import 'package:saldovo/features/backup/domain/backup_format.dart';
import 'package:saldovo/features/backup/domain/backup_storage_preflight.dart';

class _FakeSaver implements BackupFileSaver {
  Uri? nextUri;
  Object? error;
  String? fileName;
  Uint8List? bytes;

  @override
  Future<Uri?> save({
    required String path,
    required String fileName,
    required Uint8List bytes,
    required String title,
  }) async {
    this.fileName = fileName;
    this.bytes = bytes;
    if (error != null) {
      throw error!;
    }
    return nextUri;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'temp store writes only to cache backups and cleans stale files',
    () async {
      final Directory temp = await Directory.systemTemp.createTemp(
        'saldovo_backup_temp',
      );
      addTearDown(() => temp.delete(recursive: true));
      final DeviceBackupTempStore store = DeviceBackupTempStore(
        temporaryDirectory: () async => temp,
      );
      final String fileName = BackupFormat.backupFileName(
        DateTime.utc(2026, 12, 25, 10, 15),
      );
      final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
      final prepared = await store.write(fileName, bytes);
      expect(
        prepared.path,
        '${temp.path}${Platform.pathSeparator}backups'
        '${Platform.pathSeparator}$fileName',
      );
      expect(prepared.fileName, fileName);
      expect(File(prepared.path).readAsBytesSync(), bytes);

      // Stale files in backups/ and share_plus/ are removed; unrelated temp
      // files stay untouched.
      final Directory backupsTemp = Directory(
        '${temp.path}${Platform.pathSeparator}backups',
      );
      File('${backupsTemp.path}${Platform.pathSeparator}old.saldovo')
          .writeAsStringSync('old');
      final Directory shareTemp = Directory(
        '${temp.path}${Platform.pathSeparator}share_plus',
      )..createSync();
      File('${shareTemp.path}${Platform.pathSeparator}shared.saldovo')
          .writeAsStringSync('shared');
      final File unrelated = File(
        '${temp.path}${Platform.pathSeparator}unrelated.txt',
      )..writeAsStringSync('keep');

      await store.cleanupStale();
      expect(File(prepared.path).existsSync(), isFalse);
      expect(
        File('${backupsTemp.path}${Platform.pathSeparator}old.saldovo')
            .existsSync(),
        isFalse,
      );
      expect(
        File('${shareTemp.path}${Platform.pathSeparator}shared.saldovo')
            .existsSync(),
        isFalse,
      );
      expect(unrelated.existsSync(), isTrue);

      final prepared2 = await store.write(fileName, bytes);
      await store.delete(prepared2.path);
      expect(File(prepared2.path).existsSync(), isFalse);
      // Deleting a missing file is harmless.
      await store.delete(prepared2.path);

      // A write failure removes the target path immediately, not only on the
      // next app start.
      final Directory blockedTarget = Directory(prepared2.path)
        ..createSync(recursive: true);
      expect(blockedTarget.existsSync(), isTrue);
      await expectLater(
        store.write(fileName, bytes),
        throwsA(isA<StorageFailure>()),
      );
      expect(blockedTarget.existsSync(), isFalse);
    },
  );

  test(
    'backup status persists UTC last_backup_at outside the database',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      const SharedPreferencesBackupStatusRepository repository =
          SharedPreferencesBackupStatusRepository();
      expect(await repository.readLastBackupAt(), isNull);

      final DateTime value = DateTime.utc(2026, 12, 25, 10, 15, 30);
      await repository.writeLastBackupAt(value);
      expect(await repository.readLastBackupAt(), value);
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      expect(
        preferences.getString(
          SharedPreferencesBackupStatusRepository.lastBackupAtKey,
        ),
        '2026-12-25T10:15:30.000Z',
      );

      SharedPreferences.setMockInitialValues(<String, Object>{
        SharedPreferencesBackupStatusRepository.lastBackupAtKey: 'not-a-date',
      });
      expect(await repository.readLastBackupAt(), isNull);
    },
  );

  test('storage estimate is conservative and has a minimum', () {
    expect(estimateBackupRequiredBytes(0), 16 * 1024 * 1024);
    expect(estimateBackupRequiredBytes(-5), 16 * 1024 * 1024);
    expect(
      estimateBackupRequiredBytes(10 * 1024 * 1024),
      greaterThan(10 * 1024 * 1024),
    );
    expect(
      estimateBackupRequiredBytes(20 * 1024 * 1024),
      greaterThan(estimateBackupRequiredBytes(10 * 1024 * 1024)),
    );
  });

  test(
    'platform file actions share via octet-stream and map results',
    () async {
      final List<ShareParams> params = <ShareParams>[];
      final _FakeSaver saver = _FakeSaver();
      ShareResultStatus status = ShareResultStatus.success;
      final PlatformBackupFileActions actions = PlatformBackupFileActions(
        shareInvoker: (ShareParams value) async {
          params.add(value);
          return ShareResult('raw', status);
        },
        saver: saver,
      );

      final outcome = await actions.share(
        path: '/cache/backups/saldovo-backup-20261225-101500.saldovo',
        fileName: 'saldovo-backup-20261225-101500.saldovo',
        title: 'Saldovo Backup',
      );
      expect(outcome, BackupFileOutcome.success);
      expect(params, hasLength(1));
      expect(params.single.files, hasLength(1));
      final XFile file = params.single.files!.single;
      expect(
        file.path,
        '/cache/backups/saldovo-backup-20261225-101500.saldovo',
      );
      expect(file.mimeType, BackupFormat.mimeType);
      expect(file.mimeType, 'application/octet-stream');
      expect(file.name, 'saldovo-backup-20261225-101500.saldovo');
      expect(params.single.title, 'Saldovo Backup');

      status = ShareResultStatus.dismissed;
      expect(
        await actions.share(path: '/x', fileName: 'x.saldovo', title: 't'),
        BackupFileOutcome.cancelled,
      );
      status = ShareResultStatus.unavailable;
      expect(
        await actions.share(path: '/x', fileName: 'x.saldovo', title: 't'),
        BackupFileOutcome.unavailable,
      );

      final Uint8List bytes = Uint8List.fromList(<int>[9, 8]);
      saver.nextUri = null;
      expect(
        await actions.saveToFile(
          path: '/cache/x',
          fileName: 'x.saldovo',
          bytes: bytes,
          title: 't',
        ),
        BackupFileOutcome.cancelled,
      );
      expect(saver.fileName, 'x.saldovo');
      expect(saver.bytes, bytes);
      saver.nextUri = Uri.parse('content://downloads/x.saldovo');
      expect(
        await actions.saveToFile(
          path: '/cache/x',
          fileName: 'x.saldovo',
          bytes: bytes,
          title: 't',
        ),
        BackupFileOutcome.success,
      );
    },
  );
}
