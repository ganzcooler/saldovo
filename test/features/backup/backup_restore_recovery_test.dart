import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/backup/data/drift_restore_journal_recovery.dart';
import 'package:saldovo/features/backup/data/restore_file_system.dart';
import 'package:saldovo/features/backup/domain/backup_restore_models.dart';
import 'package:saldovo/features/backup/domain/restore_journal.dart';

import '../../helpers/database_fixture.dart';

Future<void> _createValidDb(String path, String accountName) async {
  final AppDatabase db = AppDatabase.open(File(path));
  await db.ensureReady();
  await DbFixture(
    db,
  ).addAccount(id: '01900000-0000-7000-8000-000000000001', name: accountName);
  await db.close();
}

Future<List<String>> _accountNames(String path) async {
  final AppDatabase db = AppDatabase.open(File(path));
  try {
    await db.ensureReady();
    return (await db.select(db.accounts).get())
        .map((AccountRow row) => row.name)
        .toList();
  } finally {
    await db.close();
  }
}

class _FailingRollbackFileSystem extends RestoreFileSystem {
  _FailingRollbackFileSystem({required super.supportDirectory});

  bool failBackupRename = false;

  @override
  Future<void> rename(String from, String to) async {
    if (failBackupRename && from.endsWith('saldovo.pre-restore.sqlite')) {
      throw const FileSystemException('rollback rename failed');
    }
    return super.rename(from, to);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('saldovo-recovery-');
  });

  tearDown(() async {
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  RestoreFileSystem fs() =>
      RestoreFileSystem(supportDirectory: () async => temp);

  Future<RestorePaths> writeJournal(
    RestoreFileSystem fileSystem,
    RestoreJournalState state,
  ) async {
    final RestorePaths paths = await fileSystem.paths();
    await fileSystem.writeJournal(
      paths.journal,
      RestoreJournal(
        state: state,
        livePath: paths.live,
        stagedPath: paths.staged,
        backupPath: paths.backup,
        startedAt: DateTime.utc(2026, 12, 25, 10),
      ),
    );
    return paths;
  }

  test('no journal is a no-op', () async {
    final DriftRestoreJournalRecovery recovery = DriftRestoreJournalRecovery(
      fileSystem: fs(),
    );
    await recovery.recoverIfNeeded();
    expect(File(p.join(temp.path, 'restore.journal')).existsSync(), isFalse);
  });

  test(
    'prepared removes staging and journal but keeps the live database',
    () async {
      final RestoreFileSystem fileSystem = fs();
      final RestorePaths paths = await writeJournal(
        fileSystem,
        RestoreJournalState.prepared,
      );
      await _createValidDb(paths.live, 'Alt');
      File(paths.staged).writeAsStringSync('staging');
      File('${paths.staged}-wal').writeAsStringSync('wal');
      final DriftRestoreJournalRecovery recovery = DriftRestoreJournalRecovery(
        fileSystem: fileSystem,
      );
      await recovery.recoverIfNeeded();
      expect(File(paths.journal).existsSync(), isFalse);
      expect(File(paths.staged).existsSync(), isFalse);
      expect(File('${paths.staged}-wal').existsSync(), isFalse);
      expect(await _accountNames(paths.live), <String>['Alt']);
    },
  );

  test(
    'swapping with live missing and staging present completes swap',
    () async {
      final RestoreFileSystem fileSystem = fs();
      final RestorePaths paths = await writeJournal(
        fileSystem,
        RestoreJournalState.swapping,
      );
      await _createValidDb(paths.staged, 'Neu');
      await _createValidDb(paths.backup, 'Alt');
      final DriftRestoreJournalRecovery recovery = DriftRestoreJournalRecovery(
        fileSystem: fileSystem,
      );
      await recovery.recoverIfNeeded();
      expect(File(paths.journal).existsSync(), isFalse);
      expect(File(paths.staged).existsSync(), isFalse);
      expect(File(paths.backup).existsSync(), isFalse);
      expect(await _accountNames(paths.live), <String>['Neu']);
    },
  );

  test('swapping with both live and staging keeps verified live and discards staging', () async {
    final RestoreFileSystem fileSystem = fs();
    final RestorePaths paths = await writeJournal(
      fileSystem,
      RestoreJournalState.swapping,
    );
    await _createValidDb(paths.live, 'Alt');
    await _createValidDb(paths.staged, 'Neu');
    final DriftRestoreJournalRecovery recovery = DriftRestoreJournalRecovery(
      fileSystem: fileSystem,
    );
    await recovery.recoverIfNeeded();
    expect(File(paths.journal).existsSync(), isFalse);
    expect(File(paths.staged).existsSync(), isFalse);
    expect(await _accountNames(paths.live), <String>['Alt']);
  });

  test(
    'swapping with new live already in place verifies and removes backup',
    () async {
      final RestoreFileSystem fileSystem = fs();
      final RestorePaths paths = await writeJournal(
        fileSystem,
        RestoreJournalState.swapping,
      );
      await _createValidDb(paths.live, 'Neu');
      await _createValidDb(paths.backup, 'Alt');
      final DriftRestoreJournalRecovery recovery = DriftRestoreJournalRecovery(
        fileSystem: fileSystem,
      );
      await recovery.recoverIfNeeded();
      expect(File(paths.journal).existsSync(), isFalse);
      expect(File(paths.backup).existsSync(), isFalse);
      expect(await _accountNames(paths.live), <String>['Neu']);
    },
  );

  test(
    'swapping with missing live and staging plus valid backup rolls back',
    () async {
      final RestoreFileSystem fileSystem = fs();
      final RestorePaths paths = await writeJournal(
        fileSystem,
        RestoreJournalState.swapping,
      );
      await _createValidDb(paths.backup, 'Alt');
      final DriftRestoreJournalRecovery recovery = DriftRestoreJournalRecovery(
        fileSystem: fileSystem,
      );
      await recovery.recoverIfNeeded();
      expect(File(paths.journal).existsSync(), isFalse);
      expect(File(paths.backup).existsSync(), isFalse);
      expect(await _accountNames(paths.live), <String>['Alt']);
    },
  );

  test('swapping with corrupt staging rolls back to the backup', () async {
    final RestoreFileSystem fileSystem = fs();
    final RestorePaths paths = await writeJournal(
      fileSystem,
      RestoreJournalState.swapping,
    );
    File(paths.staged).writeAsStringSync('not a sqlite database');
    await _createValidDb(paths.backup, 'Alt');
    final DriftRestoreJournalRecovery recovery = DriftRestoreJournalRecovery(
      fileSystem: fileSystem,
    );
    await recovery.recoverIfNeeded();
    expect(File(paths.journal).existsSync(), isFalse);
    expect(await _accountNames(paths.live), <String>['Alt']);
  });

  test('verifying with valid live finishes and deletes backup', () async {
    final RestoreFileSystem fileSystem = fs();
    final RestorePaths paths = await writeJournal(
      fileSystem,
      RestoreJournalState.verifying,
    );
    await _createValidDb(paths.live, 'Neu');
    await _createValidDb(paths.backup, 'Alt');
    final DriftRestoreJournalRecovery recovery = DriftRestoreJournalRecovery(
      fileSystem: fileSystem,
    );
    await recovery.recoverIfNeeded();
    expect(File(paths.journal).existsSync(), isFalse);
    expect(File(paths.backup).existsSync(), isFalse);
    expect(await _accountNames(paths.live), <String>['Neu']);
  });

  test('verifying with corrupt live rolls back to backup', () async {
    final RestoreFileSystem fileSystem = fs();
    final RestorePaths paths = await writeJournal(
      fileSystem,
      RestoreJournalState.verifying,
    );
    File(paths.live).writeAsStringSync('corrupt');
    await _createValidDb(paths.backup, 'Alt');
    final DriftRestoreJournalRecovery recovery = DriftRestoreJournalRecovery(
      fileSystem: fileSystem,
    );
    await recovery.recoverIfNeeded();
    expect(File(paths.journal).existsSync(), isFalse);
    expect(await _accountNames(paths.live), <String>['Alt']);
  });

  test('done removes journal and temporary restore files', () async {
    final RestoreFileSystem fileSystem = fs();
    final RestorePaths paths = await writeJournal(
      fileSystem,
      RestoreJournalState.done,
    );
    await _createValidDb(paths.live, 'Neu');
    await _createValidDb(paths.backup, 'Alt');
    File(paths.staged).writeAsStringSync('staging');
    final DriftRestoreJournalRecovery recovery = DriftRestoreJournalRecovery(
      fileSystem: fileSystem,
    );
    await recovery.recoverIfNeeded();
    expect(File(paths.journal).existsSync(), isFalse);
    expect(File(paths.backup).existsSync(), isFalse);
    expect(File(paths.staged).existsSync(), isFalse);
    expect(await _accountNames(paths.live), <String>['Neu']);
  });

  test(
    'rollback failure throws RestoreRecoveryFailure and keeps the journal',
    () async {
      final _FailingRollbackFileSystem fileSystem = _FailingRollbackFileSystem(
        supportDirectory: () async => temp,
      )..failBackupRename = true;
      final RestorePaths paths = await writeJournal(
        fileSystem,
        RestoreJournalState.verifying,
      );
      File(paths.live).writeAsStringSync('corrupt');
      await _createValidDb(paths.backup, 'Alt');
      final DriftRestoreJournalRecovery recovery = DriftRestoreJournalRecovery(
        fileSystem: fileSystem,
      );
      await expectLater(
        recovery.recoverIfNeeded(),
        throwsA(isA<RestoreRecoveryFailure>()),
      );
      expect(File(paths.journal).existsSync(), isTrue);
      expect(File(paths.backup).existsSync(), isTrue);

      // Retrying after the transient failure completes the rollback.
      fileSystem.failBackupRename = false;
      await recovery.recoverIfNeeded();
      expect(File(paths.journal).existsSync(), isFalse);
      expect(await _accountNames(paths.live), <String>['Alt']);
    },
  );

  test('journal encodes only state, paths and timestamp', () {
    final RestoreJournal journal = RestoreJournal(
      state: RestoreJournalState.swapping,
      livePath: '/support/saldovo.sqlite',
      stagedPath: '/support/saldovo.restore.sqlite',
      backupPath: '/support/saldovo.pre-restore.sqlite',
      startedAt: DateTime.utc(2026, 12, 25, 10, 15),
    );
    final String encoded = journal.encode();
    final Map<String, Object?> json =
        jsonDecode(encoded) as Map<String, Object?>;
    expect(json.keys, <String>[
      'state',
      'livePath',
      'stagedPath',
      'backupPath',
      'startedAt',
    ]);
    expect(encoded, isNot(contains('passphrase')));
    expect(encoded, isNot(contains('key')));
    final RestoreJournal decoded = RestoreJournal.decode(encoded);
    expect(decoded.state, RestoreJournalState.swapping);
    expect(decoded.livePath, journal.livePath);
    expect(decoded.startedAt, journal.startedAt);
  });

  test('corrupt journal blocks recovery instead of being ignored', () async {
    final RestoreFileSystem fileSystem = fs();
    final RestorePaths paths = await fileSystem.paths();
    File(paths.journal).writeAsStringSync('not-json');
    final DriftRestoreJournalRecovery recovery = DriftRestoreJournalRecovery(
      fileSystem: fileSystem,
    );
    await expectLater(
      recovery.recoverIfNeeded(),
      throwsA(isA<RestoreRecoveryFailure>()),
    );
    expect(File(paths.journal).existsSync(), isTrue);
  });
}
