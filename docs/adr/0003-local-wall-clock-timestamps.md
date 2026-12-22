# Local wall-clock timestamps

`occurred_at` is stored as a local wall-clock date and time with minute precision, without timezone conversion. The local date determines the calendar month for budgets and reports; this keeps a transaction in the month the user intended even if the device timezone changes later. Future-dated transactions are not allowed.

We also keep no audit timestamps: there is no `created_at` or `updated_at`. UUIDv7 identifiers encode creation order, so the transaction list can sort by `occurred_at DESC, id DESC`. `deleted_at` and `archived_at` remain because they implement soft delete and archive behavior, not audit history.

## Considered Options

- **UTC instant plus stored offset:** correct for future multi-device sync, but adds fields and conversion rules for a local-only v1.
- **UTC instant alone:** can move a transaction into the previous or next month when the device timezone changes.
- **`created_at`/`updated_at`:** useful for audit and sync conflict resolution, but explicitly out of scope; they can be added with a migration when sync is built.

## Consequences

- A future sync implementation will need to add a timezone/offset or an `updated_at` field and migrate existing data.
- Recurrence rules must handle month-end and leap-year dates as local calendar rules (Ticket 19).
- Sorting by `occurred_at` then UUIDv7 gives deterministic order without an audit column.
