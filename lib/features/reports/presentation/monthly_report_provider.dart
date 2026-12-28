import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../budgets/data/budget_repository_provider.dart';
import '../../budgets/domain/budget.dart';
import '../../budgets/domain/budget_repository.dart';
import '../../budgets/presentation/budget_revision.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_queries.dart';
import '../../transactions/data/transaction_repository_provider.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../../transactions/presentation/transactions_revision.dart';
import '../domain/monthly_report.dart';
import '../domain/monthly_report_calculations.dart';

part 'monthly_report_provider.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

/// Family argument: selected `YYYY-MM` month, local today (`YYYY-MM-DD`) and
/// the localized fallback name for uncategorized rows.
typedef MonthlyReportQuery = ({
  String month,
  String today,
  String uncategorizedName,
});

/// Loads and caches one monthly report. Dependencies watch ledger, budget and
/// category revisions so data changes invalidate cached months.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<MonthlyReport> monthlyReport(Ref ref, MonthlyReportQuery query) async {
  ref.watch(transactionsRevisionProvider);
  ref.watch(budgetsRevisionProvider);
  final List<Category> categories = await ref.watch(
    allCategoriesProvider.future,
  );
  final TransactionRepository transactions = ref.watch(
    transactionRepositoryProvider,
  );
  final BudgetRepository budgets = ref.watch(budgetRepositoryProvider);

  final String month = query.month;
  final String previousMonth = shiftReportMonth(month, -1);
  final String? firstLedgerMonth = await transactions.firstLedgerMonth();
  final bool hasPreviousMonth = reportHasPreviousMonth(
    month: month,
    firstLedgerMonth: firstLedgerMonth,
  );

  final MonthlyActivityTotals currentActivity = await transactions
      .monthlyActivityTotals(month: month);
  final TransactionPeriodTotals currentTotals = currentActivity.totals;
  final Map<String?, CategoryMonthTotals> currentCategoryTotals =
      currentActivity.categories;

  final TransactionPeriodTotals previousTotals;
  final Map<String?, CategoryMonthTotals> previousCategoryTotals;
  if (hasPreviousMonth) {
    final MonthlyActivityTotals previousActivity = await transactions
        .monthlyActivityTotals(month: previousMonth);
    previousTotals = previousActivity.totals;
    previousCategoryTotals = previousActivity.categories;
  } else {
    previousTotals = const TransactionPeriodTotals(
      incomeCents: 0,
      expenseCents: 0,
      adjustmentCents: 0,
      count: 0,
    );
    previousCategoryTotals = const <String?, CategoryMonthTotals>{};
  }

  final List<Budget> effectiveBudgets = await budgets.effectiveBudgetsForMonth(
    month,
  );

  final List<String> trendMonths = reportTrendMonths(
    month: month,
    firstLedgerMonth: firstLedgerMonth,
  );
  final LedgerMonthSeries ledgerSeries = await transactions.ledgerMonthSeries(
    fromMonth: trendMonths.first,
    toMonth: trendMonths.last,
  );
  final int netWorthStartCents;
  if (trendMonths.length > 1) {
    netWorthStartCents =
        ledgerSeries.netWorthEnds[shiftReportMonth(month, -1)]!;
  } else {
    netWorthStartCents = ledgerSeries.netWorthBeforeStartCents;
  }
  final Map<String, int> trendEndCents = ledgerSeries.netWorthEnds;
  final Map<String, int> cashflowByMonth = ledgerSeries.cashflows;

  final List<Transaction> topExpenses = await transactions.topExpensesForMonth(
    month: month,
  );

  return buildMonthlyReport(
    month: month,
    today: query.today,
    firstLedgerMonth: firstLedgerMonth,
    currentTotals: currentTotals,
    previousTotals: previousTotals,
    currentCategoryTotals: currentCategoryTotals,
    previousCategoryTotals: previousCategoryTotals,
    categories: categories,
    effectiveBudgets: effectiveBudgets,
    netWorthStartCents: netWorthStartCents,
    trendEndCents: trendEndCents,
    cashflowByMonth: cashflowByMonth,
    topExpenses: topExpenses,
    uncategorizedName: query.uncategorizedName,
  );
}
