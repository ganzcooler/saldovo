import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:saldovo/core/diagnostics/diagnostics_exporter.dart';
import 'package:saldovo/core/diagnostics/diagnostics_log_store.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/logging/log_sinks.dart';

void main() {
  test('reads real rotating log files, counts entries and finds last error '
      'type', () async {
    final Directory support = await Directory.systemTemp.createTemp(
      'saldovo_diag_store',
    );
    addTearDown(() => support.delete(recursive: true));
    final Directory logsDirectory = Directory(p.join(support.path, 'logs'));
    final RotatingFileLogSink sink = RotatingFileLogSink(
      directory: logsDirectory,
    );
    sink.write(
      LogRecord(
        Level.WARNING,
        'backup.export_failed',
        'saldovo.backup',
        const StorageFailure(),
      ),
    );
    sink.write(LogRecord(Level.INFO, 'ignored.info', 'saldovo.test'));

    final DeviceDiagnosticsLogStore store = DeviceDiagnosticsLogStore(
      supportDirectory: () async => support,
    );
    final DiagnosticsLogSummary summary = await store.read();

    expect(summary.entryCount, 2);
    expect(summary.files, hasLength(1));
    expect(summary.files.single.name, endsWith('.log'));
    expect(summary.lastErrorType, 'StorageFailure');
    expect(summary.isEmpty, isFalse);

    await store.deleteAll();
    expect(await logsDirectory.exists(), isFalse);
    final DiagnosticsLogSummary afterDelete = await store.read();
    expect(afterDelete.entryCount, 0);
    expect(afterDelete.isEmpty, isTrue);
  });

  test(
    'counts stacktrace continuation lines as part of one log entry',
    () async {
      final Directory support = await Directory.systemTemp.createTemp(
        'saldovo_diag_stacktrace',
      );
      addTearDown(() => support.delete(recursive: true));
      final Directory logsDirectory = Directory(p.join(support.path, 'logs'))
        ..createSync(recursive: true);
      File(p.join(logsDirectory.path, 'saldovo-0.log')).writeAsStringSync(
        '2026-12-25T10:00:00.000Z [SEVERE] saldovo.test boom '
        'error=StorageFailure\n'
        '#0      main (file:///tmp/app.dart:1:1)\n'
        '#1      run (file:///tmp/app.dart:2:1)\n',
      );
      final DiagnosticsLogSummary summary = await DeviceDiagnosticsLogStore(
        supportDirectory: () async => support,
      ).read();
      expect(summary.entryCount, 1);
      expect(summary.lastErrorType, 'StorageFailure');
    },
  );

  test(
    'delete failure restores the log files and throws StorageFailure',
    () async {
      final Directory support = await Directory.systemTemp.createTemp(
        'saldovo_diag_delete_fail',
      );
      addTearDown(() => support.delete(recursive: true));
      final Directory logsDirectory = Directory(p.join(support.path, 'logs'));
      logsDirectory.createSync(recursive: true);
      final File log = File(p.join(logsDirectory.path, 'saldovo-0.log'))
        ..writeAsStringSync(
          '2026-12-25T10:00:00.000Z [SEVERE] saldovo.test boom\n',
        );
      final DeviceDiagnosticsLogStore store = DeviceDiagnosticsLogStore(
        supportDirectory: () async => support,
        deleteDirectory: (Directory directory) async {
          throw const FileSystemException('cannot delete');
        },
      );

      await expectLater(store.deleteAll(), throwsA(isA<StorageFailure>()));
      expect(log.existsSync(), isTrue);
      expect(log.readAsStringSync(), contains('boom'));
    },
  );

  test(
    'mid-delete failure restores every deleted file and its content',
    () async {
      final Directory support = await Directory.systemTemp.createTemp(
        'saldovo_diag_delete_mid_fail',
      );
      addTearDown(() => support.delete(recursive: true));
      final Directory logsDirectory = Directory(p.join(support.path, 'logs'))
        ..createSync(recursive: true);
      final File first = File(p.join(logsDirectory.path, 'saldovo-0.log'))
        ..writeAsStringSync(
          '2026-12-25T10:00:00.000Z [SEVERE] saldovo.test first '
          'error=StorageFailure\n',
        );
      final File second = File(p.join(logsDirectory.path, 'saldovo-1.log'))
        ..writeAsStringSync(
          '2026-12-25T10:01:00.000Z [SEVERE] saldovo.test second\n',
        );
      var deleteCalls = 0;
      final DeviceDiagnosticsLogStore store = DeviceDiagnosticsLogStore(
        supportDirectory: () async => support,
        deleteDirectory: (Directory directory) async {
          deleteCalls++;
          final List<File> files =
              directory.listSync().whereType<File>().toList()
                ..sort((File a, File b) => a.path.compareTo(b.path));
          // Simulate partial deletion before the filesystem fails.
          files.first.deleteSync();
          throw const FileSystemException('mid-delete failure');
        },
      );

      await expectLater(store.deleteAll(), throwsA(isA<StorageFailure>()));
      expect(deleteCalls, 1);
      expect(first.existsSync(), isTrue);
      expect(second.existsSync(), isTrue);
      expect(first.readAsStringSync(), contains('first'));
      expect(second.readAsStringSync(), contains('second'));
      final DiagnosticsLogSummary summary = await store.read();
      expect(summary.entryCount, 2);
      expect(summary.isEmpty, isFalse);
      expect(summary.files, hasLength(2));
      expect(summary.lastErrorType, 'StorageFailure');
      expect(
        support.listSync().map((FileSystemEntity e) => p.basename(e.path)),
        containsAll(<String>['logs']),
      );
    },
  );

  test(
    'whitespace-only log files count as empty in store and export',
    () async {
      final Directory temp = await Directory.systemTemp.createTemp(
        'saldovo_diag_ws_export_temp',
      );
      final Directory support = await Directory.systemTemp.createTemp(
        'saldovo_diag_ws_export_support',
      );
      addTearDown(() async {
        await temp.delete(recursive: true);
        await support.delete(recursive: true);
      });
      final Directory logsDirectory = Directory(p.join(support.path, 'logs'))
        ..createSync(recursive: true);
      File(p.join(logsDirectory.path, 'saldovo-0.log'))
          .writeAsStringSync('   \n\t\n  ');

      final DeviceDiagnosticsLogStore store = DeviceDiagnosticsLogStore(
        supportDirectory: () async => support,
      );
      final DiagnosticsLogSummary summary = await store.read();
      expect(summary.entryCount, 0);
      expect(summary.files, isEmpty);
      expect(summary.isEmpty, isTrue);

      final FileDiagnosticsExporter exporter = FileDiagnosticsExporter(
        logStore: store,
        temporaryDirectory: () async => temp,
        share: (List<String> paths) async {},
      );
      final String path = await exporter.export();
      final String contents = File(path).readAsStringSync();
      expect(contents, contains('Keine Logdateien vorhanden.'));
    },
  );

  test(
    'exports a technical bundle using the log store and injected share',
    () async {
      final Directory temp = await Directory.systemTemp.createTemp(
        'saldovo_diag_export_temp',
      );
      final Directory support = await Directory.systemTemp.createTemp(
        'saldovo_diag_export_support',
      );
      addTearDown(() async {
        await temp.delete(recursive: true);
        await support.delete(recursive: true);
      });
      final Directory logsDirectory = Directory(p.join(support.path, 'logs'))
        ..createSync(recursive: true);
      File(p.join(logsDirectory.path, 'saldovo-0.log')).writeAsStringSync(
        '2026-12-25T10:00:00.000Z [SEVERE] saldovo.test failed '
        'error=StorageFailure\n',
      );
      String? sharedPath;
      final FileDiagnosticsExporter exporter = FileDiagnosticsExporter(
        logStore: DeviceDiagnosticsLogStore(
          supportDirectory: () async => support,
        ),
        temporaryDirectory: () async => temp,
        share: (List<String> paths) async {
          sharedPath = paths.single;
        },
      );

      final String path = await exporter.export(
        lastErrorType: 'StorageFailure',
      );

      expect(path, sharedPath);
      final String contents = File(path).readAsStringSync();
      expect(contents, contains('Saldovo Diagnose'));
      expect(contents, contains('Schema: 1'));
      expect(contents, contains('Fehlertyp: StorageFailure'));
      expect(contents, contains('saldovo-0.log'));
      expect(contents, contains('error=StorageFailure'));
    },
  );

  test('empty export notes that no log files exist', () async {
    final Directory temp = await Directory.systemTemp.createTemp(
      'saldovo_diag_export_empty_temp',
    );
    final Directory support = await Directory.systemTemp.createTemp(
      'saldovo_diag_export_empty_support',
    );
    addTearDown(() async {
      await temp.delete(recursive: true);
      await support.delete(recursive: true);
    });
    final FileDiagnosticsExporter exporter = FileDiagnosticsExporter(
      logStore: DeviceDiagnosticsLogStore(
        supportDirectory: () async => support,
      ),
      temporaryDirectory: () async => temp,
      share: (List<String> paths) async {},
    );
    final String path = await exporter.export();
    final String contents = File(path).readAsStringSync();
    expect(contents, contains('Keine Logdateien vorhanden.'));
  });
}
