# Medium Skill Audit Fixes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix the four medium-severity findings from the Flutter/Dart agent-skill audit without changing product behavior.

**Architecture:** Extract feature orchestration into Riverpod controllers, apply a shared 640 dp body width cap with an adaptive Start grid, narrow broad catches while enforcing `avoid_catching_errors`, and document the intentional modern `integration_test` runner instead of adding legacy `flutter_driver`.

**Tech Stack:** Flutter 3.50.4, Dart `^3.14.4`, Riverpod 3 + `riverpod_generator`, Freezed, Drift, go_router, `flutter_test`, `integration_test`.

**Spec:** `docs/superpowers/specs/2026-12-30-medium-skill-audit-fixes-design.md`

## Global Constraints

- Pinned Flutter: 3.50.4 (`.fvmrc`). On this machine use `"$HOME/fvm/versions/3.50.4/bin/flutter"` and `"$HOME/fvm/versions/3.50.4/bin/dart"`.
- Do not add dependencies; do not change `pubspec.yaml`/`pubspec.lock`.
- Do not modify or stage `skills-lock.json` (pre-existing user change).
- Preserve German UI text and existing keys; no product behavior changes.
- Generated `*.g.dart` / `*.freezed.dart` files are committed. Regenerate with:
  `"$HOME/fvm/versions/3.50.4/bin/dart" run build_runner build --delete-conflicting-outputs`
- No network/HTTP code; release manifest stays without `INTERNET`.
- Final verification gate: `tool/ci.sh fast` (format, strict analyze, host tests).
- Commit only the listed files per task; never `git add -A`.

## Review Focus

1. **Wide-screen body height:** `AppScreenScaffold` must center/cap width without collapsing vertically; a full-height body must still fill the viewport height.
2. **Narrow/wide account grid:** At 320 dp the grid must stay single-column-safe with positive widths and no overflow; on wide screens cards must grow into columns (max 4), not stay fixed at 2.
3. **Stale transaction responses:** A reload/filter/search that supersedes an in-flight page request must discard the old response; `transactions_list_test.dart` "stale page responses are discarded via sequence token" must stay green.
4. **Controller disposal:** Disposing the provider while an async reload is pending must not throw or mutate state after disposal.
5. **Programming errors:** `Error` subtypes (e.g. `StateError`) must propagate through `guardStorage`/controllers instead of being mapped to `StorageFailure`; expected `Exception`s still map to typed failures.

---

### Task 1: Cap app screen body width on wide displays

**Files:**
- Modify: `lib/core/theme/app_tokens.dart`
- Modify: `lib/core/widgets/app_screen_scaffold.dart`
- Test: `test/core/widgets/app_screen_scaffold_test.dart`

**Interfaces:**
- Produces: `SaldovoSizes.screenMaxWidth` (`static const double screenMaxWidth = 640;`).

- [ ] **Step 1: Write the failing wide-screen tests**

In `test/core/widgets/app_screen_scaffold_test.dart`, add two `testWidgets` cases using a `ValueKey<String>('scaffold-body')` on a `SizedBox(width: double.infinity, height: double.infinity)` child:

```dart
testWidgets('wide screen caps and centers the body at screenMaxWidth', (
  WidgetTester tester,
) async {
  await tester.binding.setSurfaceSize(const Size(1024, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await pumpTestApp(
    tester,
    const AppScreenScaffold(
      title: 'Konten',
      child: SizedBox(
        key: ValueKey<String>('scaffold-body'),
        width: double.infinity,
        height: double.infinity,
      ),
    ),
  );
  final Finder body = find.byKey(const ValueKey<String>('scaffold-body'));
  expect(tester.getSize(body).width, 640);
  expect(tester.getSize(body).height, greaterThan(600));
  expect(tester.getCenter(body).dx, closeTo(512, 0.1));
});
```

Also add a phone-width case with `Size(390, 800)` asserting the body width is `390` and that no exception is thrown.

- [ ] **Step 2: Run the test and verify it fails**

