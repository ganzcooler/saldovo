import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/time/wall_clock.dart';
import '../../domain/budget.dart';

extension BudgetRowMapper on BudgetRow {
  Budget toDomain() {
    return Budget(
      id: id,
      categoryId: categoryId,
      amountCents: amountCents,
      effectiveMonth: effectiveMonth,
      deletedAt: deletedAt == null ? null : WallClock.parseUtc(deletedAt!),
    );
  }
}

extension BudgetDomainMapper on Budget {
  BudgetsCompanion toCompanion() {
    return BudgetsCompanion(
      id: Value(id),
      categoryId: Value(categoryId),
      amountCents: Value(amountCents),
      effectiveMonth: Value(effectiveMonth),
      deletedAt: Value(
        deletedAt == null ? null : WallClock.formatUtc(deletedAt!),
      ),
    );
  }
}
