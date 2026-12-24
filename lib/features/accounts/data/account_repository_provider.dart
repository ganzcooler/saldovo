import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_providers.dart';
import '../../transactions/data/transaction_repository_provider.dart';
import '../domain/account_repository.dart';
import 'drift_account_repository.dart';

part 'account_repository_provider.g.dart';

@Riverpod(keepAlive: true)
AccountRepository accountRepository(Ref ref) {
  return DriftAccountRepository(
    ref.watch(appDatabaseProvider),
    transactions: ref.watch(transactionRepositoryProvider),
  );
}
