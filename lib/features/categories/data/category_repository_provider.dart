import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_providers.dart';
import '../domain/category_repository.dart';
import 'drift_category_repository.dart';

part 'category_repository_provider.g.dart';

@Riverpod(keepAlive: true)
CategoryRepository categoryRepository(Ref ref) {
  return DriftCategoryRepository(ref.watch(appDatabaseProvider));
}
