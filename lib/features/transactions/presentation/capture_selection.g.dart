// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capture_selection.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Account preselected for the current capture modal session.

@ProviderFor(CaptureSelection)
final captureSelectionProvider = CaptureSelectionProvider._();

/// Account preselected for the current capture modal session.
final class CaptureSelectionProvider
    extends $NotifierProvider<CaptureSelection, String?> {
  /// Account preselected for the current capture modal session.
  CaptureSelectionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'captureSelectionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$captureSelectionHash();

  @$internal
  @override
  CaptureSelection create() => CaptureSelection();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$captureSelectionHash() => r'e6025f408090ea96ac5ee0fc691ca51f9e27c111';

/// Account preselected for the current capture modal session.

abstract class _$CaptureSelection extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
