import 'package:drift/drift.dart' show CouldNotRollBackException;
import 'package:sqlite3/sqlite3.dart';

import 'app_failure.dart';

const int _sqliteFull = 13;
const int _sqliteCorrupt = 11;
const int _sqliteNotADatabase = 26;

StorageFailure _mapSqliteException(SqliteException error) {
  if (error.resultCode == _sqliteFull) {
    return const StorageFailure(kind: StorageFailureKind.full);
  }
  if (error.resultCode == _sqliteCorrupt ||
      error.resultCode == _sqliteNotADatabase) {
    return const StorageFailure(kind: StorageFailureKind.corrupt);
  }
  return const StorageFailure();
}

/// Maps SQLite/storage exceptions to typed [StorageFailure] at repository
/// boundaries without leaking SQL or financial data.
Future<T> guardStorage<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on AppFailure {
    rethrow;
  } on SqliteException catch (error) {
    throw _mapSqliteException(error);
  } on CouldNotRollBackException catch (error) {
    // SQLite may already have rolled back the transaction on its own (e.g.
    // SQLITE_FULL), making drift's ROLLBACK fail and wrap the real cause.
    if (error.cause is SqliteException) {
      throw _mapSqliteException(error.cause as SqliteException);
    }
    if (error.cause is AppFailure) {
      throw error.cause as AppFailure;
    }
    throw const StorageFailure();
  } on Exception {
    throw const StorageFailure();
  }
}
