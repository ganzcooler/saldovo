import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/presentation/account_queries.dart';
import 'capture_queries.dart';
import 'transactions_revision.dart';

/// Invalidates ledger-derived providers after a booking is created, edited,
/// deleted, restored or imported. Works after a modal/sheet has been popped.
void refreshLedgerAfterMutation(ProviderContainer container) {
  container.read(transactionsRevisionProvider.notifier).bump();
  container.invalidate(captureHistoryProvider);
  container.invalidate(accountBalancesProvider);
  container.invalidate(captureDataProvider);
}

/// Same invalidation from a provider [Ref] (e.g. background controllers).
void refreshLedgerAfterMutationRef(Ref ref) {
  ref.read(transactionsRevisionProvider.notifier).bump();
  ref.invalidate(captureHistoryProvider);
  ref.invalidate(accountBalancesProvider);
  ref.invalidate(captureDataProvider);
}
