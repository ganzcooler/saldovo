import '../../../core/errors/app_failure.dart';
import 'category.dart';
import 'category_icons.dart';
import 'category_palette.dart';

/// Normalizes repository-owned fields and enforces category domain rules.
Category normalizeAndValidateCategory(Category category) {
  if (category.name.trim().isEmpty) {
    throw const ValidationFailure(field: 'name');
  }
  if (category.icon != null && !CategoryIcons.contains(category.icon)) {
    throw const ValidationFailure(field: 'icon');
  }
  final String? color = category.color;
  if (color == null) {
    return category;
  }
  final String normalizedColor = color.toUpperCase();
  if (!CategoryPalette.colors.contains(normalizedColor)) {
    throw const ValidationFailure(field: 'color');
  }
  return category.copyWith(color: normalizedColor);
}
