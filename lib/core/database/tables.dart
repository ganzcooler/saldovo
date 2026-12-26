import 'package:drift/drift.dart';

/// SQLite tables for Saldovo schema v1.
///
/// Drift rows are persistence records. Domain entities and mappers live in
/// the feature slices and never expose these classes to presentation.

@DataClassName('AccountRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX idx_accounts_iban ON accounts(iban) '
  'WHERE iban IS NOT NULL',
)
class Accounts extends Table {
  @override
  String get tableName => 'accounts';

  TextColumn get id => text()();

  TextColumn get name =>
      text().customConstraint('NOT NULL CHECK (length(trim(name)) > 0)')();

  TextColumn get nameKey =>
      text().customConstraint('NOT NULL UNIQUE CHECK (length(name_key) > 0)')();

  TextColumn get type => text().customConstraint(
    "NOT NULL CHECK (type IN ('asset','liability'))",
  )();

  TextColumn get icon => text().customConstraint(
    "NOT NULL CHECK (icon IN ('bank','savings','cash','card','loan',"
    "'wallet','piggy','safe','home','other'))",
  )();

  IntColumn get sortOrder =>
      integer().customConstraint('NOT NULL CHECK (sort_order >= 0)')();

  TextColumn get iban => text().nullable().customConstraint(
    'NULL CHECK (iban IS NULL OR ('
    'iban = upper(iban) '
    'AND length(iban) BETWEEN 15 AND 34 '
    "AND iban NOT GLOB '* *' "
    "AND iban GLOB '[A-Z][A-Z][0-9][0-9]*'))",
  )();

  TextColumn get archivedAt => text().nullable().customConstraint(
    'NULL CHECK (archived_at IS NULL OR ('
    'length(archived_at) = 24 AND archived_at GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:"
    "[0-9][0-9].[0-9][0-9][0-9]Z'))",
  )();

  @override
  Set<Column> get primaryKey => <Column>{id};
}

@DataClassName('CategoryRow')
class Categories extends Table {
  @override
  String get tableName => 'categories';

  TextColumn get id => text()();

  TextColumn get name =>
      text().customConstraint('NOT NULL CHECK (length(trim(name)) > 0)')();

  TextColumn get nameKey =>
      text().customConstraint('NOT NULL UNIQUE CHECK (length(name_key) > 0)')();

  TextColumn get icon => text().nullable()();

  TextColumn get color => text().nullable().customConstraint(
    'NULL CHECK (color IS NULL OR color GLOB '
    "'#[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]"
    "[0-9A-Fa-f]')",
  )();

  TextColumn get archivedAt => text().nullable().customConstraint(
    'NULL CHECK (archived_at IS NULL OR ('
    'length(archived_at) = 24 AND archived_at GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:"
    "[0-9][0-9].[0-9][0-9][0-9]Z'))",
  )();

  @override
  Set<Column> get primaryKey => <Column>{id};
}

@DataClassName('RecurringRuleRow')
@TableIndex.sql(
  'CREATE INDEX idx_recurring_due ON recurring_rules(next_due_date) '
  'WHERE deleted_at IS NULL AND paused = 0',
)
class RecurringRules extends Table {
  @override
  String get tableName => 'recurring_rules';

  TextColumn get id => text()();

  TextColumn get type => text().customConstraint(
    "NOT NULL CHECK (type IN ('expense','income','transfer'))",
  )();

  IntColumn get amountCents =>
      integer().customConstraint('NOT NULL CHECK (amount_cents > 0)')();

