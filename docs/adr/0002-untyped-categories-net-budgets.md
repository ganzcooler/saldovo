# Untyped categories with net budget consumption

Categories are flat labels without an expense/income type; the same category can be used on either transaction type. Budget consumption is expenses minus income for the category and month, so a refund recorded as income in the original category reduces the budget. Global expense and income totals stay gross, because netting them while also counting the refund as income would double-count it.

## Considered Options

- **Typed categories with expenses-only budgets:** clearer defaults, but refunds cannot offset their original category without a separate refund type or link.
- **Separate refund type/link:** more precise, but adds a fifth transaction type and matching UI for a v1 that is deliberately single-entry.
- **Netting global expenses:** would make the cashflow calculation inconsistent unless refunds were excluded from income, which then requires a refund classifier.

## Consequences

- Any income assigned to a budgeted category offsets that budget, including salary if the user puts it there. The UI suggests categories with expenses for budgets but does not enforce a type.
- Category reports show expenses, income, and net; budget consumption uses net. Global reports remain gross.
- Budget consumption can be negative and is shown as a credit rather than clamped to zero.
