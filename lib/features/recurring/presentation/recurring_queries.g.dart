// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recurring_queries.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Recurring rule management data with resolved names and derived sections.

@ProviderFor(recurringListData)
final recurringListDataProvider = RecurringListDataProvider._();

/// Recurring rule management data with resolved names and derived sections.

final class RecurringListDataProvider
    extends
        $FunctionalProvider<
          AsyncValue<RecurringListData>,
          RecurringListData,
          FutureOr<RecurringListData>
        >
    with
        $FutureModifier<RecurringListData>,
        $FutureProvider<RecurringListData> {
  /// Recurring rule management data with resolved names and derived sections.
  RecurringListDataProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'recurringListDataProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recurringListDataHash();

  @$internal
  @override
  $FutureProviderElement<RecurringListData> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RecurringListData> create(Ref ref) {
    return recurringListData(ref);
  }
}

String _$recurringListDataHash() => r'395500ac582260799d0181d71037e6a2666127b3';

/// Accounts and categories needed to create a rule.

@ProviderFor(recurringCreateData)
final recurringCreateDataProvider = RecurringCreateDataProvider._();

/// Accounts and categories needed to create a rule.

final class RecurringCreateDataProvider
    extends
        $FunctionalProvider<
          AsyncValue<RecurringFormData>,
          RecurringFormData,
          FutureOr<RecurringFormData>
        >
    with
        $FutureModifier<RecurringFormData>,
        $FutureProvider<RecurringFormData> {
  /// Accounts and categories needed to create a rule.
  RecurringCreateDataProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'recurringCreateDataProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recurringCreateDataHash();

  @$internal
  @override
  $FutureProviderElement<RecurringFormData> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RecurringFormData> create(Ref ref) {
    return recurringCreateData(ref);
  }
}

String _$recurringCreateDataHash() =>
    r'ce9f2c9a85b102443aa4f54dfbb6169bb337c1ad';

/// Accounts, categories and the rule to edit.

@ProviderFor(recurringEditData)
final recurringEditDataProvider = RecurringEditDataFamily._();

/// Accounts, categories and the rule to edit.

final class RecurringEditDataProvider
    extends
        $FunctionalProvider<
          AsyncValue<RecurringFormData>,
          RecurringFormData,
          FutureOr<RecurringFormData>
        >
    with
        $FutureModifier<RecurringFormData>,
        $FutureProvider<RecurringFormData> {
  /// Accounts, categories and the rule to edit.
  RecurringEditDataProvider._({
    required RecurringEditDataFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'recurringEditDataProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recurringEditDataHash();

  @override
  String toString() {
    return r'recurringEditDataProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<RecurringFormData> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RecurringFormData> create(Ref ref) {
    final argument = this.argument as String;
    return recurringEditData(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecurringEditDataProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recurringEditDataHash() => r'c892c85af0e19cc53593f651c31b1509a39e06b3';

/// Accounts, categories and the rule to edit.

final class RecurringEditDataFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<RecurringFormData>, String> {
  RecurringEditDataFamily._()
    : super(
        retry: _noRetry,
        name: r'recurringEditDataProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Accounts, categories and the rule to edit.

  RecurringEditDataProvider call(String ruleId) =>
      RecurringEditDataProvider._(argument: ruleId, from: this);

  @override
  String toString() => r'recurringEditDataProvider';
}
