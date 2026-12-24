// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'text_scale_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// App-level text-size preset from Mehr → Darstellung.
///
/// Delegates to the persisted appearance controller; the value applies
/// immediately and is persisted in `user_preferences`.

@ProviderFor(AppTextScalePreset)
final appTextScalePresetProvider = AppTextScalePresetProvider._();

/// App-level text-size preset from Mehr → Darstellung.
///
/// Delegates to the persisted appearance controller; the value applies
/// immediately and is persisted in `user_preferences`.
final class AppTextScalePresetProvider
    extends $NotifierProvider<AppTextScalePreset, double> {
  /// App-level text-size preset from Mehr → Darstellung.
  ///
  /// Delegates to the persisted appearance controller; the value applies
  /// immediately and is persisted in `user_preferences`.
  AppTextScalePresetProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appTextScalePresetProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appTextScalePresetHash();

  @$internal
  @override
  AppTextScalePreset create() => AppTextScalePreset();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$appTextScalePresetHash() =>
    r'f73dcc8d206026bcf5404d60ea40dfcb87b0a41a';

/// App-level text-size preset from Mehr → Darstellung.
///
/// Delegates to the persisted appearance controller; the value applies
/// immediately and is persisted in `user_preferences`.

abstract class _$AppTextScalePreset extends $Notifier<double> {
  double build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<double, double>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<double, double>,
              double,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
