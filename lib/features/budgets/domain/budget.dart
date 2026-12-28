import 'package:freezed_annotation/freezed_annotation.dart';

part 'budget.freezed.dart';

/// One standing budget version for a category.
@freezed
abstract class Budget with _$Budget {
  const factory Budget({
    required String id,
    required String categoryId,
    required int amountCents,
    required String effectiveMonth,
    DateTime? deletedAt,
  }) = _Budget;
}
