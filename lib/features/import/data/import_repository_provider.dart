import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_providers.dart';
import '../../transactions/data/transaction_repository_provider.dart';
import '../domain/import_repository.dart';
import 'drift_import_repository.dart';

part 'import_repository_provider.g.dart';

@Riverpod(keepAlive: true)
ImportRepository importRepository(Ref ref) {
  return DriftImportRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(transactionRepositoryProvider),
  );
}