Run: `"$HOME/fvm/versions/3.50.4/bin/flutter" test test/core/widgets/app_screen_scaffold_test.dart`
Expected: the wide-screen width assertion fails (actual width 1024, expected 640).

- [ ] **Step 3: Add the token and constrain the scaffold body**

Add `static const double screenMaxWidth = 640;` to `SaldovoSizes` in `lib/core/theme/app_tokens.dart`.

In `AppScreenScaffold.build`, keep the existing `AppBar` and replace the body with a top-centered constrained full-height wrapper:

```dart
body: SafeArea(
  top: false,
  child: Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: SaldovoSizes.screenMaxWidth),
      child: SizedBox(width: double.infinity, height: double.infinity, child: child),
    ),
  ),
),
```

- [ ] **Step 4: Run the test and verify it passes**

Run: `"$HOME/fvm/versions/3.50.4/bin/flutter" test test/core/widgets/app_screen_scaffold_test.dart`
Expected: all tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/core/theme/app_tokens.dart lib/core/widgets/app_screen_scaffold.dart test/core/widgets/app_screen_scaffold_test.dart
git commit -m "cap app screen body width on wide displays"
```

---

### Task 2: Make the Start account grid adaptive

**Files:**
- Modify: `lib/features/start/presentation/start_screen.dart`
- Test: `test/features/start/start_screen_test.dart`

**Interfaces:**
- Consumes: `SaldovoSizes.screenMaxWidth` from Task 1 (the grid is inside the capped scaffold body).
- Produces: no public API; `_AccountsGrid` computes columns from constraints.

- [ ] **Step 1: Write failing grid tests**

In `test/features/start/start_screen_test.dart` add tests (inside `main`, using the existing `pumpStart` helper and `fx.addAccount`):

1. Phone width `Size(390, 800)` with four asset accounts `a`, `b`, `c`, `d`: assert the four `find.byKey(ValueKey('start-account-$id'))` cards have exactly **2 distinct top `dy` values**.
2. Wide width `Size(1024, 800)` with the same four accounts: assert exactly **1 distinct top `dy` value**, and the first card width is `>= 140`.
3. Narrow `Size(320, 800)` with one account and `textScale: 2`: assert `tester.takeException()` is `null` and card width is positive.

- [ ] **Step 2: Run the tests and verify they fail**

Run: `"$HOME/fvm/versions/3.50.4/bin/flutter" test test/features/start/start_screen_test.dart --name "accounts grid"`
Expected: wide-screen test fails because the current `Wrap` uses two columns/double width.

- [ ] **Step 3: Implement adaptive column calculation**

In `_AccountsGrid.build`, replace the fixed two-column width with:

```dart
const double spacing = SaldovoSpacing.sm;
const double minCardWidth = 140;
final int columns = ((constraints.maxWidth + spacing) / (minCardWidth + spacing))
    .floor()
    .clamp(1, 4);
final double width =
    (constraints.maxWidth - spacing * (columns - 1)) / columns;
```

Keep the existing `Wrap`/`SizedBox` card structure and keys unchanged.

- [ ] **Step 4: Run the tests and verify they pass**

Run: `"$HOME/fvm/versions/3.50.4/bin/flutter" test test/features/start/start_screen_test.dart`
Expected: all tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/features/start/presentation/start_screen.dart test/features/start/start_screen_test.dart
git commit -m "make start account grid adapt to screen width"
```

---

### Task 3: Move onboarding persistence into a controller

**Files:**
- Create: `lib/features/onboarding/presentation/onboarding_controller.dart`
- Create (generated): `lib/features/onboarding/presentation/onboarding_controller.freezed.dart`, `onboarding_controller.g.dart`
- Modify: `lib/features/onboarding/presentation/onboarding_welcome_screen.dart`
- Test: `test/features/onboarding/onboarding_controller_test.dart`

**Interfaces:**
- Produces:
  - `@freezed abstract class OnboardingState` with `bool submitting` (default `false`) and `Object? error`.
  - `@Riverpod(keepAlive: true) class OnboardingController extends _$OnboardingController`:
    - `OnboardingState build() => const OnboardingState();`
    - `Future<bool> skip()`
    - `Future<void> completeWithAccount(AccountOpening opening)`
  - Provider: `onboardingControllerProvider`.

