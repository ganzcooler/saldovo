import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'migrations/schema_migrations.dart';
import 'search_schema.dart';
import 'tables.dart';

export 'tables.dart';

part 'app_database.g.dart';

/// SQLite PRAGMAs applied to every connection in `beforeOpen`.
///
/// `journal_mode = WAL` is persistent; the others are per connection. There is
/// deliberately no `mmap_size` setting.
abstract final class DatabasePragmas {
  static const String journalMode = 'WAL';
  static const String synchronous = 'FULL';
  static const int busyTimeoutMs = 5000;
  static const int cacheSize = -8000;

  static const List<String> statements = <String>[
    'PRAGMA foreign_keys = ON',
    'PRAGMA busy_timeout = $busyTimeoutMs',
    'PRAGMA cache_size = $cacheSize',
    'PRAGMA temp_store = MEMORY',
    'PRAGMA journal_mode = $journalMode',
    'PRAGMA synchronous = $synchronous',
  ];
}

/// Logical tables that are part of a backup snapshot.
///
/// FTS data, the search view and triggers are derived and deliberately absent.
abstract final class LogicalBackupTables {
  static const List<String> names = <String>[
    'accounts',
    'categories',
    'transactions',
    'budgets',
    'recurring_rules',
    'import_batches',
    'import_problems',
    'import_mapping_templates',
    'user_preferences',
  ];
}

@DriftDatabase(
  tables: <Type>[
    Accounts,
    Categories,
    RecurringRules,
    ImportBatches,
    ImportProblems,
    ImportMappingTemplates,
    Transactions,
    Budgets,
    UserPreferencesTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e, {this.createSearchSchema = true});

  /// Whether fresh creation also installs the derived FTS search schema.
  ///
  /// Restore staging databases are created with only the core schema and get
  /// the search schema after all payload rows have been imported.
  final bool createSearchSchema;

  /// Opens the production database in a single writer background isolate.
  ///
  /// No read pool is used in v1: all reads and writes go through the same
  /// background isolate.
  factory AppDatabase.open(File file) {
    return AppDatabase(NativeDatabase.createInBackground(file, readPool: 0));
  }

  /// Opens an empty restore staging database with only the core schema.
  factory AppDatabase.openRestoreStaging(File file) {
    return AppDatabase(
      NativeDatabase.createInBackground(file, readPool: 0),
      createSearchSchema: false,
    );
  }

  /// Current drift schema version; released migrations start at 1.
  static const int currentSchemaVersion = 1;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        if (createSearchSchema) {
          for (final String statement in SearchSchema.createStatements) {
            await customStatement(statement);
          }
        }
      },
      onUpgrade: (Migrator m, int from, int to) {
        // Released migrations are never edited and there is no destructive
        // fallback. Steps come from the checked-in schema history.
        return stepByStep()(m, from, to);
      },
      beforeOpen: (OpeningDetails details) async {
        for (final String statement in DatabasePragmas.statements) {
          await customStatement(statement);
        }
        if (details.wasCreated || details.hadUpgrade) {
          await customStatement('PRAGMA optimize');
        }
      },
    );
  }

  /// Forces opening/migrations to finish before the shell is shown.
  Future<void> ensureReady() async {
    await customSelect('SELECT 1').getSingle();
  }

  Future<void> rebuildFts() async {
    await customStatement(
      "INSERT INTO ${SearchSchema.ftsTableName}(transactions_fts) VALUES('rebuild')",
    );
  }

  Future<void> checkFtsIntegrity() async {
    await customStatement(
      "INSERT INTO ${SearchSchema.ftsTableName}(transactions_fts) VALUES('integrity-check')",
    );
  }

  Future<void> optimize() async {
    await customStatement('PRAGMA optimize');
  }

  /// Returns `PRAGMA foreign_key_check` rows; empty means healthy.
  Future<List<QueryRow>> foreignKeyViolations() {
    return customSelect('PRAGMA foreign_key_check').get();
  }

  Future<void> recreateSearchSchema() async {
    for (final String statement in SearchSchema.dropStatements) {
      await customStatement(statement);
    }
    await installSearchSchema();
  }

  Future<void> installSearchSchema() async {
    for (final String statement in SearchSchema.createStatements) {
      await customStatement(statement);
    }
    await rebuildFts();
  }
}
