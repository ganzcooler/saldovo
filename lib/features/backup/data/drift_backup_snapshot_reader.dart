import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/backup_snapshot.dart';
import '../domain/backup_snapshot_reader.dart';

class _BackupTableSpec {
  const _BackupTableSpec({
    required this.payloadKey,
    required this.table,
    required this.columns,
    required this.orderBy,
    this.booleanColumns = const <String>{},
  });

  final String payloadKey;
  final String table;
  final List<String> columns;
  final String orderBy;
  final Set<String> booleanColumns;
}

const List<_BackupTableSpec> _exportTables = <_BackupTableSpec>[
  _BackupTableSpec(
    payloadKey: BackupPayloadKeys.accounts,
    table: 'accounts',
    columns: <String>[
      'id',
      'name',
      'name_key',
      'type',
      'icon',
      'sort_order',
      'iban',
      'archived_at',
    ],
    orderBy: 'sort_order, id',
  ),
  _BackupTableSpec(
    payloadKey: BackupPayloadKeys.categories,
    table: 'categories',
    columns: <String>['id', 'name', 'name_key', 'icon', 'color', 'archived_at'],
    orderBy: 'name_key, id',
  ),
  _BackupTableSpec(
    payloadKey: BackupPayloadKeys.transactions,
    table: 'transactions',
    columns: <String>[
      'id',
      'type',
      'amount_cents',
      'occurred_at',
      'account_id',
      'target_account_id',
      'category_id',
      'title',
      'payee',
      'note',
      'import_batch_id',
      'import_hash',
      'import_occurrence',
      'recurring_rule_id',
      'occurrence_date',
      'deleted_at',
    ],
    // Internal row_id is deliberately not exported; ordering still uses it for
    // a stable, cheap snapshot of large ledgers.
    orderBy: 'row_id',
  ),
  _BackupTableSpec(
    payloadKey: BackupPayloadKeys.budgets,
    table: 'budgets',
    columns: <String>[
      'id',
      'category_id',
      'amount_cents',
      'effective_month',
      'deleted_at',
    ],
    orderBy: 'category_id, effective_month, id',
  ),
  _BackupTableSpec(
    payloadKey: BackupPayloadKeys.recurringRules,
    table: 'recurring_rules',
    columns: <String>[
      'id',
      'type',
      'amount_cents',
      'account_id',
      'target_account_id',
      'category_id',
      'title',
      'payee',
      'note',
      'interval_months',
      'start_date',
      'anchor_month',
      'anchor_day',
      'end_date',
      'next_due_date',
      'last_handled_date',
      'paused',
      'deleted_at',
    ],
    orderBy: 'id',
    booleanColumns: <String>{'paused'},
  ),
  _BackupTableSpec(
    payloadKey: BackupPayloadKeys.importBatches,
    table: 'import_batches',
    columns: <String>[
      'id',
      'account_id',
      'file_name',
      'file_sha256',
      'file_size',
      'imported_at',
      'status',
      'mapping_snapshot',
      'rows_total',
      'rows_imported',
      'rows_duplicate',
      'rows_skipped',
      'rows_warning',
      'rows_error',
      'date_min',
      'date_max',
      'sum_expense_cents',
      'sum_income_cents',
      'undone_at',
    ],
    orderBy: 'imported_at, id',
  ),
  _BackupTableSpec(
    payloadKey: BackupPayloadKeys.importProblems,
    table: 'import_problems',
    columns: <String>[
      'id',
      'import_batch_id',
      'row_number',
      'severity',
      'code',
      'message',
      'raw_excerpt',
    ],
    orderBy: 'import_batch_id, row_number, id',
  ),
  _BackupTableSpec(
    payloadKey: BackupPayloadKeys.importMappingTemplates,
    table: 'import_mapping_templates',
    columns: <String>[
      'id',
      'header_signature',
      'mapping_snapshot',
      'fallback_category_id',
    ],
    orderBy: 'header_signature, id',
  ),
  _BackupTableSpec(
    payloadKey: BackupPayloadKeys.userPreferences,
    table: 'user_preferences',
    columns: <String>['id', 'theme_mode', 'text_scale', 'onboarding_completed'],
    orderBy: 'id',
    booleanColumns: <String>{'onboarding_completed'},
  ),
];

/// Reads the logical backup tables directly, preserving soft deletes, archived
/// rows, budget versions, mapping snapshots and paused/deleted rules.
class DriftBackupSnapshotReader implements BackupSnapshotReader {
  DriftBackupSnapshotReader(this._db);

  final AppDatabase _db;

  @override
  Future<BackupSnapshot> readSnapshot() async {
    final Map<String, List<Map<String, Object?>>> tables =
        <String, List<Map<String, Object?>>>{};
    for (final _BackupTableSpec spec in _exportTables) {
      final String columns = spec.columns.join(', ');
      final List<QueryRow> rows = await _db
          .customSelect(
            'SELECT $columns FROM ${spec.table} ORDER BY ${spec.orderBy}',
          )
          .get();
      tables[spec.payloadKey] = <Map<String, Object?>>[
        for (final QueryRow row in rows) _rowToMap(row, spec),
      ];
    }
    return BackupSnapshot(tables: tables);
  }

  Map<String, Object?> _rowToMap(QueryRow row, _BackupTableSpec spec) {
    final Map<String, dynamic> raw = row.data;
    return <String, Object?>{
      for (final String column in spec.columns)
        column: spec.booleanColumns.contains(column)
            ? _asBool(raw[column])
            : raw[column],
    };
  }

  bool _asBool(Object? value) {
    if (value is bool) {
      return value;
    }
    if (value is int) {
      return value != 0;
    }
    return false;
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
    } on Object {
      return 0;
    }
  }
}