- [ ] **Step 1: Write the failing controller tests**

Create `test/features/onboarding/onboarding_controller_test.dart` with a recording fake implementing `OnboardingRepository` (fields `int skipCalls`, `AccountOpening? lastOpening`, `bool failSkip`, `bool failAccount`). Test:

1. `skip()` success returns `true`, calls `completeWithoutAccount()` once, ends with `submitting == false`, `error == null`.
2. `skip()` failure stores `StorageFailure` in `error`, returns `false`, clears `submitting`; retry after clearing failure returns `true` and clears `error`.
3. `completeWithAccount(opening)` forwards the opening; when the repository throws `StorageFailure`, `expectLater(..., throwsA(isA<StorageFailure>()))`, state ends `submitting == false` and `error == null`.

- [ ] **Step 2: Run the test and verify it fails**

Run: `"$HOME/fvm/versions/3.50.4/bin/flutter" test test/features/onboarding/onboarding_controller_test.dart`
Expected: FAIL because `onboarding_controller.dart` does not exist.

- [ ] **Step 3: Implement the controller**

Create the controller with `part` directives for `.freezed.dart` and `.g.dart`, imports for `freezed_annotation`, `riverpod_annotation`, `account_opening.dart`, and `onboarding_repository_provider.dart`.

Behavior:
- `skip()` returns `false` if already `submitting`; sets `submitting: true, error: null`; awaits `completeWithoutAccount()`; on success sets `submitting: false` and returns `true`; on `on Exception catch (error)` sets `submitting: false, error: error` and returns `false`.
- `completeWithAccount(opening)` returns early if already submitting; sets `submitting: true, error: null`; awaits repository call; on success sets `submitting: false`; on `on Exception` sets `submitting: false` and rethrows.

- [ ] **Step 4: Update the welcome screen to use the controller**

Convert `OnboardingWelcomeScreen` to a `ConsumerWidget` (move `_openRestore`/`_openAccountForm` into private methods taking `BuildContext`/`WidgetRef`). Watch `onboardingControllerProvider`:
- `state.submitting` replaces `_skipping` for all disabled states.
- `_skip()` calls `ref.read(onboardingControllerProvider.notifier).skip()`; if `true` and `context.mounted`, call `ref.read(bootstrapControllerProvider.notifier).markOnboardingCompleted()`.
- Account form `onSubmit` awaits `completeWithAccount(opening)`, then marks onboarding completed if `context.mounted`; failures propagate to `AccountFormScreen` as before.
- Error banner uses `state.error` and retries `_skip()`.
- `_openRestore()` remains navigation-only.

- [ ] **Step 5: Generate code, run tests**

