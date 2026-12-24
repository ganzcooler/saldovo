// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'text_scale_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// App-level text-size preset from Mehr → Darstellung.
///
/// Persistence is added with Ticket 02; the default is 1.0.

@ProviderFor(AppTextScalePreset)
final appTextScalePresetProvider = AppTextScalePresetProvider._();

/// App-level text-size preset from Mehr → Darstellung.
///
/// Persistence is added with Ticket 02; the default is 1.0.
final class AppTextScalePresetProvider
    extends $NotifierProvider<AppTextScalePreset, double> {
  /// App-level text-size preset from Mehr → Darstellung.
  ///
  /// Persistence is added with Ticket 02; the default is 1.0.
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
    r'd025945de8348b5efdbc8a4d30eb2010116001e3';

/// App-level text-size preset from Mehr → Darstellung.
///
/// Persistence is added with Ticket 02; the default is 1.0.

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
