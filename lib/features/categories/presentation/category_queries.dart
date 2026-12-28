import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/category_repository_provider.dart';
import '../domain/category.dart';

part 'category_queries.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

/// All categories, including archived ones.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<List<Category>> allCategories(Ref ref) {
  return ref.watch(categoryRepositoryProvider).getAll();
}

/// Active categories available for pickers and new budgets.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<List<Category>> activeCategories(Ref ref) async {
  final List<Category> categories = await ref.watch(
    allCategoriesProvider.future,
  );
  return categories
      .where((Category category) => category.archivedAt == null)
      .toList(growable: false);
}
