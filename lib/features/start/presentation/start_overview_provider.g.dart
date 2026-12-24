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
        retry: null,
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

String _$startOverviewHash() => r'1cff96a31474ebb1faf874e9b34aa8800c7b359f';
