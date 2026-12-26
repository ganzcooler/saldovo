// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'budget_revision.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Monotonic revision bumped after budget versions are created, changed or
/// deleted so derived screens (e.g. the monthly report) recompute.

@ProviderFor(BudgetsRevision)
final budgetsRevisionProvider = BudgetsRevisionProvider._();

/// Monotonic revision bumped after budget versions are created, changed or
/// deleted so derived screens (e.g. the monthly report) recompute.
final class BudgetsRevisionProvider
    extends $NotifierProvider<BudgetsRevision, int> {
  /// Monotonic revision bumped after budget versions are created, changed or
  /// deleted so derived screens (e.g. the monthly report) recompute.
  BudgetsRevisionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'budgetsRevisionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$budgetsRevisionHash();

  @$internal
  @override
  BudgetsRevision create() => BudgetsRevision();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$budgetsRevisionHash() => r'f348ca92149cb34221f4210a27ab261713858791';

/// Monotonic revision bumped after budget versions are created, changed or
/// deleted so derived screens (e.g. the monthly report) recompute.

abstract class _$BudgetsRevision extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
