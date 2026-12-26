import 'dart:async';

import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/budgets/domain/budget.dart';
import 'package:saldovo/features/budgets/domain/budget_repository.dart';

/// Test wrapper around a [BudgetRepository] with switchable failures.
class ControllableBudgetRepository implements BudgetRepository {
  ControllableBudgetRepository(this.delegate);

  final BudgetRepository delegate;
  bool failLoad = false;
  bool failSetCurrent = false;
  bool failDelete = false;
  Completer<void>? setCurrentGate;
  Completer<void>? deleteGate;

  @override
  Future<Budget?> effectiveForMonth({
    required String categoryId,
    required String month,
  }) => delegate.effectiveForMonth(categoryId: categoryId, month: month);

  @override
  Future<List<Budget>> effectiveBudgetsForMonth(String month) {
    if (failLoad) {
      return Future<List<Budget>>.error(const StorageFailure());
    }
    return delegate.effectiveBudgetsForMonth(month);
  }

  @override
  Future<List<Budget>> activeVersionsForCategory(String categoryId) {
    return delegate.activeVersionsForCategory(categoryId);
  }

  @override
  Future<int> consumptionForMonth({
    required String categoryId,
    required String month,
  }) {
    if (failLoad) {
      return Future<int>.error(const StorageFailure());
    }
    return delegate.consumptionForMonth(categoryId: categoryId, month: month);
  }

  @override
  Future<Map<String, int>> consumptionsForMonth({
    required String month,
    required Iterable<String> categoryIds,
  }) {
    if (failLoad) {
      return Future<Map<String, int>>.error(const StorageFailure());
    }
    return delegate.consumptionsForMonth(
      month: month,
      categoryIds: categoryIds,
    );
  }

  @override
  Future<void> insert(Budget budget) => delegate.insert(budget);

  @override
  Future<Budget> setCurrentAmount({
    required String categoryId,
    required int amountCents,
    required DateTime now,
  }) async {
    if (failSetCurrent) {
      throw const StorageFailure();
    }
    final Completer<void>? gate = setCurrentGate;
    if (gate != null) {
      await gate.future;
    }
    return delegate.setCurrentAmount(
      categoryId: categoryId,
      amountCents: amountCents,
      now: now,
    );
  }

  @override
  Future<void> softDeleteVersions({
    required String categoryId,
    required DateTime deletedAt,
  }) async {
    if (failDelete) {
      throw const StorageFailure();
    }
    final Completer<void>? gate = deleteGate;
    if (gate != null) {
      await gate.future;
    }
    await delegate.softDeleteVersions(
      categoryId: categoryId,
      deletedAt: deletedAt,
    );
  }
}
