import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/domain/name_key.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_queries.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_queries.dart';
import '../data/recurring_repository_provider.dart';
import '../domain/recurring_rule.dart';
import '../domain/recurring_status.dart';

part 'recurring_queries.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

/// A recurring rule resolved with its current account/category references and
/// derived lifecycle status for the management list.
class RecurringRuleItem {
  const RecurringRuleItem({
    required this.rule,
    required this.account,
    required this.targetAccount,
    required this.category,
    required this.status,
    required this.pauseReason,
  });

  final RecurringRule rule;
  final Account? account;
  final Account? targetAccount;
  final Category? category;
  final RecurringRuleStatus status;
  final RecurringPauseReason? pauseReason;

  bool get accountArchived => account?.archivedAt != null;
  bool get targetAccountArchived => targetAccount?.archivedAt != null;
  bool get categoryArchived => category?.archivedAt != null;
}

class RecurringListData {
  const RecurringListData({
    required this.active,
    required this.paused,
    required this.ended,
  });

  final List<RecurringRuleItem> active;
  final List<RecurringRuleItem> paused;
  final List<RecurringRuleItem> ended;

  bool get isEmpty => active.isEmpty && paused.isEmpty && ended.isEmpty;
}

class RecurringFormData {
  const RecurringFormData({
    required this.accounts,
    required this.categories,
    this.rule,
  });

  final List<Account> accounts;
  final List<Category> categories;
  final RecurringRule? rule;
}

RecurringListData _buildListData({
  required List<RecurringRule> rules,
  required List<Account> accounts,
  required List<Category> categories,
}) {
  final Map<String, Account> accountsById = <String, Account>{
    for (final Account account in accounts) account.id: account,
  };
  final Map<String, Category> categoriesById = <String, Category>{
    for (final Category category in categories) category.id: category,
  };
  final List<RecurringRuleItem> active = <RecurringRuleItem>[];
  final List<RecurringRuleItem> paused = <RecurringRuleItem>[];
  final List<RecurringRuleItem> ended = <RecurringRuleItem>[];
  for (final RecurringRule rule in rules) {
    final Account? account = accountsById[rule.accountId];
    final Account? targetAccount = rule.targetAccountId == null
        ? null
        : accountsById[rule.targetAccountId];
    final Category? category = rule.categoryId == null
        ? null
        : categoriesById[rule.categoryId];
    final RecurringRuleStatus status = recurringRuleStatus(rule);
    final RecurringRuleItem item = RecurringRuleItem(
      rule: rule,
      account: account,
      targetAccount: targetAccount,
      category: category,
      status: status,
      pauseReason: recurringPauseReason(
        rule: rule,
        accountArchived: account?.archivedAt != null,
        targetAccountArchived: targetAccount?.archivedAt != null,
        categoryArchived: category?.archivedAt != null,
      ),
    );
    switch (status) {
      case RecurringRuleStatus.active:
        active.add(item);
      case RecurringRuleStatus.paused:
        paused.add(item);
      case RecurringRuleStatus.ended:
        ended.add(item);
    }
  }
  int compare(RecurringRuleItem a, RecurringRuleItem b) {
    final int byDue = a.rule.nextDueDate.compareTo(b.rule.nextDueDate);
    if (byDue != 0) {
      return byDue;
    }
    final int byTitle = compareGermanNames(a.rule.title, b.rule.title);
    if (byTitle != 0) {
      return byTitle;
    }
    return a.rule.id.compareTo(b.rule.id);
  }

  active.sort(compare);
  paused.sort(compare);
  ended.sort(compare);
  return RecurringListData(active: active, paused: paused, ended: ended);
}

/// Recurring rule management data with resolved names and derived sections.
@Riverpod(retry: _noRetry)
Future<RecurringListData> recurringListData(Ref ref) async {
  final List<Account> accounts = await ref.watch(allAccountsProvider.future);
  final List<Category> categories = await ref.watch(
    allCategoriesProvider.future,
  );
  final List<RecurringRule> rules = await ref
      .watch(recurringRepositoryProvider)
      .getAll();
  return _buildListData(
    rules: rules,
    accounts: accounts,
    categories: categories,
  );
}

/// Accounts and categories needed to create a rule.
@Riverpod(retry: _noRetry)
Future<RecurringFormData> recurringCreateData(Ref ref) async {
  final List<Account> accounts = await ref.watch(allAccountsProvider.future);
  final List<Category> categories = await ref.watch(
    allCategoriesProvider.future,
  );
  return RecurringFormData(accounts: accounts, categories: categories);
}

/// Accounts, categories and the rule to edit.
@Riverpod(retry: _noRetry)
Future<RecurringFormData> recurringEditData(Ref ref, String ruleId) async {
  final List<Account> accounts = await ref.watch(allAccountsProvider.future);
  final List<Category> categories = await ref.watch(
    allCategoriesProvider.future,
  );
  final RecurringRule? rule = await ref
      .watch(recurringRepositoryProvider)
      .getById(ruleId);
  return RecurringFormData(
    accounts: accounts,
    categories: categories,
    rule: rule?.deletedAt == null ? rule : null,
  );
}
