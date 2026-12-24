import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_providers.dart';
import '../domain/transaction_repository.dart';
import 'drift_transaction_repository.dart';

part 'transaction_repository_provider.g.dart';

@Riverpod(keepAlive: true)
TransactionRepository transactionRepository(Ref ref) {
  return DriftTransactionRepository(ref.watch(appDatabaseProvider));
}
