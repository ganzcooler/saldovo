// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category_queries.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// All categories, including archived ones.

@ProviderFor(allCategories)
final allCategoriesProvider = AllCategoriesProvider._();

/// All categories, including archived ones.

final class AllCategoriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Category>>,
          List<Category>,
          FutureOr<List<Category>>
        >
    with $FutureModifier<List<Category>>, $FutureProvider<List<Category>> {
  /// All categories, including archived ones.
  AllCategoriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'allCategoriesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$allCategoriesHash();

  @$internal
  @override
  $FutureProviderElement<List<Category>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Category>> create(Ref ref) {
    return allCategories(ref);
  }
}

String _$allCategoriesHash() => r'c7035712923d2b424f86181eddd49dc9c3a59dda';

/// Active categories available for pickers and new budgets.

@ProviderFor(activeCategories)
final activeCategoriesProvider = ActiveCategoriesProvider._();

/// Active categories available for pickers and new budgets.

final class ActiveCategoriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Category>>,
          List<Category>,
          FutureOr<List<Category>>
        >
    with $FutureModifier<List<Category>>, $FutureProvider<List<Category>> {
  /// Active categories available for pickers and new budgets.
  ActiveCategoriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'activeCategoriesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeCategoriesHash();

  @$internal
  @override
  $FutureProviderElement<List<Category>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Category>> create(Ref ref) {
    return activeCategories(ref);
  }
}

String _$activeCategoriesHash() => r'2ce12bd3b50e2acaf57a6e1e6efb6e4e3d6db1ac';
