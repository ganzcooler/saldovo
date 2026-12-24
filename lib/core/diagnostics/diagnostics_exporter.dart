import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../errors/app_failure.dart';

part 'diagnostics_exporter.g.dart';

abstract interface class DiagnosticsExporter {
  /// Writes a technical diagnostics bundle without financial data and returns
  /// the exported file path.
  Future<String> export({Object? lastError});
}

class FileDiagnosticsExporter implements DiagnosticsExporter {
  @override
  Future<String> export({Object? lastError}) async {
    try {
      final Directory temp = await getTemporaryDirectory();
      final Directory support = await getApplicationSupportDirectory();
      await temp.create(recursive: true);
      final DateTime now = DateTime.now().toUtc();
      final StringBuffer contents = StringBuffer()
        ..writeln('Saldovo Diagnose')
        ..writeln('Zeit: ${now.toIso8601String()}')
        ..writeln('Schema: 1');
      if (lastError != null) {
        contents.writeln('Fehlertyp: ${lastError.runtimeType}');
      }

      final Directory logsDirectory = Directory(p.join(support.path, 'logs'));
      List<File> logFiles = const <File>[];
      if (await logsDirectory.exists()) {
        logFiles = await logsDirectory
            .list()
            .where((FileSystemEntity entity) => entity is File)
            .cast<File>()
            .toList();
        logFiles.sort((File a, File b) => a.path.compareTo(b.path));
      }
      if (logFiles.isEmpty) {
        contents.writeln('Keine Logdateien vorhanden.');
      } else {
        for (final File file in logFiles) {
          contents
            ..writeln('--- ${p.basename(file.path)} ---')
            ..writeln(await file.readAsString());
        }
      }

      final String stamp =
          '${now.year.toString().padLeft(4, '0')}'
          '${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}-'
          '${now.hour.toString().padLeft(2, '0')}'
          '${now.minute.toString().padLeft(2, '0')}'
          '${now.second.toString().padLeft(2, '0')}';
      final File exportFile = File(
        p.join(temp.path, 'saldovo-diagnostics-$stamp.txt'),
      );
      await exportFile.writeAsString(contents.toString(), flush: true);
      return exportFile.path;
    } on Object {
      throw const StorageFailure();
    }
  }
}

@Riverpod(keepAlive: true)
DiagnosticsExporter diagnosticsExporter(Ref ref) {
  return FileDiagnosticsExporter();
}
