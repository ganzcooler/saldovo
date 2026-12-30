// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'accounts_action_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(AccountsActionController)
final accountsActionControllerProvider = AccountsActionControllerProvider._();

final class AccountsActionControllerProvider
    extends $NotifierProvider<AccountsActionController, AccountsActionState> {
  AccountsActionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountsActionControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountsActionControllerHash();

  @$internal
  @override
  AccountsActionController create() => AccountsActionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountsActionState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountsActionState>(value),
    );
  }
}

String _$accountsActionControllerHash() =>
    r'93c25eda1ff397c2623ddd0549ad3f55c781b64d';

abstract class _$AccountsActionController
    extends $Notifier<AccountsActionState> {
  AccountsActionState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AccountsActionState, AccountsActionState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AccountsActionState, AccountsActionState>,
              AccountsActionState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