Run:
```bash
"$HOME/fvm/versions/3.50.4/bin/dart" run build_runner build --delete-conflicting-outputs
"$HOME/fvm/versions/3.50.4/bin/flutter" test test/features/onboarding/onboarding_controller_test.dart test/features/onboarding/onboarding_flow_test.dart
```
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/features/onboarding/presentation/onboarding_controller.dart lib/features/onboarding/presentation/onboarding_controller.freezed.dart lib/features/onboarding/presentation/onboarding_controller.g.dart lib/features/onboarding/presentation/onboarding_welcome_screen.dart test/features/onboarding/onboarding_controller_test.dart
git commit -m "move onboarding persistence into controller"
```

---

### Task 4: Move account actions into a controller

**Files:**
- Create: `lib/features/accounts/presentation/accounts_action_controller.dart`
- Create (generated): `lib/features/accounts/presentation/accounts_action_controller.freezed.dart`, `accounts_action_controller.g.dart`
- Modify: `lib/features/accounts/presentation/accounts_screen.dart`
- Test: `test/features/accounts/accounts_action_controller_test.dart`

**Interfaces:**
- Produces:
  - `@freezed abstract class AccountsActionState` with `bool busy` (default `false`) and `Object? actionError`.
  - `@Riverpod(keepAlive: true) class AccountsActionController extends _$AccountsActionController`:
    - `AccountsActionState build() => const AccountsActionState();`
    - `Future<bool> reorder({required List<Account> group, required int oldIndex, required int newIndex})`
    - `Future<int?> moveBy({required Account account, required List<Account> group, required int delta})` (returns 1-based position on success, `null` otherwise)
    - `Future<bool> archive({required Account account, required DateTime archivedAt, required Future<bool> Function() confirm})`
    - `Future<bool> restore({required Account account})`
    - `Future<bool> retry()`
  - Provider: `accountsActionControllerProvider`.

- [ ] **Step 1: Write failing controller tests**

Create `test/features/accounts/accounts_action_controller_test.dart` using an in-memory `AppDatabase`/`DbFixture` and `ControllableAccountRepository` around `DriftAccountRepository`, overriding `accountRepositoryProvider`. Test:

1. `moveBy` on two asset accounts returns `1`, persists order `['b', 'a']`, ends with `busy == false`, `actionError == null`.
2. `archive` with `confirm: () async => true` and `failArchive = true` returns `false`, stores `StorageFailure` in `actionError`; after `failArchive = false`, `retry()` returns `true`, clears `actionError`, and DB account has non-null `archivedAt`.
3. `confirm: () async => false` returns `false` and does not archive or set an error.
4. `restore` failure + retry completes restoration.

- [ ] **Step 2: Run the tests and verify they fail**

Run: `"$HOME/fvm/versions/3.50.4/bin/flutter" test test/features/accounts/accounts_action_controller_test.dart`
Expected: FAIL because the controller does not exist.

- [ ] **Step 3: Implement the controller**

Implementation rules:
- `reorder` copies `group`, moves the item, extracts ordered IDs, calls `reorderActive(type: group.first.type, orderedIds: ...)`, and goes through the shared `_runAction`.
- `_runAction` ignores calls while busy; sets `busy: true, actionError: null`; awaits operation; invalidates `allAccountsProvider` and `recurringListDataProvider`; clears `busy` and `_retryAction`; returns `true`; on `on Exception catch (error)` sets `busy: false, actionError: error`, stores a retry closure, returns `false`.
- `archive` awaits `confirm()` first; an exception from `confirm` is stored as `actionError` with a retry closure that re-runs `archive`; a `false` confirm returns `false` without repository call; on confirm, archives via `accountRepositoryProvider` with the passed `archivedAt`.
- `moveBy` computes old/new indexes, returns `null` for out-of-range moves, otherwise calls `reorder` and returns `newIndex + 1` on success.
- `retry()` invokes the stored closure or returns `false` when none exists.

- [ ] **Step 4: Update `AccountsScreen`**

- Remove `_actionError`, `_retryAction`, `_retryWithoutBusy`, `_busy`, `_runAction`, `_reorder`, `_moveBy`, `_archive`, `_restore`, `_retry` state/methods.
- Watch `accountsActionControllerProvider`; use `state.busy` for progress/disabled rows and `state.actionError` for `ErrorBanner`; retry calls `controller.retry()`.
- Row drag calls `controller.reorder(group: group, oldIndex: oldIndex, newIndex: newIndex)`.
- Overflow move calls `controller.moveBy(...)`; if it returns a non-null position, call `_announceMoved(position, group.length)`.
- Archive builds the existing `confirmArchiveIfNeeded` closure in the screen and passes it to `controller.archive(...)`; restore calls `controller.restore(account: account)`.
- Keep all `ValueKey`s, dialogs, announcements, and navigation unchanged.

- [ ] **Step 5: Generate and run tests**

Run:
```bash
"$HOME/fvm/versions/3.50.4/bin/dart" run build_runner build --delete-conflicting-outputs
"$HOME/fvm/versions/3.50.4/bin/flutter" test test/features/accounts/accounts_action_controller_test.dart test/features/accounts/accounts_screen_test.dart
```
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/features/accounts/presentation/accounts_action_controller.dart lib/features/accounts/presentation/accounts_action_controller.freezed.dart lib/features/accounts/presentation/accounts_action_controller.g.dart lib/features/accounts/presentation/accounts_screen.dart test/features/accounts/accounts_action_controller_test.dart
git commit -m "move account actions into controller"
```

