// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'monthly_report_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loads and caches one monthly report. Dependencies watch ledger, budget and
/// category revisions so data changes invalidate cached months.

@ProviderFor(monthlyReport)
final monthlyReportProvider = MonthlyReportFamily._();

/// Loads and caches one monthly report. Dependencies watch ledger, budget and
/// category revisions so data changes invalidate cached months.

final class MonthlyReportProvider
    extends
        $FunctionalProvider<
          AsyncValue<MonthlyReport>,
          MonthlyReport,
          FutureOr<MonthlyReport>
        >
    with $FutureModifier<MonthlyReport>, $FutureProvider<MonthlyReport> {
  /// Loads and caches one monthly report. Dependencies watch ledger, budget and
  /// category revisions so data changes invalidate cached months.
  MonthlyReportProvider._({
    required MonthlyReportFamily super.from,
    required MonthlyReportQuery super.argument,
  }) : super(
         retry: _noRetry,
         name: r'monthlyReportProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$monthlyReportHash();

  @override
  String toString() {
    return r'monthlyReportProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<MonthlyReport> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<MonthlyReport> create(Ref ref) {
    final argument = this.argument as MonthlyReportQuery;
    return monthlyReport(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MonthlyReportProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$monthlyReportHash() => r'c239e8e28bd598675de232db24456348450bb26b';

/// Loads and caches one monthly report. Dependencies watch ledger, budget and
/// category revisions so data changes invalidate cached months.

final class MonthlyReportFamily extends $Family
    with
        $FunctionalFamilyOverride<FutureOr<MonthlyReport>, MonthlyReportQuery> {
  MonthlyReportFamily._()
    : super(
        retry: _noRetry,
        name: r'monthlyReportProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// Loads and caches one monthly report. Dependencies watch ledger, budget and
  /// category revisions so data changes invalidate cached months.

  MonthlyReportProvider call(MonthlyReportQuery query) =>
      MonthlyReportProvider._(argument: query, from: this);

  @override
  String toString() => r'monthlyReportProvider';
}
