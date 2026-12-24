import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_queries.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_queries.dart';
import '../data/transaction_repository_provider.dart';
import '../domain/capture_suggestions.dart';
import 'transactions_revision.dart';

part 'capture_queries.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

/// Aggregated active booking history for capture suggestions and defaults.
@Riverpod(retry: _noRetry)
Future<List<CaptureHistoryEntry>> captureHistory(Ref ref) {
  return ref.watch(transactionRepositoryProvider).captureHistory();
}

/// Snapshot needed by the capture modal: active accounts/categories, active
/// ledger balances and booking history.
class CaptureData {
  const CaptureData({
    required this.accounts,
    required this.categories,
    required this.balances,
    required this.history,
  });

  final List<Account> accounts;
  final List<Category> categories;
  final Map<String, int> balances;
  final List<CaptureHistoryEntry> history;
}

@Riverpod(retry: _noRetry)
Future<CaptureData> captureData(Ref ref) async {
  final List<Account> accounts = await ref.watch(activeAccountsProvider.future);
  final List<Category> categories = await ref.watch(
    activeCategoriesProvider.future,
  );
  final Map<String, int> balances = await ref.watch(
    accountBalancesProvider.future,
  );
  final List<CaptureHistoryEntry> history = await ref.watch(
    captureHistoryProvider.future,
  );
  return CaptureData(
    accounts: accounts,
    categories: categories,
    balances: balances,
    history: history,
  );
}

/// Invalidates ledger-derived providers after a booking is created, edited,
/// deleted, restored or imported. Works after a modal/sheet has been popped.
void refreshLedgerAfterMutation(ProviderContainer container) {
  container.read(transactionsRevisionProvider.notifier).bump();
  container.invalidate(captureHistoryProvider);
  container.invalidate(accountBalancesProvider);
  container.invalidate(captureDataProvider);
}

/// Backwards-compatible alias used by the capture flow.
void refreshCaptureLedger(ProviderContainer container) =>
    refreshLedgerAfterMutation(container);
