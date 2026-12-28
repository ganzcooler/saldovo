import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_providers.dart';
import '../domain/budget_repository.dart';
import 'drift_budget_repository.dart';

part 'budget_repository_provider.g.dart';

@Riverpod(keepAlive: true)
BudgetRepository budgetRepository(Ref ref) {
  return DriftBudgetRepository(ref.watch(appDatabaseProvider));
}