  TextColumn get accountId =>
      text().references(Accounts, #id, onDelete: KeyAction.restrict)();

  TextColumn get targetAccountId => text().nullable().references(
    Accounts,
    #id,
    onDelete: KeyAction.restrict,
  )();

  TextColumn get categoryId => text().nullable().references(
    Categories,
    #id,
    onDelete: KeyAction.restrict,
  )();

  TextColumn get title =>
      text().customConstraint('NOT NULL CHECK (length(trim(title)) > 0)')();

  TextColumn get payee => text().nullable()();

  TextColumn get note => text().nullable()();

  IntColumn get intervalMonths => integer().customConstraint(
    'NOT NULL CHECK (interval_months BETWEEN 1 AND 12)',
  )();

  TextColumn get startDate => text().customConstraint(
    'NOT NULL CHECK (length(start_date) = 10 AND start_date GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
  )();

  IntColumn get anchorMonth => integer().customConstraint(
    'NOT NULL CHECK (anchor_month BETWEEN 1 AND 12)',
  )();

  IntColumn get anchorDay => integer().customConstraint(
    'NOT NULL CHECK (anchor_day BETWEEN 1 AND 31)',
  )();

  TextColumn get endDate => text().nullable().customConstraint(
    'NULL CHECK (end_date IS NULL OR ('
    'length(end_date) = 10 AND end_date GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' "
    'AND end_date >= start_date))',
  )();

  TextColumn get nextDueDate => text().customConstraint(
    'NOT NULL CHECK (length(next_due_date) = 10 AND next_due_date GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' "
    'AND next_due_date >= start_date)',
  )();

  TextColumn get lastHandledDate => text().nullable().customConstraint(
    'NULL CHECK (last_handled_date IS NULL OR ('
    'length(last_handled_date) = 10 AND last_handled_date GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' "
    'AND next_due_date > last_handled_date))',
  )();

  BoolColumn get paused => boolean().withDefault(const Constant(false))();

  TextColumn get deletedAt => text().nullable().customConstraint(
    'NULL CHECK (deleted_at IS NULL OR ('
    'length(deleted_at) = 24 AND deleted_at GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:"
    "[0-9][0-9].[0-9][0-9][0-9]Z'))",
  )();

  @override
  Set<Column> get primaryKey => <Column>{id};

  @override
  List<String> get customConstraints => <String>[
    "CHECK (type <> 'transfer' OR (target_account_id IS NOT NULL "
        'AND target_account_id <> account_id))',
    "CHECK (type = 'transfer' OR target_account_id IS NULL)",
    "CHECK (type IN ('expense','income') OR "
        '(category_id IS NULL AND payee IS NULL))',
  ];
}

@DataClassName('ImportBatchRow')
class ImportBatches extends Table {
  @override
  String get tableName => 'import_batches';

  TextColumn get id => text()();

  TextColumn get accountId =>
      text().references(Accounts, #id, onDelete: KeyAction.restrict)();

  TextColumn get fileName => text()();

  TextColumn get fileSha256 =>
      text().customConstraint('NOT NULL CHECK (length(file_sha256) = 64)')();

  IntColumn get fileSize => integer().customConstraint(
    'NOT NULL CHECK (file_size >= 0 AND file_size <= 20971520)',
  )();

  TextColumn get importedAt => text().customConstraint(
    'NOT NULL CHECK (length(imported_at) = 24 AND imported_at GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:"
    "[0-9][0-9].[0-9][0-9][0-9]Z')",
  )();

  TextColumn get status => text().customConstraint(
    "NOT NULL CHECK (status IN ('committed','undone','failed'))",
  )();

  TextColumn get mappingSnapshot => text()();

  IntColumn get rowsTotal =>
      integer().customConstraint('NOT NULL CHECK (rows_total >= 0)')();

  IntColumn get rowsImported =>
      integer().customConstraint('NOT NULL CHECK (rows_imported >= 0)')();

  IntColumn get rowsDuplicate =>
      integer().customConstraint('NOT NULL CHECK (rows_duplicate >= 0)')();

  IntColumn get rowsSkipped =>
      integer().customConstraint('NOT NULL CHECK (rows_skipped >= 0)')();

  IntColumn get rowsWarning =>
      integer().customConstraint('NOT NULL CHECK (rows_warning >= 0)')();

  IntColumn get rowsError =>
      integer().customConstraint('NOT NULL CHECK (rows_error >= 0)')();

  TextColumn get dateMin => text().nullable().customConstraint(
    'NULL CHECK (date_min IS NULL OR ('
    'length(date_min) = 10 AND date_min GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'))",
  )();

  TextColumn get dateMax => text().nullable().customConstraint(
    'NULL CHECK (date_max IS NULL OR ('
    'length(date_max) = 10 AND date_max GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'))",
  )();

  IntColumn get sumExpenseCents => integer().customConstraint(
    'NOT NULL DEFAULT 0 CHECK (sum_expense_cents >= 0)',
  )();

  IntColumn get sumIncomeCents => integer().customConstraint(
    'NOT NULL DEFAULT 0 CHECK (sum_income_cents >= 0)',
  )();

  TextColumn get undoneAt => text().nullable().customConstraint(
    'NULL CHECK (undone_at IS NULL OR ('
    'length(undone_at) = 24 AND undone_at GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:"
    "[0-9][0-9].[0-9][0-9][0-9]Z'))",
  )();

  @override
  Set<Column> get primaryKey => <Column>{id};

  @override
  List<String> get customConstraints => <String>[
    "CHECK ((status = 'undone') = (undone_at IS NOT NULL))",
  ];
}

