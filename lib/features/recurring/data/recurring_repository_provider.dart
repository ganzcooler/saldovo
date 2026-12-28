import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_providers.dart';
import '../../transactions/data/transaction_repository_provider.dart';
import '../domain/recurring_repository.dart';
import 'drift_recurring_repository.dart';

part 'recurring_repository_provider.g.dart';

@Riverpod(keepAlive: true)
RecurringRepository recurringRepository(Ref ref) {
  return DriftRecurringRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(transactionRepositoryProvider),
  );
}
