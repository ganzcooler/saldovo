import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/time/wall_clock.dart';
import '../../accounts/presentation/account_queries.dart';
import '../../transactions/presentation/capture_queries.dart';
import '../../transactions/presentation/transactions_revision.dart';
import '../data/recurring_repository_provider.dart';
import '../domain/recurring_repository.dart';
import 'recurring_queries.dart';

part 'recurring_catchup_controller.g.dart';

/// Local clock used by app-level catch-up triggers; overridable in tests.
@Riverpod(keepAlive: true)
DateTime Function() recurringCatchUpClock(Ref ref) => DateTime.now;

/// Whether the current session has an unresolved catch-up failure.
class RecurringCatchUpState {
  const RecurringCatchUpState({this.failed = false});

  final bool failed;

  @override
  bool operator ==(Object other) =>
      other is RecurringCatchUpState && other.failed == failed;

  @override
  int get hashCode => failed.hashCode;
}

/// Serialized entry point for all recurring catch-up triggers.
///
/// Failures stay silent at start/resume (logged only) but remain visible as a
/// non-blocking retry banner in the rule management screen until a later run
/// succeeds.
@Riverpod(keepAlive: true)
class RecurringCatchUpController extends _$RecurringCatchUpController {
  final AppLogger _logger = AppLogger('recurring');

  @override
  RecurringCatchUpState build() => const RecurringCatchUpState();

  Future<int> catchUp({DateTime? now}) async {
    if (!ref.mounted) {
      return 0;
    }
    final DateTime moment = now ?? ref.read(recurringCatchUpClockProvider)();
    final String today = WallClock.formatDate(moment);
    final RecurringCatchUpOutcome outcome;
    try {
      final RecurringRepository repository = ref.read(
        recurringRepositoryProvider,
      );
      outcome = await _run(repository, today);
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'recurring.catchup_failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (ref.mounted) {
        state = const RecurringCatchUpState(failed: true);
      }
      return 0;
    }
    if (!ref.mounted) {
      return outcome.createdCount;
    }
    if (outcome.hasFailures) {
      _logger.warning('recurring.catchup_incomplete');
    }
    state = RecurringCatchUpState(failed: outcome.hasFailures);
    if (outcome.createdCount > 0) {
      _refreshLedger();
    }
    ref.invalidate(recurringListDataProvider);
    return outcome.createdCount;
  }

  Future<RecurringCatchUpOutcome> _run(
    RecurringRepository repository,
    String today,
  ) async {
    if (repository case final RecurringCatchUpReporter reporter) {
      return reporter.catchUpDueWithOutcome(today: today);
    }
    final int created = await repository.catchUpDue(today: today);
    return RecurringCatchUpOutcome(createdCount: created, failedRuleCount: 0);
  }

  void _refreshLedger() {
    ref.read(transactionsRevisionProvider.notifier).bump();
    ref.invalidate(captureHistoryProvider);
    ref.invalidate(accountBalancesProvider);
    ref.invalidate(captureDataProvider);
  }
}