---

### Task 5: Move transaction list orchestration into a controller

**Files:**
- Create: `lib/features/transactions/presentation/transactions_controller.dart`
- Create (generated): `lib/features/transactions/presentation/transactions_controller.freezed.dart`, `transactions_controller.g.dart`
- Modify: `lib/features/transactions/presentation/transactions_screen.dart`
- Test: `test/features/transactions/transactions_controller_test.dart`

**Interfaces:**
- Produces `TransactionsState` fields: `filter` (`TransactionListFilter`, default const), `searchText` (`''`), `appliedSearch` (`''`), `searchDebouncing` (`false`), `searchLoading` (`false`), `items` (`List<Transaction>`, const empty), `balancesByTransaction` (`Map<String, Map<String, int>>`, const empty), `cursor` (`TransactionCursor?`), `hasMore` (`false`), `pagesLoaded` (`0`), `loadingInitial` (`true`), `loadingMore` (`false`), `reloading` (`false`), `listError` (`Object?`), `loadMoreError` (`Object?`).
- Swipe-delete action error/retry remains screen-local UI state (`_actionError`, `_retryAction`) for this change; only list data/search/pagination state moves to the controller.
- Produces `@Riverpod(keepAlive: false) class TransactionsController extends _$TransactionsController`:
  - `TransactionsState build()`
  - `Future<void> initialize({TransactionListFilter? initialFilter, required DateTime now})`
  - `Future<void> reload({required DateTime now, bool showSkeleton = false, bool preserveLoaded = false})`
  - `Future<void> loadMore({required DateTime now})`
  - `void setFilter(TransactionListFilter next, {required DateTime now})`
  - `void searchChanged(String value, {required DateTime now})`
  - `Future<void> submitSearch(String value, {required DateTime now})`
  - `Future<void> clearSearch({required DateTime now})`
  - `Future<void> resetSearchAndFilters({required DateTime now})`
  - `Future<void> resetForFilterChange(TransactionListFilter next, {required DateTime now})`
  - `void removeLocal(String transactionId)`
  - Static constants `pageSize = 50`, `searchDebounce = Duration(milliseconds: 250)`.
  - Provider: `transactionsControllerProvider`.

- [ ] **Step 1: Write failing controller tests**

Create `test/features/transactions/transactions_controller_test.dart` using in-memory `AppDatabase`, `DbFixture`, `DriftTransactionRepository`, and a `ProviderContainer` override for `transactionRepositoryProvider`:

1. `initialize` loads page 1 (create 60 transactions; assert `items.length == 50`, `hasMore == true`, `pagesLoaded == 1`, `loadingInitial == false`, non-empty balances); `loadMore` appends remaining 10 and sets `hasMore == false`, `pagesLoaded == 2`.
2. `submitSearch` filters to a matching title and clears previous rows; `clearSearch` restores the unfiltered list; `setFilter`/`resetForFilterChange` update `filter` and reset search state.
3. A repository whose first `listPage` throws `StorageFailure` produces `listError`; a second `reload` clears it.
4. Disposing the `ProviderContainer` while a `Completer`-delayed `listPage` is pending completes the pending future and disposes without throwing or mutating state after disposal.

- [ ] **Step 2: Run the tests and verify they fail**

Run: `"$HOME/fvm/versions/3.50.4/bin/flutter" test test/features/transactions/transactions_controller_test.dart`
Expected: FAIL because the controller does not exist.

- [ ] **Step 3: Implement `TransactionsController`**

