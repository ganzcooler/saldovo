import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/accounts/presentation/account_create_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/settings/presentation/appearance_screen.dart';
import '../../features/settings/presentation/more_entry.dart';
import '../../features/settings/presentation/more_placeholder_screen.dart';
import '../../features/settings/presentation/more_screen.dart';
import 'shell_screen.dart';
import '../../features/start/presentation/start_screen.dart';
import '../../features/transactions/presentation/capture_screen.dart';
import '../../features/transactions/presentation/transactions_screen.dart';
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
  const TransactionsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const TransactionsScreen();
}

class ReportsRoute extends GoRouteData with $ReportsRoute {
  const ReportsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ReportsScreen();
}

@TypedGoRoute<AccountCreateRoute>(path: '/accounts/new')
class AccountCreateRoute extends GoRouteData with $AccountCreateRoute {
  const AccountCreateRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const AccountCreateScreen();
}

@TypedGoRoute<CaptureRoute>(path: '/capture')
class CaptureRoute extends GoRouteData with $CaptureRoute {
  const CaptureRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return MaterialPage<void>(
      key: state.pageKey,
      fullscreenDialog: true,
      child: const CaptureScreen(),
    );
  }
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
    if (entry == MoreEntry.appearance) {
      return const AppearanceScreen();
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
