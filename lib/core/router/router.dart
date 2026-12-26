import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/accounts/presentation/account_create_screen.dart';
import '../../features/accounts/presentation/account_detail_screen.dart';
import '../../features/accounts/presentation/account_edit_screen.dart';
import '../../features/accounts/presentation/accounts_screen.dart';
import '../../features/app_lock/presentation/app_lock_settings_screen.dart';
import '../../features/backup/presentation/backup_create_screen.dart';
import '../../features/backup/presentation/backup_restore_screen.dart';
import '../../features/budgets/presentation/budgets_screen.dart';
import '../../features/categories/presentation/categories_screen.dart';
import '../../features/categories/presentation/category_create_screen.dart';
import '../../features/categories/presentation/category_edit_screen.dart';
import '../../features/data_reset/presentation/data_reset_screen.dart';
import '../../features/import/presentation/import_batch_detail_screen.dart';
import '../../features/import/presentation/import_history_screen.dart';
import '../../features/import/presentation/import_wizard_screen.dart';
import '../../features/recurring/presentation/recurring_form_routes.dart';
import '../../features/recurring/presentation/recurring_rules_screen.dart';
import '../../features/reports/presentation/monthly_report_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/settings/presentation/appearance_screen.dart';
import '../../features/settings/presentation/diagnostics_screen.dart';
import '../../features/settings/presentation/more_entry.dart';
import '../../features/settings/presentation/more_placeholder_screen.dart';
import '../../features/settings/presentation/more_screen.dart';
import '../../features/settings/presentation/open_source_licenses_screen.dart';
import '../../features/settings/presentation/privacy_screen.dart';
import 'shell_screen.dart';
import '../../features/start/presentation/start_screen.dart';
import '../../features/transactions/domain/transaction_drilldown.dart';
import '../../features/transactions/presentation/capture_screen.dart';
import '../../features/transactions/presentation/transactions_screen.dart';
import '../time/wall_clock.dart';
import 'not_found_screen.dart';

part 'router.g.dart';

/// Creates the app router. A fresh instance is used per app run/test.
GoRouter createAppRouter({String initialLocation = '/start'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: $appRoutes,
    errorBuilder: (BuildContext context, GoRouterState state) {
      return const NotFoundScreen();
    },
  );
}

@TypedStatefulShellRoute<AppShellRouteData>(
  branches: <TypedStatefulShellBranch<StatefulShellBranchData>>[
    TypedStatefulShellBranch<StartBranchData>(
      routes: <TypedRoute<RouteData>>[TypedGoRoute<StartRoute>(path: '/start')],
    ),
    TypedStatefulShellBranch<TransactionsBranchData>(
      routes: <TypedRoute<RouteData>>[
        TypedGoRoute<TransactionsRoute>(path: '/transactions'),
      ],
    ),
    TypedStatefulShellBranch<ReportsBranchData>(
      routes: <TypedRoute<RouteData>>[
        TypedGoRoute<ReportsRoute>(path: '/reports'),
      ],
    ),
  ],
)
class AppShellRouteData extends StatefulShellRouteData {
  const AppShellRouteData();

  @override
  Widget builder(
    BuildContext context,
    GoRouterState state,
    StatefulNavigationShell navigationShell,
  ) {
    return ShellScreen(navigationShell: navigationShell);
  }
}

class StartBranchData extends StatefulShellBranchData {
  const StartBranchData();
}

class TransactionsBranchData extends StatefulShellBranchData {
  const TransactionsBranchData();
}

class ReportsBranchData extends StatefulShellBranchData {
  const ReportsBranchData();
}

class StartRoute extends GoRouteData with $StartRoute {
  const StartRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const StartScreen();
}

class TransactionsRoute extends GoRouteData with $TransactionsRoute {
  const TransactionsRoute({this.categoryId, this.month, this.requestId});

  static int _requestCounter = 0;

  static String _nextRequestId() => '${++_requestCounter}';

  /// Category id, or [uncategorizedDrilldownId] for "Ohne Kategorie".
  final String? categoryId;

  /// Full calendar month in `YYYY-MM`.
  final String? month;

  /// Distinguishes repeated drill-down navigations to the same target while
  /// the transactions tab state is kept alive by the shell.
  final String? requestId;

  factory TransactionsRoute.categoryMonth({
    required String categoryId,
    required DateTime month,
  }) {
    return TransactionsRoute(
      categoryId: categoryId,
      month: WallClock.formatMonth(month),
      requestId: _nextRequestId(),
    );
  }

  factory TransactionsRoute.uncategorizedMonth({required DateTime month}) {
    return TransactionsRoute(
      categoryId: uncategorizedDrilldownId,
      month: WallClock.formatMonth(month),
      requestId: _nextRequestId(),
    );
  }

  factory TransactionsRoute.all() =>
      TransactionsRoute(requestId: _nextRequestId());

  @override
  Widget build(BuildContext context, GoRouterState state) => TransactionsScreen(
    initialFilter: transactionDrilldownFilter(
      categoryId: categoryId,
      month: month,
    ),
    requestId: requestId,
  );
}

class ReportsRoute extends GoRouteData with $ReportsRoute {
  const ReportsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ReportsScreen();
}

