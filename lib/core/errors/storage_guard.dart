import 'package:sqlite3/sqlite3.dart';

import 'app_failure.dart';

const int _sqliteFull = 13;
const int _sqliteCorrupt = 11;
const int _sqliteNotADatabase = 26;

/// Maps SQLite/storage exceptions to typed [StorageFailure] at repository
/// boundaries without leaking SQL or financial data.
Future<T> guardStorage<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on AppFailure {
    rethrow;
  } on SqliteException catch (error) {
    if (error.resultCode == _sqliteFull) {
      throw const StorageFailure(kind: StorageFailureKind.full);
    }
    if (error.resultCode == _sqliteCorrupt ||
        error.resultCode == _sqliteNotADatabase) {
      throw const StorageFailure(kind: StorageFailureKind.corrupt);
    }
    throw const StorageFailure();
  } on Object {
    throw const StorageFailure();
  }
}
