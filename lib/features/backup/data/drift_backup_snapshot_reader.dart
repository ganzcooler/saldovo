import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/backup_payload_schema.dart';
import '../domain/backup_snapshot.dart';
import '../domain/backup_snapshot_reader.dart';

/// Reads the logical backup tables directly, preserving soft deletes, archived
/// rows, budget versions, mapping snapshots and paused/deleted rules.
class DriftBackupSnapshotReader implements BackupSnapshotReader {
  DriftBackupSnapshotReader(this._db);

  final AppDatabase _db;

  @override
  Future<BackupSnapshot> readSnapshot() async {
    final Map<String, List<Map<String, Object?>>> tables =
        <String, List<Map<String, Object?>>>{};
    for (final BackupTableSpec spec in backupPayloadTableSpecs) {
      final String columns = spec.columnNames.join(', ');
      final List<QueryRow> rows = await _db
          .customSelect(
            'SELECT $columns FROM ${spec.tableName} ORDER BY ${spec.orderBy}',
          )
          .get();
      tables[spec.payloadKey] = <Map<String, Object?>>[
        for (final QueryRow row in rows)
          <String, Object?>{
            for (final BackupColumnSpec column in spec.columns)
              column.name: switch (column.kind) {
                BackupColumnKind.boolean =>
                  row.data[column.name] is bool
                      ? row.data[column.name]
                      : (row.data[column.name] as int? ?? 0) != 0,
                _ => row.data[column.name],
              },
          },
      ];
    }
    return BackupSnapshot(tables: tables);
  }

  @override
  Future<int> estimatedDatabaseBytes() async {
    try {
      final QueryRow pageCountRow = await _db
          .customSelect('PRAGMA page_count')
          .getSingle();
      final QueryRow pageSizeRow = await _db
          .customSelect('PRAGMA page_size')
          .getSingle();
      final Object? pageCount = pageCountRow.data.values.firstOrNull;
      final Object? pageSize = pageSizeRow.data.values.firstOrNull;
      if (pageCount is int && pageSize is int) {
        return pageCount * pageSize;
      }
      return 0;
    } on Exception {
      return 0;
    }
  }
}
