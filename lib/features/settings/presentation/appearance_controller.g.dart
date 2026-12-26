// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'appearance_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(AppearanceController)
final appearanceControllerProvider = AppearanceControllerProvider._();

final class AppearanceControllerProvider
    extends $NotifierProvider<AppearanceController, AppearanceState> {
  AppearanceControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appearanceControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appearanceControllerHash();

  @$internal
  @override
  AppearanceController create() => AppearanceController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppearanceState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppearanceState>(value),
    );
  }
}

String _$appearanceControllerHash() =>
    r'277656f6a2547867ecaaef2263de898849ba65ee';

abstract class _$AppearanceController extends $Notifier<AppearanceState> {
  AppearanceState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AppearanceState, AppearanceState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppearanceState, AppearanceState>,
              AppearanceState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
