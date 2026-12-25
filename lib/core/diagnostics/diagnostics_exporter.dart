import 'dart:io';
import 'dart:ui' show Locale;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';

import '../database/app_database.dart';
import '../errors/app_failure.dart';
import '../l10n/gen/app_localizations.dart';
import '../lifecycle/system_surface_guard.dart';
import '../storage/app_storage_paths.dart';

part 'diagnostics_exporter.g.dart';

abstract interface class DiagnosticsExporter {
  /// Writes a technical diagnostics bundle without financial data and opens
  /// the system share sheet for the exported file. Returns the exported path.
  Future<String> export({Object? lastError});
}

class FileDiagnosticsExporter implements DiagnosticsExporter {
  FileDiagnosticsExporter({SystemSurfaceGuard? surfaceGuard})
    : _surfaceGuard = surfaceGuard ?? SystemSurfaceGuard();

  final SystemSurfaceGuard _surfaceGuard;

  @override
  Future<String> export({Object? lastError}) async {
    try {
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      final Directory temp = await getTemporaryDirectory();
      final Directory support = await getApplicationSupportDirectory();
      await temp.create(recursive: true);
      final DateTime now = DateTime.now().toUtc();
      final StringBuffer contents = StringBuffer()
        ..writeln(l10n.diagnosticsExportTitle)
        ..writeln('${l10n.diagnosticsExportTime}: ${now.toIso8601String()}')
        ..writeln(
          '${l10n.diagnosticsExportSchema}: '
          '${AppDatabase.currentSchemaVersion}',
        );
      if (lastError != null) {
        contents.writeln(
          '${l10n.diagnosticsExportErrorType}: ${lastError.runtimeType}',
        );
      }

      final Directory logsDirectory = Directory(
        p.join(support.path, AppStoragePaths.logsDirectoryName),
      );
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
        contents.writeln(l10n.diagnosticsExportNoLogs);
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
        p.join(
          temp.path,
          '${AppStoragePaths.diagnosticsExportPrefix}$stamp.txt',
        ),
      );
      await exportFile.writeAsString(contents.toString(), flush: true);
      await _surfaceGuard.run(
        () => SharePlus.instance.share(
          ShareParams(
            files: <XFile>[XFile(exportFile.path, mimeType: 'text/plain')],
            title: l10n.diagnosticsExportTitle,
          ),
        ),
      );
      return exportFile.path;
    } on Object {
      throw const StorageFailure();
    }
  }
}

@Riverpod(keepAlive: true)
DiagnosticsExporter diagnosticsExporter(Ref ref) {
  return FileDiagnosticsExporter(
    surfaceGuard: ref.watch(systemSurfaceGuardProvider),
  );
}
