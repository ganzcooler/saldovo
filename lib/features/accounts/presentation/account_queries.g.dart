// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_queries.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// All accounts, including archived ones, in repository order.

@ProviderFor(allAccounts)
final allAccountsProvider = AllAccountsProvider._();

/// All accounts, including archived ones, in repository order.

final class AllAccountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Account>>,
          List<Account>,
          FutureOr<List<Account>>
        >
    with $FutureModifier<List<Account>>, $FutureProvider<List<Account>> {
  /// All accounts, including archived ones, in repository order.
  AllAccountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'allAccountsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$allAccountsHash();

  @$internal
  @override
  $FutureProviderElement<List<Account>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Account>> create(Ref ref) {
    return allAccounts(ref);
  }
}

String _$allAccountsHash() => r'2799270758e46a64184b067ba093b8466e4d02ba';

/// Active accounts available for pickers and capture.

@ProviderFor(activeAccounts)
final activeAccountsProvider = ActiveAccountsProvider._();

/// Active accounts available for pickers and capture.

final class ActiveAccountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Account>>,
          List<Account>,
          FutureOr<List<Account>>
        >
    with $FutureModifier<List<Account>>, $FutureProvider<List<Account>> {
  /// Active accounts available for pickers and capture.
  ActiveAccountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeAccountsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeAccountsHash();

  @$internal
  @override
  $FutureProviderElement<List<Account>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Account>> create(Ref ref) {
    return activeAccounts(ref);
  }
}

String _$activeAccountsHash() => r'dfa635c0a67e7553bdb93821ee75d9d51bf44db9';

/// Current signed balances for all accounts, computed from the ledger.

@ProviderFor(accountBalances)
final accountBalancesProvider = AccountBalancesProvider._();

/// Current signed balances for all accounts, computed from the ledger.

final class AccountBalancesProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, int>>,
          Map<String, int>,
          FutureOr<Map<String, int>>
        >
    with $FutureModifier<Map<String, int>>, $FutureProvider<Map<String, int>> {
  /// Current signed balances for all accounts, computed from the ledger.
  AccountBalancesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountBalancesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountBalancesHash();

  @$internal
  @override
  $FutureProviderElement<Map<String, int>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<String, int>> create(Ref ref) {
    return accountBalances(ref);
  }
}

String _$accountBalancesHash() => r'256c935329849d17f65a30f6e389a1b782f1e6f6';
