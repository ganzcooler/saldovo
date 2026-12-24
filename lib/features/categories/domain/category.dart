import 'package:freezed_annotation/freezed_annotation.dart';

part 'category.freezed.dart';

@freezed
abstract class Category with _$Category {
  const factory Category({
    required String id,
    required String name,
    required String nameKey,
    String? icon,
    String? color,
    DateTime? archivedAt,
  }) = _Category;
}
