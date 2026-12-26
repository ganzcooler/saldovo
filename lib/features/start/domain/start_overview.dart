import 'package:freezed_annotation/freezed_annotation.dart';

import '../../accounts/domain/account.dart';
import '../../budgets/domain/budget.dart';
import '../../categories/domain/category.dart';
import '../../transactions/domain/transaction.dart';
import 'start_calculations.dart';

export 'start_calculations.dart';

part 'start_overview.freezed.dart';

@freezed
abstract class AccountBalance with _$AccountBalance {
  const factory AccountBalance({
    required Account account,
    required int balanceCents,
  }) = _AccountBalance;
}

/// Everything shown by the start page for the running month.
@freezed
abstract class StartOverview with _$StartOverview {
  const factory StartOverview({
    required List<AccountBalance> activeAccounts,
    required int netWorthCents,
    required bool hasAccounts,
    @Default(0) int incomeCents,
    @Default(0) int expenseCents,
    @Default(0) int previousIncomeCents,
    @Default(0) int previousExpenseCents,
    @Default(0) int wealthDeltaCents,
    @Default(0) int monthTransactionCount,
    @Default(<StartCategoryRow>[]) List<StartCategoryRow> categoryRows,
    @Default(0) int categoryMaxActualCents,
    @Default(<Transaction>[]) List<Transaction> recentTransactions,
    @Default(<Account>[]) List<Account> allAccounts,
    @Default(<Category>[]) List<Category> allCategories,
  }) = _StartOverview;

  const StartOverview._();

  /// Phase B starts with the first non-deleted income booking above 0 in the
  /// running month (refunds count as income).
  bool get hasIncome => incomeCents > 0;

  bool get hasMonthTransactions => monthTransactionCount > 0;

  int get cashflowCents => incomeCents - expenseCents;

  int get previousCashflowCents => previousIncomeCents - previousExpenseCents;
}

/// Pure aggregation of account rows, ledger balances and running-month data.
///
/// Active accounts keep repository order; archived accounts are excluded from
/// the grid but included in net worth.
StartOverview buildStartOverview({
  required List<Account> accounts,
  required Map<String, int> balances,
  List<Category> categories = const <Category>[],
  List<Budget> budgets = const <Budget>[],
  Map<String, int> currentCategoryActuals = const <String, int>{},
  Map<String, int> previousCategoryActuals = const <String, int>{},
  int incomeCents = 0,
  int expenseCents = 0,
  int previousIncomeCents = 0,
  int previousExpenseCents = 0,
  int wealthDeltaCents = 0,
  int monthTransactionCount = 0,
  List<Transaction> recentTransactions = const <Transaction>[],
}) {
  final List<AccountBalance> active = <AccountBalance>[];
  int netWorthCents = 0;
  for (final Account account in accounts) {
    final int balance = balances[account.id] ?? 0;
    netWorthCents += balance;
    if (account.archivedAt == null) {
      active.add(AccountBalance(account: account, balanceCents: balance));
    }
  }
  final Map<String, int> budgetAmounts = <String, int>{
    for (final Budget budget in budgets)
      if (budget.deletedAt == null) budget.categoryId: budget.amountCents,
  };
  final StartCategorySelection categorySelection = selectStartCategoryRows(
    categories: categories,
    currentActuals: currentCategoryActuals,
    previousActuals: previousCategoryActuals,
    budgetAmounts: budgetAmounts,
  );
  return StartOverview(
    activeAccounts: active,
    netWorthCents: netWorthCents,
    hasAccounts: accounts.isNotEmpty,
    incomeCents: incomeCents,
    expenseCents: expenseCents,
    previousIncomeCents: previousIncomeCents,
    previousExpenseCents: previousExpenseCents,
    wealthDeltaCents: wealthDeltaCents,
    monthTransactionCount: monthTransactionCount,
    categoryRows: categorySelection.rows,
    categoryMaxActualCents: categorySelection.maxActualCents,
    recentTransactions: recentTransactions,
    allAccounts: accounts,
    allCategories: categories,
  );
}
