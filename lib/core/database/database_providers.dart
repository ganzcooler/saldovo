import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'app_database.dart';

part 'database_providers.g.dart';

typedef AppDatabaseOpener = Future<AppDatabase> Function();

/// Opens the on-device SQLite database in a background writer isolate.
@Riverpod(keepAlive: true)
AppDatabaseOpener appDatabaseOpener(Ref ref) {
  return () async {
    final Directory support = await getApplicationSupportDirectory();
    await support.create(recursive: true);
    final File file = File(p.join(support.path, 'saldovo.sqlite'));
    return AppDatabase.open(file);
  };
}

/// Holds the single database instance once bootstrap opened it.
///
/// Tests and bootstrap can attach an instance directly; the rest of the app
/// reads through [appDatabaseProvider].
@Riverpod(keepAlive: true)
class DatabaseHolder extends _$DatabaseHolder {
  @override
  AppDatabase? build() => null;

  void attach(AppDatabase database) {
    state = database;
  }

  void clear() {
    state = null;
  }
}

@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final AppDatabase? database = ref.watch(databaseHolderProvider);
  if (database == null) {
    throw StateError('Database is not ready');
  }
  return database;
}
