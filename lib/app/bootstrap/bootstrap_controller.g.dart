// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bootstrap_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Opens and migrates the database in the background and hydrates persisted
/// preferences before the shell becomes ready.

@ProviderFor(BootstrapController)
final bootstrapControllerProvider = BootstrapControllerProvider._();

/// Opens and migrates the database in the background and hydrates persisted
/// preferences before the shell becomes ready.
final class BootstrapControllerProvider
    extends $NotifierProvider<BootstrapController, BootstrapState> {
  /// Opens and migrates the database in the background and hydrates persisted
  /// preferences before the shell becomes ready.
  BootstrapControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bootstrapControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bootstrapControllerHash();

  @$internal
  @override
  BootstrapController create() => BootstrapController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BootstrapState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BootstrapState>(value),
    );
  }
}

String _$bootstrapControllerHash() =>
    r'9f7f7deca6b2857c8e9ee51798a8027132b8cd10';

/// Opens and migrates the database in the background and hydrates persisted
/// preferences before the shell becomes ready.

abstract class _$BootstrapController extends $Notifier<BootstrapState> {
  BootstrapState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BootstrapState, BootstrapState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BootstrapState, BootstrapState>,
              BootstrapState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