Move the logic from the existing `_TransactionsScreenState`:
- `initialize` sets the initial filter (or the default const filter) and calls `reload(showSkeleton: true, now: now)`.
- Keep a generation counter and cancel responses when `ref.mounted` is false or generation differs.
- `reload` uses `state.filter.resolve(now)` and `state.appliedSearch`, loads `preserveLoaded` pages (at least 1), maps balances via `RunningBalance` into `balancesByTransaction`, updates cursor/pages/loading/error fields. Catch `on Exception catch (error)` only.
- `loadMore` guards on loading/reloading/no cursor/no more, appends unseen items, merges balances, updates cursor/pages/error. Catch `on Exception` only.
- `searchChanged` cancels/resets the debounce timer, sets `searchText` and `searchDebouncing`, and schedules `_applySearchNow` after 250 ms using the captured `now`; `ref.onDispose` cancels the timer.
- `submitSearch` cancels timer, sets text, applies immediately. `clearSearch` resets search fields and reloads only if `appliedSearch` changed. `resetSearchAndFilters` resets search and filter and reloads. `resetForFilterChange` resets search, sets the new filter, clears errors, and reloads.
- `setFilter` ignores unchanged filters; otherwise clears list errors, updates filter, and reloads.
- `removeLocal` removes the transaction ID from `items` and `balancesByTransaction`.

- [ ] **Step 4: Wire `TransactionsScreen` to the controller**

- Watch `transactionsControllerProvider` in `build`; replace local data/search/pagination/list-error fields with `state.*`; keep screen-local `_actionError`/`_retryAction` for swipe-delete failure and retry UI.
- `initState` calls `initialize(initialFilter: widget.initialFilter, now: _clock())`.
- `didUpdateWidget` clears the search `TextEditingController`, resets UI focus/scroll state, and calls `resetForFilterChange(newFilter, now: _clock())`.
- `ref.listen(transactionsRevisionProvider)` calls `reload(showSkeleton: false, preserveLoaded: true, now: _clock())`.
- Search callbacks call controller methods; clear/reset handlers also clear `_searchController`; scroll-to-top behavior stays in the screen.
- `_onScrollNotification` reads `state` and calls `loadMore(now: _clock())`.
- `_openDetail` `onDeleted` calls `controller.removeLocal(id)`; swipe delete keeps its UI/snackbar flow but uses `removeLocal` for the optimistic row removal.
- Keep all focus-node management, scroll controller, semantics, keys, nav calls, and layout code in the screen.

- [ ] **Step 5: Generate and run tests**

Run:
```bash
"$HOME/fvm/versions/3.50.4/bin/dart" run build_runner build --delete-conflicting-outputs
"$HOME/fvm/versions/3.50.4/bin/flutter" test test/features/transactions/transactions_controller_test.dart test/features/transactions/transactions_list_test.dart test/features/transactions/transaction_search_filter_test.dart
```
Expected: PASS, including the existing "stale page responses are discarded via sequence token" test.

- [ ] **Step 6: Commit**

```bash
git add lib/features/transactions/presentation/transactions_controller.dart lib/features/transactions/presentation/transactions_controller.freezed.dart lib/features/transactions/presentation/transactions_controller.g.dart lib/features/transactions/presentation/transactions_screen.dart test/features/transactions/transactions_controller_test.dart
git commit -m "move transaction list orchestration into controller"
```

---

### Task 6: Remove `ArgumentError` catches from backup crypto

**Files:**
- Modify: `lib/features/backup/domain/backup_crypto.dart`
- Test: `test/features/backup/backup_crypto_test.dart`

**Interfaces:**
- Existing public signatures remain unchanged:
  - `encryptBackupAesGcm({required Uint8List plaintext, required Uint8List keyBytes, required Uint8List nonce, required Uint8List aad})`
  - `decryptBackupAesGcm({required Uint8List ciphertext, required Uint8List mac, required Uint8List keyBytes, required Uint8List nonce, required Uint8List aad})`

- [ ] **Step 1: Write the regression tests**

Add a test to `test/features/backup/backup_crypto_test.dart`:
- `encryptBackupAesGcm` with a 31-byte key and with a 11-byte nonce throws `CryptoFailure` whose `kind` is `CryptoFailureKind.invalidParameters`.
- `decryptBackupAesGcm` with a 15-byte `mac` and with a 31-byte key throws `CryptoFailure` with `CryptoFailureKind.invalidParameters`.
- Verify a valid round trip still passes.

