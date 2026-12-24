import 'recurring_rule.dart';
import 'recurring_schedule.dart';

/// Derived lifecycle status of a recurring rule.
enum RecurringRuleStatus { active, paused, ended }

/// Whether a rule is active (not paused and not ended).
bool isRecurringRuleActive({
  required String nextDueDate,
  String? endDate,
  required bool paused,
}) {
  return !paused &&
      !isRecurringEnded(nextDueDate: nextDueDate, endDate: endDate);
}

/// Derived reason a rule is paused, when an archived reference caused it.
enum RecurringPauseReason { accountArchived, categoryArchived }

/// Derived lifecycle status; ended takes precedence over a stale paused flag.
RecurringRuleStatus recurringRuleStatus(RecurringRule rule) {
  if (isRecurringEnded(nextDueDate: rule.nextDueDate, endDate: rule.endDate)) {
    return RecurringRuleStatus.ended;
  }
  return rule.paused ? RecurringRuleStatus.paused : RecurringRuleStatus.active;
}

/// Derived pause reason from archived references, or `null` for a manual
/// pause.
RecurringPauseReason? recurringPauseReason({
  required RecurringRule rule,
  required bool accountArchived,
  required bool targetAccountArchived,
  required bool categoryArchived,
}) {
  if (recurringRuleStatus(rule) != RecurringRuleStatus.paused) {
    return null;
  }
  if (accountArchived || targetAccountArchived) {
    return RecurringPauseReason.accountArchived;
  }
  if (categoryArchived) {
    return RecurringPauseReason.categoryArchived;
  }
  return null;
}
