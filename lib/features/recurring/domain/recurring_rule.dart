import 'package:freezed_annotation/freezed_annotation.dart';

import '../../transactions/domain/transaction.dart';

part 'recurring_rule.freezed.dart';

/// A recurring transaction rule. [type] is never `adjustment`; dates are
/// local `YYYY-MM-DD` strings.
@freezed
abstract class RecurringRule with _$RecurringRule {
  const factory RecurringRule({
    required String id,
    required TransactionType type,
    required int amountCents,
    required String accountId,
    String? targetAccountId,
    String? categoryId,
    required String title,
    String? payee,
    String? note,
    required int intervalMonths,
    required String startDate,
    required int anchorMonth,
    required int anchorDay,
    String? endDate,
    required String nextDueDate,
    String? lastHandledDate,
    required bool paused,
    DateTime? deletedAt,
  }) = _RecurringRule;
}