These pin the pre-validation contract while the `on ArgumentError` catches are removed; the new `avoid_catching_errors` lint in Task 8 prevents reintroducing the catch.

- [ ] **Step 2: Remove the `on ArgumentError` catches**

In `encryptBackupAesGcm` and `decryptBackupAesGcm` delete the `on ArgumentError { ... }` clauses. Keep the existing pre-validation checks that throw `CryptoFailure(kind: invalidParameters)` before calling `AesGcm`; if a case can still reach `AesGcm` with an invalid argument, add an explicit pre-check that throws `invalidParameters` rather than catching `ArgumentError`.

- [ ] **Step 3: Run the backup crypto tests**

Run: `"$HOME/fvm/versions/3.50.4/bin/flutter" test test/features/backup/backup_crypto_test.dart`
Expected: PASS.

- [ ] **Step 4: Commit**

```bash
git add lib/features/backup/domain/backup_crypto.dart test/features/backup/backup_crypto_test.dart
git commit -m "stop catching ArgumentError in backup crypto"
```

---

### Task 7: Narrow broad catches in core, app, data, and domain

**Files:**
- Create: `test/core/errors/storage_guard_test.dart`
- Modify: every `on Object` / bare `catch` under `lib/core/`, `lib/app/`, and `lib/features/*/data/` or `lib/features/*/domain/` (excluding generated files) so expected failures catch `Exception` or a narrower type.
- Preserve isolate protocol boundaries with an explicit ignore and reason comment:
  - `lib/features/import/domain/csv_import_engine.dart` (`_layoutIsolateEntry`, `_validationIsolateEntry`)
  - `lib/features/backup/data/isolate_backup_restore_engine.dart` (isolate entry)
  - `lib/features/backup/data/isolate_backup_crypto_engine.dart` (`_encryptIsolateEntry`, `_verifyIsolateEntry`)

**Interfaces:**
- No public API changes; behavior change: programming `Error`s propagate instead of being converted/swallowed.

- [ ] **Step 1: Write the failing storage guard test**

Create `test/core/errors/storage_guard_test.dart`:

```dart
test('guardStorage maps Exceptions to StorageFailure', () async {
  await expectLater(
    guardStorage<void>(() async => throw const FormatException('bad')),
    throwsA(isA<StorageFailure>()),
  );
});

test('guardStorage lets programming Errors propagate', () async {
  await expectLater(
    guardStorage<void>(() async => throw StateError('bug')),
    throwsA(isA<StateError>()),
  );
});
```

- [ ] **Step 2: Run the test and verify it fails**

Run: `"$HOME/fvm/versions/3.50.4/bin/flutter" test test/core/errors/storage_guard_test.dart`
Expected: `guardStorage lets programming Errors propagate` fails because the current `on Object` maps the `StateError` to `StorageFailure`.

- [ ] **Step 3: Narrow catches**

Replace broad `on Object catch` / `on Object` with `on Exception catch` / `on Exception` (or narrower types such as `FileSystemException`, `FormatException`, `ProcessException`, `SqliteException`, `CryptoFailure`, `AppFailure`) in the listed directories. In `storage_guard.dart` keep `on AppFailure`, `on SqliteException`, `on CouldNotRollBackException`, and change the final `on Object` to `on Exception`. Convert the bare `catch (error, stackTrace)` in `backup_export_service.dart` to `on Exception catch (error, stackTrace)`. Keep the three isolate entrypoint catches as `on Object` with `// ignore: avoid_catching_errors` and a comment explaining that the isolate must always reply to the parent port.

- [ ] **Step 4: Run the guard test and analyze**

Run:
```bash
"$HOME/fvm/versions/3.50.4/bin/flutter" test test/core/errors/storage_guard_test.dart test/features/errors/error_injection_test.dart
"$HOME/fvm/versions/3.50.4/bin/flutter" analyze
```
Expected: PASS and analyzer clean (the lint is not enabled until Task 8, so ensure no new warnings).

- [ ] **Step 5: Commit**

