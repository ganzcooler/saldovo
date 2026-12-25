// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'budgets_screen.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Local clock for budget management; overridable in tests/E2E journeys.

@ProviderFor(budgetsClock)
final budgetsClockProvider = BudgetsClockProvider._();

/// Local clock for budget management; overridable in tests/E2E journeys.

final class BudgetsClockProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  /// Local clock for budget management; overridable in tests/E2E journeys.
  BudgetsClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'budgetsClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$budgetsClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return budgetsClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$budgetsClockHash() => r'deed21d88ee7d509751285370e87241c0139484b';
