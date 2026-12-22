# Recurring rules catch up on open and never regenerate an occurrence

Recurring rules materialize due occurrences as normal transactions during catch-up when the app starts or resumes, not through an exact background scheduler. Each generated transaction is tied to its rule and occurrence date by a unique pair that includes soft-deleted rows, so deleting a generated transaction is a durable user decision and a later catch-up can never silently recreate it.

## Considered Options

- **Background scheduler / exact notifications:** would require platform workers and still could not guarantee execution on Android without special battery permissions; not the source of truth.
- **Due-confirmation mode:** works for review-heavy budgets, but contradicts Saldovo's catch-up auto-entry flow and adds a second pending state to manage.
- **Unique `(recurring_rule_id, occurrence_date)` only for active transactions:** matches the other soft-delete unique indexes, but would let a deleted generated transaction reappear on the next app start.
- **Catch up only the latest missed occurrence:** avoids bursts, but silently drops real transactions and makes balances wrong after the app was not opened for a while.

## Consequences

- `RecurringRule` carries `next_due_date` and `last_handled_date`; catch-up inserts each due occurrence and advances both in one transaction per rule.
- Skipped occurrences also advance `last_handled_date`, so no separate exception/skip table is needed.
- Editing a rule or schedule only affects future unhandled occurrences; already generated transactions stay untouched.
- The uniqueness rule for recurring occurrences is deliberately not partial on `deleted_at IS NULL`, unlike other active-row indexes.
- Restoring a backup replaces rules and generated transactions together and then runs catch-up under the restored rules.
