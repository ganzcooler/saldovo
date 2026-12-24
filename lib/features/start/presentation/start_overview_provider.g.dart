// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'start_overview_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(startOverview)
final startOverviewProvider = StartOverviewProvider._();

final class StartOverviewProvider
    extends
        $FunctionalProvider<
          AsyncValue<StartOverview>,
          StartOverview,
          FutureOr<StartOverview>
        >
    with $FutureModifier<StartOverview>, $FutureProvider<StartOverview> {
  StartOverviewProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'startOverviewProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$startOverviewHash();

  @$internal
  @override
  $FutureProviderElement<StartOverview> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<StartOverview> create(Ref ref) {
    return startOverview(ref);
  }
}

String _$startOverviewHash() => r'c4912c7c90447b21f3c76342c313a40a2b79c961';
