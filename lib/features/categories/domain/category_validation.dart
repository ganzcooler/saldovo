import '../../../core/errors/app_failure.dart';
import 'category.dart';

/// Normalizes repository-owned fields and enforces category domain rules.
Category normalizeAndValidateCategory(Category category) {
  if (category.name.trim().isEmpty) {
    throw const ValidationFailure(field: 'name');
  }
  return category;
}
