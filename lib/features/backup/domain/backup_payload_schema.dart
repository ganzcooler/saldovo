/// Column kinds used to validate logical backup payload rows.
enum BackupColumnKind { text, integer, real, boolean, uuid }

class BackupColumnSpec {
  const BackupColumnSpec(
    this.name, {
    this.kind = BackupColumnKind.text,
    this.nullable = false,
    this.references,
  });

  final String name;
  final BackupColumnKind kind;
  final bool nullable;

  /// Logical payload key of the referenced table, if this is a foreign key.
  final String? references;
}

class BackupTableSpec {
  const BackupTableSpec({
    required this.payloadKey,
    required this.tableName,
    required this.columns,
    required this.orderBy,
  });

  final String payloadKey;
  final String tableName;
  final List<BackupColumnSpec> columns;
  final String orderBy;

  List<String> get columnNames => <String>[
    for (final BackupColumnSpec column in columns) column.name,
  ];

  BackupColumnSpec? column(String name) {
    for (final BackupColumnSpec column in columns) {
      if (column.name == name) {
        return column;
      }
    }
    return null;
  }
}

/// Logical payload tables, their database names and column contracts.
///
/// Shared by the export snapshot reader, restore validator and staging import
/// so exported fields and restored fields cannot drift apart.
const List<BackupTableSpec> backupPayloadTableSpecs = <BackupTableSpec>[
  BackupTableSpec(
    payloadKey: 'accounts',
    tableName: 'accounts',
    orderBy: 'sort_order, id',
    columns: <BackupColumnSpec>[
      BackupColumnSpec('id', kind: BackupColumnKind.uuid),
      BackupColumnSpec('name'),
      BackupColumnSpec('name_key'),
      BackupColumnSpec('type'),
      BackupColumnSpec('icon'),
      BackupColumnSpec('sort_order', kind: BackupColumnKind.integer),
      BackupColumnSpec('iban', nullable: true),
      BackupColumnSpec('archived_at', nullable: true),
    ],
  ),
  BackupTableSpec(
    payloadKey: 'categories',
    tableName: 'categories',
    orderBy: 'name_key, id',
    columns: <BackupColumnSpec>[
      BackupColumnSpec('id', kind: BackupColumnKind.uuid),
      BackupColumnSpec('name'),
      BackupColumnSpec('name_key'),
      BackupColumnSpec('icon', nullable: true),
      BackupColumnSpec('color', nullable: true),
      BackupColumnSpec('archived_at', nullable: true),
    ],
  ),
  BackupTableSpec(
    payloadKey: 'transactions',
    tableName: 'transactions',
    orderBy: 'row_id',
    columns: <BackupColumnSpec>[
      BackupColumnSpec('id', kind: BackupColumnKind.uuid),
      BackupColumnSpec('type'),
      BackupColumnSpec('amount_cents', kind: BackupColumnKind.integer),
      BackupColumnSpec('occurred_at'),
      BackupColumnSpec(
        'account_id',
        kind: BackupColumnKind.uuid,
        references: 'accounts',
      ),
      BackupColumnSpec(
        'target_account_id',
        kind: BackupColumnKind.uuid,
        nullable: true,
        references: 'accounts',
      ),
      BackupColumnSpec(
        'category_id',
        kind: BackupColumnKind.uuid,
        nullable: true,
        references: 'categories',
      ),
      BackupColumnSpec('title'),
      BackupColumnSpec('payee', nullable: true),
      BackupColumnSpec('note', nullable: true),
      BackupColumnSpec(
        'import_batch_id',
        kind: BackupColumnKind.uuid,
        nullable: true,
        references: 'importBatches',
      ),
      BackupColumnSpec('import_hash', nullable: true),
      BackupColumnSpec(
        'import_occurrence',
        kind: BackupColumnKind.integer,
        nullable: true,
      ),
      BackupColumnSpec(
        'recurring_rule_id',
        kind: BackupColumnKind.uuid,
        nullable: true,
        references: 'recurringRules',
      ),
      BackupColumnSpec('occurrence_date', nullable: true),
      BackupColumnSpec('deleted_at', nullable: true),
    ],
  ),
  BackupTableSpec(
    payloadKey: 'budgets',
    tableName: 'budgets',
    orderBy: 'category_id, effective_month, id',
    columns: <BackupColumnSpec>[
      BackupColumnSpec('id', kind: BackupColumnKind.uuid),
      BackupColumnSpec(
        'category_id',
        kind: BackupColumnKind.uuid,
        references: 'categories',
      ),
      BackupColumnSpec('amount_cents', kind: BackupColumnKind.integer),
      BackupColumnSpec('effective_month'),
      BackupColumnSpec('deleted_at', nullable: true),
    ],
  ),
  BackupTableSpec(
    payloadKey: 'recurringRules',
    tableName: 'recurring_rules',
    orderBy: 'id',
    columns: <BackupColumnSpec>[
      BackupColumnSpec('id', kind: BackupColumnKind.uuid),
      BackupColumnSpec('type'),
      BackupColumnSpec('amount_cents', kind: BackupColumnKind.integer),
      BackupColumnSpec(
        'account_id',
        kind: BackupColumnKind.uuid,
        references: 'accounts',
      ),
      BackupColumnSpec(
        'target_account_id',
        kind: BackupColumnKind.uuid,
        nullable: true,
        references: 'accounts',
      ),
      BackupColumnSpec(
        'category_id',
        kind: BackupColumnKind.uuid,
        nullable: true,
        references: 'categories',
      ),
      BackupColumnSpec('title'),
      BackupColumnSpec('payee', nullable: true),
      BackupColumnSpec('note', nullable: true),
      BackupColumnSpec('interval_months', kind: BackupColumnKind.integer),
      BackupColumnSpec('start_date'),
      BackupColumnSpec('anchor_month', kind: BackupColumnKind.integer),
      BackupColumnSpec('anchor_day', kind: BackupColumnKind.integer),
      BackupColumnSpec('end_date', nullable: true),
      BackupColumnSpec('next_due_date'),
      BackupColumnSpec('last_handled_date', nullable: true),
      BackupColumnSpec('paused', kind: BackupColumnKind.boolean),
      BackupColumnSpec('deleted_at', nullable: true),
    ],
  ),
  BackupTableSpec(
    payloadKey: 'importBatches',
    tableName: 'import_batches',
    orderBy: 'imported_at, id',
    columns: <BackupColumnSpec>[
      BackupColumnSpec('id', kind: BackupColumnKind.uuid),
      BackupColumnSpec(
        'account_id',
        kind: BackupColumnKind.uuid,
        references: 'accounts',
      ),
      BackupColumnSpec('file_name'),
      BackupColumnSpec('file_sha256'),
      BackupColumnSpec('file_size', kind: BackupColumnKind.integer),
      BackupColumnSpec('imported_at'),
      BackupColumnSpec('status'),
      BackupColumnSpec('mapping_snapshot'),
      BackupColumnSpec('rows_total', kind: BackupColumnKind.integer),
      BackupColumnSpec('rows_imported', kind: BackupColumnKind.integer),
      BackupColumnSpec('rows_duplicate', kind: BackupColumnKind.integer),
      BackupColumnSpec('rows_skipped', kind: BackupColumnKind.integer),
      BackupColumnSpec('rows_warning', kind: BackupColumnKind.integer),
      BackupColumnSpec('rows_error', kind: BackupColumnKind.integer),
      BackupColumnSpec('date_min', nullable: true),
      BackupColumnSpec('date_max', nullable: true),
      BackupColumnSpec('sum_expense_cents', kind: BackupColumnKind.integer),
      BackupColumnSpec('sum_income_cents', kind: BackupColumnKind.integer),
      BackupColumnSpec('undone_at', nullable: true),
    ],
  ),
  BackupTableSpec(
    payloadKey: 'importProblems',
    tableName: 'import_problems',
    orderBy: 'import_batch_id, row_number, id',
    columns: <BackupColumnSpec>[
      BackupColumnSpec('id', kind: BackupColumnKind.uuid),
      BackupColumnSpec(
        'import_batch_id',
        kind: BackupColumnKind.uuid,
        references: 'importBatches',
      ),
      BackupColumnSpec(
        'row_number',
        kind: BackupColumnKind.integer,
        nullable: true,
      ),
      BackupColumnSpec('severity'),
      BackupColumnSpec('code'),
      BackupColumnSpec('message'),
      BackupColumnSpec('raw_excerpt', nullable: true),
    ],
  ),
  BackupTableSpec(
    payloadKey: 'importMappingTemplates',
    tableName: 'import_mapping_templates',
    orderBy: 'header_signature, id',
    columns: <BackupColumnSpec>[
      BackupColumnSpec('id', kind: BackupColumnKind.uuid),
      BackupColumnSpec('header_signature'),
      BackupColumnSpec('mapping_snapshot'),
      BackupColumnSpec(
        'fallback_category_id',
        kind: BackupColumnKind.uuid,
        nullable: true,
        references: 'categories',
      ),
    ],
  ),
  BackupTableSpec(
    payloadKey: 'userPreferences',
    tableName: 'user_preferences',
    orderBy: 'id',
    columns: <BackupColumnSpec>[
      BackupColumnSpec('id', kind: BackupColumnKind.integer),
      BackupColumnSpec('theme_mode'),
      BackupColumnSpec('text_scale', kind: BackupColumnKind.real),
      BackupColumnSpec('onboarding_completed', kind: BackupColumnKind.boolean),
    ],
  ),
];

final Map<String, BackupTableSpec> backupPayloadSpecsByKey =
    <String, BackupTableSpec>{
      for (final BackupTableSpec spec in backupPayloadTableSpecs)
        spec.payloadKey: spec,
    };

/// Order used to import the staging database under foreign-key enforcement.
const List<String> backupRestoreImportOrder = <String>[
  'accounts',
  'categories',
  'recurringRules',
  'importBatches',
  'importMappingTemplates',
  'transactions',
  'importProblems',
  'budgets',
  'userPreferences',
];

/// Table needs for the restore confirmation counts.
const List<String> backupRestoreCountKeys = <String>[
  'accounts',
  'categories',
  'transactions',
  'budgets',
  'recurringRules',
  'importBatches',
];

/// Whether the restore destination already has user-visible data.
const List<String> backupExistingDataProbeTables = <String>[
  'accounts',
  'categories',
  'transactions',
  'budgets',
  'recurring_rules',
  'import_batches',
  'import_problems',
  'import_mapping_templates',
];
