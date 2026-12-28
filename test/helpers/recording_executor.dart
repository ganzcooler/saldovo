import 'package:drift/backends.dart';
import 'package:saldovo/core/database/app_database.dart';

/// Delegating [QueryExecutor] that records custom statements (such as
/// `PRAGMA optimize`) and counts SELECT statements for N+1 assertions.
class RecordingQueryExecutor implements QueryExecutor {
  RecordingQueryExecutor(this._inner);

  final QueryExecutor _inner;
  final List<String> customStatements = <String>[];
  int selectCount = 0;
  int transactionCount = 0;

  int get optimizeCount => customStatements
      .where((String sql) => sql.trim().toUpperCase() == 'PRAGMA OPTIMIZE')
      .length;

  @override
  SqlDialect get dialect => _inner.dialect;

  @override
  Future<bool> ensureOpen(QueryExecutorUser user) => _inner.ensureOpen(user);

  @override
  Future<List<Map<String, Object?>>> runSelect(
    String statement,
    List<Object?> args,
  ) {
    selectCount++;
    return _inner.runSelect(statement, args);
  }

  @override
  Future<int> runInsert(String statement, List<Object?> args) =>
      _inner.runInsert(statement, args);

  @override
  Future<int> runUpdate(String statement, List<Object?> args) =>
      _inner.runUpdate(statement, args);

  @override
  Future<int> runDelete(String statement, List<Object?> args) =>
      _inner.runDelete(statement, args);

  @override
  Future<void> runCustom(String statement, [List<Object?>? args]) {
    customStatements.add(statement);
    return _inner.runCustom(statement, args);
  }

  @override
  Future<void> runBatched(BatchedStatements statements) =>
      _inner.runBatched(statements);

  @override
  TransactionExecutor beginTransaction() {
    transactionCount++;
    return _inner.beginTransaction();
  }

  @override
  QueryExecutor beginExclusive() => _inner.beginExclusive();

  @override
  Future<void> close() => _inner.close();
}

/// [AppDatabase] subclass that records every [customStatement] call (including
/// `PRAGMA optimize` from `beforeOpen`, import commits and restore checks).
class RecordingAppDatabase extends AppDatabase {
  RecordingAppDatabase(super.e, {super.createSearchSchema});

  final List<String> customStatements = <String>[];

  int get optimizeCount => customStatements
      .where((String sql) => sql.trim().toUpperCase() == 'PRAGMA OPTIMIZE')
      .length;

  @override
  Future<void> customStatement(String statement, [List<Object?>? args]) {
    customStatements.add(statement);
    return super.customStatement(statement, args);
  }
}
