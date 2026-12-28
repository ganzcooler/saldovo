# Ledger-only balances with adjustment transactions

We do not store an account balance or a separate opening-balance field. An account's opening balance, when it has one, is its first balance-adjustment transaction, and every later reconciliation adds another balance adjustment. The balance is always the sum of the ledger, which keeps historical net worth correct and avoids drift between a stored balance and the transactions.

## Considered Options

- **Opening-balance field plus adjustment transactions:** two mechanisms; easier to display a starting value, but the field and the ledger can diverge.
- **Stored balance:** fastest reads, but every write path must maintain it and a crash or bug can silently corrupt the balance.
- **Editing the opening balance during reconciliation:** rewrites history, so past monthly reports change retroactively; reconciliation therefore appends an adjustment instead. Balance adjustments are editable only in a restricted v1 correction form (amount, date, note); title, account, and type stay fixed, category and payee remain empty, and adjustments cannot be deleted. Editing still accepts the same retroactive-report effect.

## Consequences

- Balance adjustments affect net worth but are excluded from cashflow, income, and expenses. The monthly report shows them separately so that `wealth delta = cashflow + balance adjustments`.
- The first adjustment is labeled "Anfangsbestand" in the UI; reconciliation adjustments are labeled "Saldenabgleich".
- Opening balances and reconciliation adjustments are editable in v1 only in amount, date, and note. Editing changes historical balances and past monthly reports retroactively; there is no audit trail. Reconciliation itself always appends a new adjustment rather than rewriting the opening balance, and adjustments are never deleted.
