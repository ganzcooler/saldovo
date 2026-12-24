// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'budget_queries.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(budgetManagementData)
final budgetManagementDataProvider = BudgetManagementDataFamily._();

final class BudgetManagementDataProvider
    extends
        $FunctionalProvider<
          AsyncValue<BudgetManagementData>,
          BudgetManagementData,
          FutureOr<BudgetManagementData>
        >
    with
        $FutureModifier<BudgetManagementData>,
        $FutureProvider<BudgetManagementData> {
  BudgetManagementDataProvider._({
    required BudgetManagementDataFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'budgetManagementDataProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$budgetManagementDataHash();

  @override
  String toString() {
    return r'budgetManagementDataProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<BudgetManagementData> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<BudgetManagementData> create(Ref ref) {
    final argument = this.argument as String;
    return budgetManagementData(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is BudgetManagementDataProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$budgetManagementDataHash() =>
    r'bb677377f2c3e9fbef7a1a6ca2bd50832137d457';

final class BudgetManagementDataFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<BudgetManagementData>, String> {
  BudgetManagementDataFamily._()
    : super(
        retry: _noRetry,
        name: r'budgetManagementDataProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  BudgetManagementDataProvider call(String month) =>
      BudgetManagementDataProvider._(argument: month, from: this);

  @override
  String toString() => r'budgetManagementDataProvider';
}
