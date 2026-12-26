// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'router.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $appShellRouteData,
  $monthlyReportRoute,
  $accountCreateRoute,
  $accountEditRoute,
  $accountDetailRoute,
  $categoryCreateRoute,
  $categoryEditRoute,
  $recurringCreateRoute,
  $recurringEditRoute,
  $captureRoute,
  $importWizardRoute,
  $importBatchDetailRoute,
  $moreRoute,
];

RouteBase get $appShellRouteData => StatefulShellRouteData.$route(
  factory: $AppShellRouteDataExtension._fromState,
  branches: [
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/start',
          hasOverriddenOnExit: false,
          factory: $StartRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/transactions',
          hasOverriddenOnExit: false,
          factory: $TransactionsRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/reports',
          hasOverriddenOnExit: false,
          factory: $ReportsRoute._fromState,
        ),
      ],
    ),
  ],
);

extension $AppShellRouteDataExtension on AppShellRouteData {
  static AppShellRouteData _fromState(GoRouterState state) =>
      const AppShellRouteData();
}

mixin $StartRoute on GoRouteData {
  static StartRoute _fromState(GoRouterState state) => const StartRoute();

  @override
  String get location => GoRouteData.$location('/start');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $TransactionsRoute on GoRouteData {
  static TransactionsRoute _fromState(GoRouterState state) => TransactionsRoute(
    categoryId: state.uri.queryParameters['category-id'],
    month: state.uri.queryParameters['month'],
    requestId: state.uri.queryParameters['request-id'],
  );

  TransactionsRoute get _self => this as TransactionsRoute;

  @override
  String get location => GoRouteData.$location(
    '/transactions',
    queryParams: {
      if (_self.categoryId != null) 'category-id': _self.categoryId,
      if (_self.month != null) 'month': _self.month,
      if (_self.requestId != null) 'request-id': _self.requestId,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ReportsRoute on GoRouteData {
  static ReportsRoute _fromState(GoRouterState state) => const ReportsRoute();

  @override
  String get location => GoRouteData.$location('/reports');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $monthlyReportRoute => GoRouteData.$route(
  path: '/reports/monthly-report',
  hasOverriddenOnExit: false,
  factory: $MonthlyReportRoute._fromState,
);

mixin $MonthlyReportRoute on GoRouteData {
  static MonthlyReportRoute _fromState(GoRouterState state) =>
      const MonthlyReportRoute();

  @override
  String get location => GoRouteData.$location('/reports/monthly-report');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $accountCreateRoute => GoRouteData.$route(
  path: '/accounts/new',
  hasOverriddenOnExit: false,
  factory: $AccountCreateRoute._fromState,
);

mixin $AccountCreateRoute on GoRouteData {
  static AccountCreateRoute _fromState(GoRouterState state) =>
      AccountCreateRoute(
        initialIban: state.uri.queryParameters['initial-iban'],
      );

  AccountCreateRoute get _self => this as AccountCreateRoute;

  @override
  String get location => GoRouteData.$location(
    '/accounts/new',
    queryParams: {
      if (_self.initialIban != null) 'initial-iban': _self.initialIban,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $accountEditRoute => GoRouteData.$route(
  path: '/accounts/:accountId/edit',
  hasOverriddenOnExit: false,
  factory: $AccountEditRoute._fromState,
);

mixin $AccountEditRoute on GoRouteData {
  static AccountEditRoute _fromState(GoRouterState state) =>
      AccountEditRoute(accountId: state.pathParameters['accountId']!);

  AccountEditRoute get _self => this as AccountEditRoute;

  @override
  String get location => GoRouteData.$location(
    '/accounts/${Uri.encodeComponent(_self.accountId)}/edit',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $accountDetailRoute => GoRouteData.$route(
  path: '/accounts/:accountId',
  hasOverriddenOnExit: false,
  factory: $AccountDetailRoute._fromState,
);

mixin $AccountDetailRoute on GoRouteData {
  static AccountDetailRoute _fromState(GoRouterState state) =>
      AccountDetailRoute(accountId: state.pathParameters['accountId']!);

  AccountDetailRoute get _self => this as AccountDetailRoute;

  @override
  String get location => GoRouteData.$location(
    '/accounts/${Uri.encodeComponent(_self.accountId)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $categoryCreateRoute => GoRouteData.$route(
  path: '/categories/new',
  hasOverriddenOnExit: false,
  factory: $CategoryCreateRoute._fromState,
);

mixin $CategoryCreateRoute on GoRouteData {
  static CategoryCreateRoute _fromState(GoRouterState state) =>
      const CategoryCreateRoute();

  @override
  String get location => GoRouteData.$location('/categories/new');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $categoryEditRoute => GoRouteData.$route(
  path: '/categories/:categoryId/edit',
  hasOverriddenOnExit: false,
  factory: $CategoryEditRoute._fromState,
);

mixin $CategoryEditRoute on GoRouteData {
  static CategoryEditRoute _fromState(GoRouterState state) =>
      CategoryEditRoute(categoryId: state.pathParameters['categoryId']!);

  CategoryEditRoute get _self => this as CategoryEditRoute;

  @override
  String get location => GoRouteData.$location(
    '/categories/${Uri.encodeComponent(_self.categoryId)}/edit',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $recurringCreateRoute => GoRouteData.$route(
  path: '/recurring/new',
  hasOverriddenOnExit: false,
  factory: $RecurringCreateRoute._fromState,
);

mixin $RecurringCreateRoute on GoRouteData {
  static RecurringCreateRoute _fromState(GoRouterState state) =>
      const RecurringCreateRoute();

  @override
  String get location => GoRouteData.$location('/recurring/new');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $recurringEditRoute => GoRouteData.$route(
  path: '/recurring/:ruleId/edit',
  hasOverriddenOnExit: false,
  factory: $RecurringEditRoute._fromState,
);

mixin $RecurringEditRoute on GoRouteData {
  static RecurringEditRoute _fromState(GoRouterState state) =>
      RecurringEditRoute(ruleId: state.pathParameters['ruleId']!);

  RecurringEditRoute get _self => this as RecurringEditRoute;

  @override
  String get location => GoRouteData.$location(
    '/recurring/${Uri.encodeComponent(_self.ruleId)}/edit',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $captureRoute => GoRouteData.$route(
  path: '/capture',
  hasOverriddenOnExit: false,
  factory: $CaptureRoute._fromState,
);

mixin $CaptureRoute on GoRouteData {
  static CaptureRoute _fromState(GoRouterState state) =>
      CaptureRoute(accountId: state.uri.queryParameters['account-id']);

  CaptureRoute get _self => this as CaptureRoute;

  @override
  String get location => GoRouteData.$location(
    '/capture',
    queryParams: {if (_self.accountId != null) 'account-id': _self.accountId},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $importWizardRoute => GoRouteData.$route(
  path: '/import/new',
  hasOverriddenOnExit: false,
  factory: $ImportWizardRoute._fromState,
);

mixin $ImportWizardRoute on GoRouteData {
  static ImportWizardRoute _fromState(GoRouterState state) =>
      const ImportWizardRoute();

  @override
  String get location => GoRouteData.$location('/import/new');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $importBatchDetailRoute => GoRouteData.$route(
  path: '/import/batches/:batchId',
  hasOverriddenOnExit: false,
  factory: $ImportBatchDetailRoute._fromState,
);

mixin $ImportBatchDetailRoute on GoRouteData {
  static ImportBatchDetailRoute _fromState(GoRouterState state) =>
      ImportBatchDetailRoute(batchId: state.pathParameters['batchId']!);

  ImportBatchDetailRoute get _self => this as ImportBatchDetailRoute;

  @override
  String get location => GoRouteData.$location(
    '/import/batches/${Uri.encodeComponent(_self.batchId)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $moreRoute => GoRouteData.$route(
  path: '/more',
  hasOverriddenOnExit: false,
  factory: $MoreRoute._fromState,
  routes: [
    GoRouteData.$route(
      path: 'entry/:entryId',
      hasOverriddenOnExit: false,
      factory: $MoreEntryRoute._fromState,
    ),
  ],
);

mixin $MoreRoute on GoRouteData {
  static MoreRoute _fromState(GoRouterState state) => const MoreRoute();

  @override
  String get location => GoRouteData.$location('/more');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $MoreEntryRoute on GoRouteData {
  static MoreEntryRoute _fromState(GoRouterState state) =>
      MoreEntryRoute(entryId: state.pathParameters['entryId']!);

  MoreEntryRoute get _self => this as MoreEntryRoute;

  @override
  String get location => GoRouteData.$location(
    '/more/entry/${Uri.encodeComponent(_self.entryId)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}
