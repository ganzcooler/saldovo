/// Pure budget progress calculations shared by repositories and presentation.
///
/// Money values are integer cents. Percent values are whole numbers rounded
/// half away from zero and never clamped; negative consumption is allowed.
int budgetRemainingCents({
  required int budgetCents,
  required int consumptionCents,
}) {
  return budgetCents - consumptionCents;
}

int budgetPercent({required int budgetCents, required int consumptionCents}) {
  if (budgetCents <= 0) {
    throw ArgumentError.value(budgetCents, 'budgetCents', 'must be positive');
  }
  final BigInt numerator = BigInt.from(consumptionCents) * BigInt.from(100);
  final BigInt denominator = BigInt.from(budgetCents);
  final BigInt rounded =
      (numerator.abs() * BigInt.two + denominator) ~/
      (denominator * BigInt.two);
  final int value = rounded.toInt();
  return numerator.isNegative ? -value : value;
}

bool isBudgetOver({required int budgetCents, required int consumptionCents}) {
  return consumptionCents > budgetCents;
}

/// Progress bar fill between 0 and 1; negative consumption is empty and
/// anything at or above the budget is full.
double budgetBarFraction({
  required int budgetCents,
  required int consumptionCents,
}) {
  if (budgetCents <= 0 || consumptionCents <= 0) {
    return 0;
  }
  if (consumptionCents >= budgetCents) {
    return 1;
  }
  return consumptionCents / budgetCents;
}
