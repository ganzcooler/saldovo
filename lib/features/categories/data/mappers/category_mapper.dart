import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/time/wall_clock.dart';
import '../../domain/category.dart';

extension CategoryRowMapper on CategoryRow {
  Category toDomain() {
    return Category(
      id: id,
      name: name,
      icon: icon,
      color: color,
      archivedAt: archivedAt == null ? null : WallClock.parseUtc(archivedAt!),
    );
  }
}

extension CategoryDomainMapper on Category {
  CategoriesCompanion toCompanion({required String nameKey}) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      nameKey: Value(nameKey),
      icon: Value(icon),
      color: Value(color),
      archivedAt: Value(
        archivedAt == null ? null : WallClock.formatUtc(archivedAt!),
      ),
    );
  }
}
