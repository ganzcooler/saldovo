import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/wall_clock.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_queries.dart';
import '../../budgets/domain/budget.dart';
import '../../budgets/presentation/budget_queries.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_queries.dart';
import '../../transactions/data/transaction_repository_provider.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../../transactions/presentation/transactions_revision.dart';
import '../domain/start_overview.dart';

part 'start_overview_provider.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

/// Aggregate start-page snapshot for the local date [date] (`YYYY-MM-DD`).
@Riverpod(retry: _noRetry)
Future<StartOverview> startOverview(Ref ref, String date) async {
  ref.watch(transactionsRevisionProvider);
  final DateTime today = WallClock.dateOnly(DateTime.parse(date));
  final StartMonthWindow window = startMonthWindow(today);
  final String month = WallClock.formatMonth(today);

  final List<Account> accounts = await ref.watch(allAccountsProvider.future);
  final Map<String, int> balances = await ref.watch(
    accountBalancesProvider.future,
  );
  final List<Category> categories = await ref.watch(
    allCategoriesProvider.future,
  );
  final BudgetManagementData budgetData = await ref.watch(
    budgetManagementDataProvider(month).future,
  );
  final TransactionRepository transactions = ref.watch(
    transactionRepositoryProvider,
  );
  final TransactionPeriodTotals currentTotals = await transactions.periodTotals(
    fromDate: window.currentFromDate,
    toDate: window.currentToDate,
  );
  final TransactionPeriodTotals previousTotals = await transactions
      .periodTotals(
        fromDate: window.previousFromDate,
        toDate: window.previousToDate,
      );
  final Map<String, int> currentCategoryActuals = await transactions
      .categoryNetExpenses(
        fromDate: window.currentFromDate,
        toDate: window.currentToDate,
      );
  final Map<String, int> previousCategoryActuals = await transactions
      .categoryNetExpenses(
        fromDate: window.previousFromDate,
        toDate: window.previousToDate,
      );
  final TransactionPage recentPage = await transactions.listPage(
    filter: TransactionListFilter(
      period: TransactionPeriod.custom(
        from: window.currentFrom,
        to: window.currentTo,
      ),
    ),
    limit: 5,
  );
  return buildStartOverview(
    accounts: accounts,
    balances: balances,
    categories: categories,
    budgets: <Budget>[
      for (final overview in budgetData.overviews) overview.budget,
    ],
    currentCategoryActuals: currentCategoryActuals,
    previousCategoryActuals: previousCategoryActuals,
    incomeCents: currentTotals.incomeCents,
    expenseCents: currentTotals.expenseCents,
    previousIncomeCents: previousTotals.incomeCents,
    previousExpenseCents: previousTotals.expenseCents,
    wealthDeltaCents: currentTotals.wealthDeltaCents,
    monthTransactionCount: currentTotals.count,
    recentTransactions: recentPage.items,
  );
}
