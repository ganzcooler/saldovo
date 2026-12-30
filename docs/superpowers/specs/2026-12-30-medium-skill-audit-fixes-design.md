# Medium Skill Audit Fixes — Design

**Date:** 2026-12-30

## Intent and Why

A read-only audit of Saldovo against the installed official Flutter and Dart
agent skills found four medium-severity deviations. This change fixes those
four deviations without changing the product behavior, schema, UI copy, or
platform security guarantees. The result should make the codebase conform to
the skill guidance while preserving the project's existing architecture
(Riverpod, Drift, go_router, generated files committed, local-only Android
app).

## Goals

1. Remove repository I/O and multi-step orchestration from
   `transactions_screen.dart`, `accounts_screen.dart`, and
   `onboarding_welcome_screen.dart` by moving it into Riverpod controllers.
2. Constrain primary screen content width on wide displays and make the Start
   account grid adapt to available width instead of always using two columns.
3. Stop catching `Error` subtypes / all `Object`s broadly; remove explicit
   `ArgumentError` catches in backup crypto and enforce
   `avoid_catching_errors` in static analysis.
4. Document the intentional use of the modern `integration_test` runner with
   `flutter test` instead of the skill's legacy `flutter_driver` setup.

## Non-Goals

- No fixes for low-severity audit findings (doc-comment style, unused JSON
  codegen dependencies, path micro-optimizations, coverage tooling, etc.).
- No new runtime or dev dependencies.
- No legacy `flutter_driver` / `test_driver/` integration.
- No changes to `skills-lock.json` or the installed skill files.
- No product behavior changes, new features, or UI redesign.

## Constraints

- Flutter pinned to 3.50.4 in `.fvmrc`; Dart SDK constraint `^3.14.4`.
- `tool/ci.sh fast` is the host verification gate; device E2E remains
  optional/unchanged.
- Generated `*.g.dart` and `*.freezed.dart` files are committed.
- Architecture rules in `test/architecture/layer_rules_test.dart` must stay
  green: domain stays Flutter/Drift-free; presentation never imports Drift.
- German UI strings stay in `app_de.arb`; no hardcoded user-facing strings.
- Release manifest keeps no `INTERNET` permission; no networking code.
- Preserve existing error semantics for users: expected exceptions still show
  typed German failures; programming `Error`s are allowed to reach global
  handlers.

## Approaches Considered

### 1. Architecture orchestration

- **A (chosen):** Move the identified orchestration into feature-local
  Riverpod controllers (`OnboardingController`, `AccountsActionController`,
  `TransactionsController`) using the existing `@Riverpod` / `freezed`
  conventions; screens remain views plus focus, scroll, navigation, dialogs,
  and snackbars.
- **B:** Leave logic in widgets and document an exception. Rejected: the
  audit's medium finding is real and the repo already has controller
  precedent (`AppearanceController`, `AppLockController`).
- **C:** Adopt `ChangeNotifier`/MVVM literally. Rejected: contradicts ADR 0005
  and existing Riverpod patterns.

### 2. Responsive layout

- **A (chosen):** Add a global `SaldovoSizes.screenMaxWidth` (640 dp),
  center/cap the `AppScreenScaffold` body, and make `_AccountsGrid` compute
  columns from available width with a 140 dp minimum card width and max 4
  columns.
- **B:** Add per-screen constraints case by case. Rejected: duplicated
  behavior and easy to miss new screens; the shared scaffold is the right
  boundary.
- **C:** Leave layout unchanged. Rejected: does not address the audit.

### 3. Error handling

- **A (chosen):** Remove the two `on ArgumentError` catches in backup crypto,
  enable `avoid_catching_errors`, and narrow broad `on Object`/bare catches to
  `on Exception`/specific types. Keep catch-all only at isolate protocol
  entrypoints (where an uncaught error would otherwise hang the parent), with
  explicit `// ignore: avoid_catching_errors` and a reason comment.
- **B:** Only fix `backup_crypto.dart` and disable/ignore the lint. Rejected:
  leaves the systematic pattern and does not satisfy the skill.
