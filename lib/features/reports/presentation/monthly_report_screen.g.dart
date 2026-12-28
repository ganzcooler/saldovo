// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'monthly_report_screen.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Local clock for the monthly report; overridable in tests/E2E journeys.

@ProviderFor(monthlyReportClock)
final monthlyReportClockProvider = MonthlyReportClockProvider._();

/// Local clock for the monthly report; overridable in tests/E2E journeys.

final class MonthlyReportClockProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  /// Local clock for the monthly report; overridable in tests/E2E journeys.
  MonthlyReportClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'monthlyReportClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$monthlyReportClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return monthlyReportClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$monthlyReportClockHash() =>
    r'2a82881df71650110860d7b06abf2c6cf32d3b64';
