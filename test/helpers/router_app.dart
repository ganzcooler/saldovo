import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/router/router.dart';
import 'package:saldovo/core/theme/app_theme.dart';
import 'package:saldovo/features/accounts/data/account_repository_provider.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/accounts/domain/account_repository.dart';
import 'package:saldovo/features/budgets/data/budget_repository_provider.dart';
import 'package:saldovo/features/budgets/data/drift_budget_repository.dart';
import 'package:saldovo/features/budgets/domain/budget_repository.dart';
import 'package:saldovo/features/categories/data/category_repository_provider.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/categories/domain/category_repository.dart';
import 'package:saldovo/features/import/data/drift_import_repository.dart';
import 'package:saldovo/features/import/data/import_repository_provider.dart';
import 'package:saldovo/features/import/domain/import_repository.dart';
import 'package:saldovo/features/recurring/data/drift_recurring_repository.dart';
import 'package:saldovo/features/recurring/data/recurring_repository_provider.dart';
import 'package:saldovo/features/recurring/domain/recurring_repository.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/data/transaction_repository_provider.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';

/// Pumps the real router around [db] with repositories wired to the database.
Future<GoRouter> pumpRouterApp(
  WidgetTester tester,
  AppDatabase db, {
  String initialLocation = '/start',
  AccountRepository? accountRepository,
  CategoryRepository? categoryRepository,
  BudgetRepository? budgetRepository,
  RecurringRepository? recurringRepository,
  TransactionRepository? transactionRepository,
  ImportRepository? importRepository,
  List<Override> overrides = const <Override>[],
  double textScale = 1,
  Size? surfaceSize,
}) async {
  if (surfaceSize != null) {
    await tester.binding.setSurfaceSize(surfaceSize);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }
  final TransactionRepository transactions =
      transactionRepository ?? DriftTransactionRepository(db);
  final AccountRepository accounts =
      accountRepository ??
      DriftAccountRepository(db, transactions: transactions);
  final CategoryRepository categories =
      categoryRepository ?? DriftCategoryRepository(db);
  final BudgetRepository budgets =
      budgetRepository ?? DriftBudgetRepository(db);
  final RecurringRepository recurring =
      recurringRepository ?? DriftRecurringRepository(db, transactions);
  final ImportRepository imports =
      importRepository ?? DriftImportRepository(db, transactions);
  final GoRouter router = createAppRouter(initialLocation: initialLocation);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        accountRepositoryProvider.overrideWithValue(accounts),
        categoryRepositoryProvider.overrideWithValue(categories),
        budgetRepositoryProvider.overrideWithValue(budgets),
        recurringRepositoryProvider.overrideWithValue(recurring),
        transactionRepositoryProvider.overrideWithValue(transactions),
        importRepositoryProvider.overrideWithValue(imports),
        ...overrides,
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        locale: const Locale('de', 'DE'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        routerConfig: router,
        builder: (BuildContext context, Widget? child) {
          final MediaQueryData data = MediaQuery.of(context);
          return MediaQuery(
            data: data.copyWith(textScaler: TextScaler.linear(textScale)),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}
