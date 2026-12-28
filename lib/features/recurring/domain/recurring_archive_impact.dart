import 'recurring_rule.dart';
import 'recurring_status.dart';

/// Whether archiving [accountId] would pause [rule] (active and referencing
/// the account as source or target).
bool recurringRuleAffectedByAccountArchive(
  RecurringRule rule,
  String accountId,
) {
  if (recurringRuleStatus(rule) != RecurringRuleStatus.active) {
    return false;
  }
  return rule.accountId == accountId || rule.targetAccountId == accountId;
}

/// Whether archiving [categoryId] would pause [rule] (active and referencing
/// the category).
bool recurringRuleAffectedByCategoryArchive(
  RecurringRule rule,
  String categoryId,
) {
  if (recurringRuleStatus(rule) != RecurringRuleStatus.active) {
    return false;
  }
  return rule.categoryId == categoryId;
}

/// Number of active rules an account archive would pause.
int countActiveRecurringRulesAffectedByAccountArchive(
  Iterable<RecurringRule> rules,
  String accountId,
) {
  return rules
      .where(
        (RecurringRule rule) =>
            recurringRuleAffectedByAccountArchive(rule, accountId),
      )
      .length;
}

/// Number of active rules a category archive would pause.
int countActiveRecurringRulesAffectedByCategoryArchive(
  Iterable<RecurringRule> rules,
  String categoryId,
) {
  return rules
      .where(
        (RecurringRule rule) =>
            recurringRuleAffectedByCategoryArchive(rule, categoryId),
      )
      .length;
}