```bash
git add test/core/errors/storage_guard_test.dart lib
git commit -m "narrow broad catches in core and data layers"
```

---

### Task 8: Narrow presentation catches and enable `avoid_catching_errors`

**Files:**
- Modify: `analysis_options.yaml` (add `avoid_catching_errors: true` under `linter.rules`)
- Modify: every `on Object` / bare `catch` under `lib/features/*/presentation/` (excluding generated files) to `on Exception` or a narrower expected type.
- Test: existing `test/features/errors/error_injection_test.dart` plus the full host gate.

**Interfaces:**
- No public API changes; static-analysis gate now rejects catching `Error`/`Object` without an explicit ignore.

- [ ] **Step 1: Enable the lint and observe failures**

Add:

```yaml
    avoid_catching_errors: true
```

to `analysis_options.yaml`, then run `"$HOME/fvm/versions/3.50.4/bin/flutter" analyze`.
Expected: FAIL with `avoid_catching_errors` violations for remaining presentation `on Object` / bare `catch` sites (and any missed non-presentation sites from Task 7). This is the red step.

- [ ] **Step 2: Fix all reported violations**

For each reported catch in `lib/features/*/presentation/**`:
- Set state/action error on expected failures with `on Exception catch (error)`.
- Keep typed catches (`ValidationFailure`, `RestoreRollbackFailure`, etc.) and `rethrow` unchanged.
- Do not add ignores in presentation; only the documented isolate boundary ignores from Task 7 remain.
- If `accounts_screen.dart`'s `catchError((Object _) {})` is flagged, narrow it to the exception type expected from the announcement future (or handle via `onError` with `Exception`).

- [ ] **Step 3: Re-run analyze and error tests**

Run:
```bash
"$HOME/fvm/versions/3.50.4/bin/flutter" analyze
"$HOME/fvm/versions/3.50.4/bin/flutter" test test/features/errors/error_injection_test.dart
```
Expected: analyze clean, tests pass.

- [ ] **Step 4: Commit**

```bash
git add analysis_options.yaml lib/features
git commit -m "enforce avoid_catching_errors and narrow presentation catches"
```

---

### Task 9: Document the modern integration-test runner exception

**Files:**
- Modify: `docs/release-checklist.md`
- Modify: `integration_test/support/journey_harness.dart`

**Interfaces:**
- No code/runtime changes; documentation only.

- [ ] **Step 1: Add the decision note**

Under the gate table in `docs/release-checklist.md`, add a short section stating that all 12 journeys use `package:integration_test` with the modern `flutter test integration_test -d <device>` runner (`tool/ci.sh`), and intentionally do not use `flutter_driver`, `test_driver/integration_test.dart`, or `enableFlutterDriverExtension()` from the legacy skill workflow.

- [ ] **Step 2: Add the harness comment**

At the top of `integration_test/support/journey_harness.dart`, add a comment:

```dart
// E2E journeys run with the modern integration_test + `flutter test` runner.
// No flutter_driver extension or test_driver script is registered by design.
```

- [ ] **Step 3: Verify docs and focused grep**

Run:
```bash
grep -RIn "flutter_driver\|test_driver" docs/release-checklist.md integration_test/support/journey_harness.dart
```
Expected: only the intentional "no flutter_driver" documentation/comment matches.

- [ ] **Step 4: Commit**

```bash
git add docs/release-checklist.md integration_test/support/journey_harness.dart
git commit -m "document modern integration test runner decision"
```

---

### Task 10: Full host verification

**Files:** none (verification only).

- [ ] **Step 1: Run the fast pipeline**

Run: `tool/ci.sh fast`
Expected: format check, `flutter analyze --fatal-infos --fatal-warnings`, and all host tests pass.

- [ ] **Step 2: Check intended diff and untouched user file**

Run: `git status --short` and `git diff --check`.
Expected: only intended task files are modified/untracked; `skills-lock.json` remains modified from before and was never staged. No whitespace errors.

- [ ] **Step 3: Report**

Report commands run and their results. Do not claim device E2E completion; `tool/ci.sh smoke`/`full` remain device-dependent and unchanged.