@TypedGoRoute<MonthlyReportRoute>(path: '/reports/monthly-report')
class MonthlyReportRoute extends GoRouteData with $MonthlyReportRoute {
  const MonthlyReportRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const MonthlyReportScreen();
}

@TypedGoRoute<AccountCreateRoute>(path: '/accounts/new')
class AccountCreateRoute extends GoRouteData with $AccountCreateRoute {
  const AccountCreateRoute({this.initialIban});

  final String? initialIban;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      AccountCreateScreen(initialIban: initialIban);
}

@TypedGoRoute<AccountEditRoute>(path: '/accounts/:accountId/edit')
class AccountEditRoute extends GoRouteData with $AccountEditRoute {
  const AccountEditRoute({required this.accountId});

  final String accountId;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      AccountEditScreen(accountId: accountId);
}

@TypedGoRoute<AccountDetailRoute>(path: '/accounts/:accountId')
class AccountDetailRoute extends GoRouteData with $AccountDetailRoute {
  const AccountDetailRoute({required this.accountId});

  final String accountId;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      AccountDetailScreen(accountId: accountId);
}

@TypedGoRoute<CategoryCreateRoute>(path: '/categories/new')
class CategoryCreateRoute extends GoRouteData with $CategoryCreateRoute {
  const CategoryCreateRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const CategoryCreateScreen();
}

@TypedGoRoute<CategoryEditRoute>(path: '/categories/:categoryId/edit')
class CategoryEditRoute extends GoRouteData with $CategoryEditRoute {
  const CategoryEditRoute({required this.categoryId});

  final String categoryId;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      CategoryEditScreen(categoryId: categoryId);
}

@TypedGoRoute<RecurringCreateRoute>(path: '/recurring/new')
class RecurringCreateRoute extends GoRouteData with $RecurringCreateRoute {
  const RecurringCreateRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const RecurringCreateScreen();
}

@TypedGoRoute<RecurringEditRoute>(path: '/recurring/:ruleId/edit')
class RecurringEditRoute extends GoRouteData with $RecurringEditRoute {
  const RecurringEditRoute({required this.ruleId});

  final String ruleId;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      RecurringEditScreen(ruleId: ruleId);
}

@TypedGoRoute<CaptureRoute>(path: '/capture')
class CaptureRoute extends GoRouteData with $CaptureRoute {
  const CaptureRoute({this.accountId});

  final String? accountId;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return MaterialPage<void>(
      key: state.pageKey,
      fullscreenDialog: true,
      child: CaptureScreen(initialAccountId: accountId),
    );
  }
}

@TypedGoRoute<ImportWizardRoute>(path: '/import/new')
class ImportWizardRoute extends GoRouteData with $ImportWizardRoute {
  const ImportWizardRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ImportWizardScreen();
}

@TypedGoRoute<ImportBatchDetailRoute>(path: '/import/batches/:batchId')
class ImportBatchDetailRoute extends GoRouteData with $ImportBatchDetailRoute {
  const ImportBatchDetailRoute({required this.batchId});

  final String batchId;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      ImportBatchDetailScreen(batchId: batchId);
}

@TypedGoRoute<MoreRoute>(
  path: '/more',
  routes: <TypedRoute<RouteData>>[
    TypedGoRoute<MoreEntryRoute>(path: 'entry/:entryId'),
  ],
)
class MoreRoute extends GoRouteData with $MoreRoute {
  const MoreRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const MoreScreen();
}

class MoreEntryRoute extends GoRouteData with $MoreEntryRoute {
  const MoreEntryRoute({required this.entryId});

  final String entryId;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final MoreEntry? entry = _parseMoreEntry(entryId);
    if (entry == null) {
      return const NotFoundScreen();
    }
    if (entry == MoreEntry.accounts) {
      return const AccountsScreen();
    }
    if (entry == MoreEntry.categories) {
      return const CategoriesScreen();
    }
    if (entry == MoreEntry.budgets) {
      return const BudgetsScreen();
    }
    if (entry == MoreEntry.recurring) {
      return const RecurringRulesScreen();
    }
    if (entry == MoreEntry.csvImport) {
      return const ImportHistoryScreen();
    }
    if (entry == MoreEntry.appearance) {
      return const AppearanceScreen();
    }
    if (entry == MoreEntry.appLock) {
      return const AppLockSettingsScreen();
    }
    if (entry == MoreEntry.createBackup) {
      return const BackupCreateScreen();
    }
    if (entry == MoreEntry.restoreBackup) {
      return const BackupRestoreScreen();
    }
    if (entry == MoreEntry.deleteAllData) {
      return const DataResetScreen();
    }
    if (entry == MoreEntry.openSource) {
      return const OpenSourceLicensesScreen();
    }
    if (entry == MoreEntry.privacy) {
      return const PrivacyScreen();
    }
    if (entry == MoreEntry.diagnostics) {
      return const DiagnosticsScreen();
    }
    return MorePlaceholderScreen(entry: entry);
  }
}

MoreEntry? _parseMoreEntry(String id) {
  for (final MoreEntry entry in MoreEntry.values) {
    if (entry.name == id) {
      return entry;
    }
  }
  return null;
}