- **C:** Catch `Object` everywhere but suppress the lint. Rejected: hides
  programming errors and keeps the root problem.

### 4. Integration test workflow

- **A (chosen):** Keep the modern `integration_test` + `flutter test`
  runner and document the deliberate deviation in
  `docs/release-checklist.md` and a comment in
  `integration_test/support/journey_harness.dart`.
- **B:** Add `enableFlutterDriverExtension()` and
  `test_driver/integration_test.dart` for strict skill alignment. Rejected:
  legacy workflow, unnecessary duplicate runtime path, and risks breaking the
  existing 12 journeys and CI wiring.

## Design

### Architecture controllers

- `lib/features/onboarding/presentation/onboarding_controller.dart`
  - `OnboardingState { bool submitting, Object? error }`
  - `skip()` calls `completeWithoutAccount()`, returns `bool`, stores
    exceptions in `error`; `completeWithAccount(opening)` calls repository,
    clears `submitting`, rethrows failure so `AccountFormScreen` can show its
    field/general error handling.
  - The welcome screen only invokes the controller, marks bootstrap
    onboarding complete on success, toggles controls from `submitting`, and
    shows `error` in the existing banner.
- `lib/features/accounts/presentation/accounts_action_controller.dart`
  - `AccountsActionState { bool busy, Object? actionError }`
  - Methods `moveBy`, `reorder`, `archive`, `restore`, `retry` own repository
    calls, busy guard, error/retry storage, and invalidations of
    `allAccountsProvider` and `recurringListDataProvider`.
  - Confirmation dialog remains in the screen as a `Future<bool> Function()`
    callback passed to `archive`; retry re-runs the same callback/action.
- `lib/features/transactions/presentation/transactions_controller.dart`
  - `TransactionsState` owns filter, search text/debounce state, loaded items,
    balances, cursor/pagination, loading/error flags.
  - Methods `initialize`, `reload`, `loadMore`, `setFilter`, `searchChanged`,
    `submitSearch`, `clearSearch`, `resetSearchAndFilters`,
    `resetForFilterChange`, `removeLocal`.
  - The screen keeps `TextEditingController`, focus nodes, scroll controller,
    navigation, swipe gestures, detail sheet, snackbars, and error-banner
    rendering. The controller keeps the generation token and debounce timer
    and cancels the timer on provider disposal.

### Responsive layout

- Add `SaldovoSizes.screenMaxWidth = 640` beside existing content sizes.
- Wrap `AppScreenScaffold` body in a centered width cap that still fills the
  available height.
- Replace `_AccountsGrid`'s fixed two-column width with:
  `columns = ((maxWidth + 12) / (140 + 12)).floor().clamp(1, 4)`, preserving
  existing spacing `SaldovoSpacing.sm`; card width is the remaining width
  divided evenly across columns.

### Error handling policy

- Expected failures are `Exception` (including `AppFailure`); catch
  `on Exception` or narrower types.
- Programming `Error`s (`StateError`, `ArgumentError`, `TypeError`, etc.)
  propagate to existing global handlers.
- Isolate entrypoints in `csv_import_engine.dart`,
  `isolate_backup_crypto_engine.dart`, and
  `isolate_backup_restore_engine.dart` remain catch-all protocol boundaries
  with explicit lint ignores and explanatory comments.
- `encryptBackupAesGcm` / `decryptBackupAesGcm` validate lengths before
  calling cryptography and no longer catch `ArgumentError`.

### Integration test documentation

- Keep `integration_test` + `flutter test integration_test -d <device>`.
- Document in `docs/release-checklist.md` that no `flutter_driver` extension
  or `test_driver/` script exists by design, and add a short comment at the
  top of `integration_test/support/journey_harness.dart`.

## Reviewer Notes / Open Decisions

No open product decisions. Exact file signatures, test cases, commands, and
commit boundaries are specified in
`docs/superpowers/plans/2026-12-30-medium-skill-audit-fixes.md`.
