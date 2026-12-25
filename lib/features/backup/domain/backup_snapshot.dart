import 'backup_format.dart';

/// Logical payload keys, in the fixed order used by the backup format.
const List<String> backupPayloadTableKeys = <String>[
  'accounts',
  'categories',
  'transactions',
  'budgets',
  'recurringRules',
  'importBatches',
  'importProblems',
  'importMappingTemplates',
  'userPreferences',
];

/// Counts shown to the user on restore confirmation.
const List<String> backupUserCountKeys = <String>[
  'accounts',
  'categories',
  'transactions',
  'budgets',
  'recurringRules',
  'importBatches',
];

/// Logical snapshot of all exportable tables, including soft deletes.
class BackupSnapshot {
  BackupSnapshot({required Map<String, List<Map<String, Object?>>> tables})
    : tables = Map<String, List<Map<String, Object?>>>.unmodifiable(
        <String, List<Map<String, Object?>>>{
          for (final String key in backupPayloadTableKeys)
            key: List<Map<String, Object?>>.unmodifiable(
              (tables[key] ?? const <Map<String, Object?>>[]).map(
                (Map<String, Object?> row) =>
                    Map<String, Object?>.unmodifiable(row),
              ),
            ),
        },
      );

  final Map<String, List<Map<String, Object?>>> tables;

  Map<String, int> get counts => <String, int>{
    for (final String key in backupPayloadTableKeys) key: tables[key]!.length,
  };
}

Map<String, Object?> buildBackupPayload({
  required BackupMetadata metadata,
  required BackupSnapshot snapshot,
}) {
  metadata.validateForExport();
  return <String, Object?>{
    'format': BackupFormat.payloadFormat,
    'formatVersion': BackupFormat.formatVersion,
    'schemaVersion': metadata.schemaVersion,
    'exportedAt': metadata.exportedAt.toUtc().toIso8601String(),
    'app': <String, Object?>{
      'version': metadata.appVersion,
      'buildNumber': metadata.buildNumber,
    },
    'counts': <String, Object?>{
      for (final MapEntry<String, int> entry in snapshot.counts.entries)
        entry.key: entry.value,
    },
    'data': <String, Object?>{
      for (final String key in backupPayloadTableKeys)
        key: <Object?>[
          for (final Map<String, Object?> row in snapshot.tables[key]!)
            Map<String, Object?>.from(row),
        ],
    },
  };
}
