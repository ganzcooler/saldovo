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
import 'diagnostics_log_store.dart';

part 'diagnostics_exporter.g.dart';

/// Writes the diagnostics bundle and hands it to the system share sheet.
typedef DiagnosticsShare = Future<void> Function(List<String> paths);

abstract interface class DiagnosticsExporter {
  /// Writes a technical diagnostics bundle without financial data and opens
  /// the system share sheet for the exported file. Returns the exported path.
  Future<String> export({String? lastErrorType});
}

class FileDiagnosticsExporter implements DiagnosticsExporter {
  FileDiagnosticsExporter({
    SystemSurfaceGuard? surfaceGuard,
    this.logStore,
    this.temporaryDirectory,
    this.share,
  }) : _surfaceGuard = surfaceGuard ?? SystemSurfaceGuard();

  final SystemSurfaceGuard _surfaceGuard;
  final DiagnosticsLogStore? logStore;
  final Future<Directory> Function()? temporaryDirectory;
  final DiagnosticsShare? share;

  @override
  Future<String> export({String? lastErrorType}) async {
    try {
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      final Directory temp =
          await (temporaryDirectory ?? getTemporaryDirectory)();
      await temp.create(recursive: true);
      final DateTime now = DateTime.now().toUtc();
      final StringBuffer contents = StringBuffer()
        ..writeln(l10n.diagnosticsExportTitle)
        ..writeln('${l10n.diagnosticsExportTime}: ${now.toIso8601String()}')
        ..writeln(
          '${l10n.diagnosticsExportSchema}: '
          '${AppDatabase.currentSchemaVersion}',
        );
      if (lastErrorType != null && lastErrorType.isNotEmpty) {
        contents.writeln('${l10n.diagnosticsExportErrorType}: $lastErrorType');
      }

      final DiagnosticsLogStore logStore =
          this.logStore ?? DeviceDiagnosticsLogStore();
      final DiagnosticsLogSummary summary = await logStore.read();
      if (summary.isEmpty) {
        contents.writeln(l10n.diagnosticsExportNoLogs);
      } else {
        for (final DiagnosticsLogFile file in summary.files) {
          contents
            ..writeln('--- ${file.name} ---')
            ..writeln(file.content);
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
      await _surfaceGuard.run(() async {
        final DiagnosticsShare? share = this.share;
        if (share != null) {
          await share(<String>[exportFile.path]);
          return;
        }
        await SharePlus.instance.share(
          ShareParams(
            files: <XFile>[XFile(exportFile.path, mimeType: 'text/plain')],
            title: l10n.diagnosticsExportTitle,
          ),
        );
      });
      return exportFile.path;
    } on Exception {
      throw const StorageFailure();
    }
  }
}

@Riverpod(keepAlive: true)
DiagnosticsExporter diagnosticsExporter(Ref ref) {
  return FileDiagnosticsExporter(
    surfaceGuard: ref.watch(systemSurfaceGuardProvider),
    logStore: ref.watch(diagnosticsLogStoreProvider),
  );
}
