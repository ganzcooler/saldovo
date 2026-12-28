// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capture_queries.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Aggregated active booking history for capture suggestions and defaults.

@ProviderFor(captureHistory)
final captureHistoryProvider = CaptureHistoryProvider._();

/// Aggregated active booking history for capture suggestions and defaults.

final class CaptureHistoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<CaptureHistoryEntry>>,
          List<CaptureHistoryEntry>,
          FutureOr<List<CaptureHistoryEntry>>
        >
    with
        $FutureModifier<List<CaptureHistoryEntry>>,
        $FutureProvider<List<CaptureHistoryEntry>> {
  /// Aggregated active booking history for capture suggestions and defaults.
  CaptureHistoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'captureHistoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$captureHistoryHash();

  @$internal
  @override
  $FutureProviderElement<List<CaptureHistoryEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<CaptureHistoryEntry>> create(Ref ref) {
    return captureHistory(ref);
  }
}

String _$captureHistoryHash() => r'a8c55b9f199a09f877c65c2a6c84c2a94153305d';

@ProviderFor(captureData)
final captureDataProvider = CaptureDataProvider._();

final class CaptureDataProvider
    extends
        $FunctionalProvider<
          AsyncValue<CaptureData>,
          CaptureData,
          FutureOr<CaptureData>
        >
    with $FutureModifier<CaptureData>, $FutureProvider<CaptureData> {
  CaptureDataProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'captureDataProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$captureDataHash();

  @$internal
  @override
  $FutureProviderElement<CaptureData> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CaptureData> create(Ref ref) {
    return captureData(ref);
  }
}

String _$captureDataHash() => r'e0098b0856a791a0505a255ba5f98480d1eea1db';
