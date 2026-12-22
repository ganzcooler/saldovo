# Standing category budgets with effective-month history

A budget is a standing amount per category that applies until changed, not a record created for each month. Users set one amount per category; consumption is evaluated per calendar month and resets, while the amount persists. To keep past monthly reports stable, each change is stored as an effective-dated version keyed by the month it takes effect; the UI only ever manages the current amount. Deleting a budget soft-deletes all of its versions, so it disappears from past reports too.

## Considered Options

- **Per-month budget records with a copy-forward action:** explicit and easy to report, but forces monthly maintenance, reintroduces templates/copy semantics, and does not match the user's mental model of a standing category budget.
- **One mutable amount per category, applied retroactively to all months:** simplest schema, but changing the budget silently rewrites past monthly reports.
- **Monthly snapshots at month close:** preserves history without versions, but needs a rollover job and still stores a record per month; late app opens complicate the snapshot.

## Consequences

- `budgets` stores `category_id`, `amount_cents`, `effective_month` (`YYYY-MM`), and `deleted_at`; the effective budget for a month is the latest active version with `effective_month <= month`.
- A change in the current month updates that month's version or inserts a new one; it applies to the whole current month and onward. There is no UI to edit past months directly.
- Deleting a budget removes all versions, including their historical effect; re-adding starts a new history in the current month.
- Archived categories keep existing budget versions but cannot get new ones.
- No rollover, no monthly templates, no monthly adjustment prompts.
