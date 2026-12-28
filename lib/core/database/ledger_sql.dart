/// SQL expression for a transaction row's signed delta on its source account.
///
/// Expenses and outgoing transfers reduce the account; income and signed
/// adjustments increase it. `type`/`amount_cents` may be prefixed with
/// [alias] when the query joins multiple tables.
String sourceAccountDeltaExpression(String alias) {
  final String prefix = alias.isEmpty ? '' : '$alias.';
  return 'CASE WHEN ${prefix}type IN (\'expense\',\'transfer\') '
      'THEN -${prefix}amount_cents ELSE ${prefix}amount_cents END';
}