@DataClassName('ImportProblemRow')
@TableIndex(
  name: 'idx_import_problems_batch',
  columns: {#importBatchId, #rowNumber},
)
class ImportProblems extends Table {
  @override
  String get tableName => 'import_problems';

  TextColumn get id => text()();

  TextColumn get importBatchId =>
      text().references(ImportBatches, #id, onDelete: KeyAction.cascade)();

  IntColumn get rowNumber => integer().nullable().customConstraint(
    'NULL CHECK (row_number IS NULL OR row_number > 0)',
  )();

  TextColumn get severity => text().customConstraint(
    "NOT NULL CHECK (severity IN ('error','warning','duplicate','skipped'))",
  )();

  TextColumn get code => text()();

  TextColumn get message => text()();

  TextColumn get rawExcerpt => text().nullable()();

  @override
  Set<Column> get primaryKey => <Column>{id};
}

@DataClassName('ImportMappingTemplateRow')
class ImportMappingTemplates extends Table {
  @override
  String get tableName => 'import_mapping_templates';

  TextColumn get id => text()();

  TextColumn get headerSignature =>
      text().customConstraint('NOT NULL UNIQUE')();

  TextColumn get mappingSnapshot => text()();

  TextColumn get fallbackCategoryId => text().nullable().references(
    Categories,
    #id,
    onDelete: KeyAction.restrict,
  )();

  @override
  Set<Column> get primaryKey => <Column>{id};
}

@DataClassName('TransactionRow')
@TableIndex.sql(
  'CREATE INDEX idx_tx_occurred ON transactions(occurred_at DESC, id DESC) '
  'WHERE deleted_at IS NULL',
)
@TableIndex.sql(
  'CREATE INDEX idx_tx_account_running ON transactions('
  'account_id, occurred_at, id, type, amount_cents) '
  'WHERE deleted_at IS NULL',
)
@TableIndex.sql(
  'CREATE INDEX idx_tx_target_running ON transactions('
  'target_account_id, occurred_at, id, type, amount_cents) '
  'WHERE deleted_at IS NULL AND target_account_id IS NOT NULL',
)
@TableIndex.sql(
  'CREATE INDEX idx_tx_category_occurred ON transactions('
  'category_id, occurred_at DESC, id DESC) '
  'WHERE deleted_at IS NULL AND category_id IS NOT NULL',
)
@TableIndex.sql(
  'CREATE INDEX idx_tx_type_occurred ON transactions('
  'type, occurred_at DESC, id DESC) WHERE deleted_at IS NULL',
)
@TableIndex.sql(
  'CREATE UNIQUE INDEX idx_tx_recurring_occurrence ON transactions('
  'recurring_rule_id, occurrence_date) WHERE recurring_rule_id IS NOT NULL',
)
@TableIndex.sql(
  'CREATE UNIQUE INDEX idx_tx_import_dedupe ON transactions('
  'account_id, import_hash, import_occurrence) '
  'WHERE deleted_at IS NULL AND import_hash IS NOT NULL',
)
@TableIndex.sql(
  'CREATE INDEX idx_tx_import_batch ON transactions(import_batch_id) '
  'WHERE deleted_at IS NULL AND import_batch_id IS NOT NULL',
)
class Transactions extends Table {
  @override
  String get tableName => 'transactions';

  IntColumn get rowId => integer().customConstraint('NOT NULL')();

  @override
  Set<Column> get primaryKey => <Column>{rowId};

  TextColumn get id => text().customConstraint('NOT NULL UNIQUE')();

  TextColumn get type => text().customConstraint(
    "NOT NULL CHECK (type IN ('expense','income','transfer','adjustment'))",
  )();

  IntColumn get amountCents => integer().customConstraint(
    'NOT NULL CHECK ((type = \'adjustment\' AND amount_cents <> 0) '
    "OR (type <> 'adjustment' AND amount_cents > 0))",
  )();

  TextColumn get occurredAt => text().customConstraint(
    'NOT NULL CHECK (length(occurred_at) = 16 AND occurred_at GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T"
    "[0-9][0-9]:[0-9][0-9]')",
  )();

  TextColumn get accountId =>
      text().references(Accounts, #id, onDelete: KeyAction.restrict)();

  TextColumn get targetAccountId => text().nullable().references(
    Accounts,
    #id,
    onDelete: KeyAction.restrict,
  )();

  TextColumn get categoryId => text().nullable().references(
    Categories,
    #id,
    onDelete: KeyAction.restrict,
  )();

  TextColumn get title =>
      text().customConstraint('NOT NULL CHECK (length(trim(title)) > 0)')();

  TextColumn get payee => text().nullable()();

  TextColumn get note => text().nullable()();

  TextColumn get importBatchId => text().nullable().references(
    ImportBatches,
    #id,
    onDelete: KeyAction.restrict,
  )();

  TextColumn get importHash => text().nullable()();

  IntColumn get importOccurrence => integer().nullable()();

  TextColumn get recurringRuleId => text().nullable().references(
    RecurringRules,
    #id,
    onDelete: KeyAction.restrict,
  )();

  TextColumn get occurrenceDate => text().nullable().customConstraint(
    'NULL CHECK (occurrence_date IS NULL OR ('
    'length(occurrence_date) = 10 AND occurrence_date GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'))",
  )();

  TextColumn get deletedAt => text().nullable().customConstraint(
    'NULL CHECK (deleted_at IS NULL OR ('
    'length(deleted_at) = 24 AND deleted_at GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:"
    "[0-9][0-9].[0-9][0-9][0-9]Z'))",
  )();

  @override
  List<String> get customConstraints => <String>[
    "CHECK (type <> 'transfer' OR (target_account_id IS NOT NULL "
        'AND target_account_id <> account_id))',
    "CHECK (type = 'transfer' OR target_account_id IS NULL)",
    "CHECK (type IN ('expense','income') OR "
        '(category_id IS NULL AND payee IS NULL))',
    "CHECK (type <> 'adjustment' OR deleted_at IS NULL)",
    'CHECK ((import_batch_id IS NULL AND import_hash IS NULL '
        'AND import_occurrence IS NULL) OR (import_batch_id IS NOT NULL '
        'AND import_hash IS NOT NULL AND length(import_hash) = 64 '
        'AND import_occurrence IS NOT NULL AND import_occurrence >= 0 '
        "AND type IN ('expense','income')))",
    'CHECK ((recurring_rule_id IS NULL AND occurrence_date IS NULL) '
        'OR (recurring_rule_id IS NOT NULL AND occurrence_date IS NOT NULL '
        "AND type IN ('expense','income','transfer')))",
  ];
}

@DataClassName('BudgetRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX idx_budget_category_month '
  'ON budgets(category_id, effective_month) WHERE deleted_at IS NULL',
)
class Budgets extends Table {
  @override
  String get tableName => 'budgets';

  TextColumn get id => text()();

  TextColumn get categoryId =>
      text().references(Categories, #id, onDelete: KeyAction.restrict)();

  IntColumn get amountCents =>
      integer().customConstraint('NOT NULL CHECK (amount_cents > 0)')();

  TextColumn get effectiveMonth => text().customConstraint(
    'NOT NULL CHECK (length(effective_month) = 7 AND effective_month GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]')",
  )();

  TextColumn get deletedAt => text().nullable().customConstraint(
    'NULL CHECK (deleted_at IS NULL OR ('
    'length(deleted_at) = 24 AND deleted_at GLOB '
    "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:"
    "[0-9][0-9].[0-9][0-9][0-9]Z'))",
  )();

  @override
  Set<Column> get primaryKey => <Column>{id};
}

@DataClassName('UserPreferencesRow')
class UserPreferencesTable extends Table {
  @override
  String get tableName => 'user_preferences';

  IntColumn get id => integer().customConstraint('NOT NULL CHECK (id = 1)')();

  TextColumn get themeMode => text().customConstraint(
    "NOT NULL DEFAULT 'system' "
    "CHECK (theme_mode IN ('system','light','dark'))",
  )();

  RealColumn get textScale => real().customConstraint(
    'NOT NULL DEFAULT 1.0 CHECK (text_scale IN (1.0, 1.12, 1.24))',
  )();

  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => <Column>{id};
}
