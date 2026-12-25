# Measurements (Ticket 21 / spec §14)

## Status

Host measurements were executed on the pinned Flutter toolchain; the physical
Android device measurements required by spec §14/§14.3 are **pending** because
no Android device is connected in this environment. No device values are
claimed or fabricated here.

## Environment

- Date: 2026-12-25 (UTC)
- Host: `Linux nc-8gb 6.12.122+deb13-amd64 x86_64`, 4 vCPU (QEMU Virtual CPU),
  Flutter 3.50.4 / Dart 3.14.4 (host-only, not a phone; no device claims)
- Flutter pin: `3.50.4` in `.fvmrc`; `tool/flutter_env.sh` verifies the
  `frameworkVersion` before `tool/ci.sh` or `tool/benchmark.sh` runs
- Database fixture: deterministic shared `test/helpers/performance_seed.dart`
  — 50,000 transactions across 2017–2026 (10 years), 5 accounts (3 assets,
  2 liabilities), 19 categories, mixed income/expense/transfers, soft-deleted
  rows (`i % 5000 == 4999`), searchable titles. The monthly-report performance
  tests use this same fixture, with `worstCaseSingleMonth: true` moving all
  50,000 rows into November 2026 for the worst case.
- Schema: only schema version 1 exists; there is no older released schema to
  upgrade from yet.
- Repeatable procedure: `tool/benchmark.sh` resolves the pinned Flutter via
  `tool/flutter_env.sh` and runs the `benchmark`-tagged tests with
  `--tags benchmark --concurrency=1 --reporter expanded` on the benchmark test
  files (`release_performance_test.dart`,
  `monthly_report_performance_test.dart`, `backup_restore_50k_test.dart`,
  `backup_round_trip_test.dart`, `import_integration_test.dart`,
  `migration_test.dart`). It writes the environment header and
  `BENCH name=value` lines to `build/benchmark_results.txt`.
- `tool/ci.sh fast` runs `flutter test --exclude-tags=benchmark`, so wall-clock
  benchmark gates do not run in fast/pre-push.

## Host measurement results (measured 2026-12-25T15:36:15Z)

Raw output from the latest run: `build/benchmark_results.txt`.

| Measurement | Host result (2026-12-25) | Gate |
|---|---:|---|
| Cold start host part A: fresh v1 schema creation (onCreate + PRAGMAs/FTS + optimize, empty DB) | 166.4 ms (includes background SQLite isolate startup) | < 2000 ms host part |
| Cold start host part B: reopen existing 50k v1 database + first Home overview query (no upgrade exists in v1) | 200.6 ms | < 2000 ms host part |
| List deep keyset page (page ~90+, 50k) p95 / max | 0.532 ms / 0.532 ms | < 100 ms host query gate |
| List filter switch (5 filters, 5 runs each) median / p95 | 0.506 ms / 0.894 ms | < 200 ms |
| Monthly report median, normal 50k/10 years | 49 ms | < 300 ms |
| Monthly report median, worst case (all 50k in one month) | 250 ms | < 300 ms |
| Save p95 (100 x insert + FTS/indexes + `synchronous=FULL` + production `refreshLedgerAfterMutation` + awaited active Home overview recomputation) | 66.8 ms (median 50.0 ms) | < 100 ms |
| FTS5 worst-case medians: frequent hit / no hit / umlaut / prefix / special | 25.0 / 0.46 / 8.2 / 24.5 / 0.60 ms | < 250 ms |
| Running balances for one 50-row page (50k rows) | 156.1 ms, **2 SQL SELECTs** (no N+1) | fixed query count asserted |
| CSV 50k isolate parse / validate / cancel-before-commit | 904.5 ms / 3332.0 ms / 591.4 ms | progress + cancel asserted |
| Argon2id key derivation host: default 64 MiB/t=3 / low-end 32 MiB/t=3 / minimum 19 MiB/t=2 | 1445.4 ms / 745.5 ms / 253.4 ms | 0.5–2 s **on target device**; host only reference |
| 50k backup minimum-profile encrypt / file size / decompressed payload | 1582.3 ms / 1,476,201 B (≈1.48 MB) / 21,823,134 B (≈21.82 MB) | ≤ 64 MiB file / ≤ 128 MiB payload |
| Tagged backup/restore/import/migration 50k tests | passed | see files below |
| Release APK (`tool/ci.sh release`) | Built `app-release.apk` 71.0 MB; package `de.saldovo.app`, label `Saldovo`, minSdk 26, permissions only `USE_BIOMETRIC`, `USE_FINGERPRINT`, app dynamic-receiver permission; **no `INTERNET`** | release gate |

Host values are faster than a midrange Android device and are **not** device
measurements; target-device budgets remain pending in the section below.

## Fixed gates verified by host tests

- Monthly report < 300 ms with 50k rows: normal and worst case (all 50k in one
  month) using the shared fixture —
  `test/features/reports/monthly_report_performance_test.dart`.
- Save p95 < 100 ms with FTS triggers/indexes, `synchronous=FULL`, the
  production ledger refresh path and an active Home overview listener awaiting
  recomputation — `test/performance/release_performance_test.dart`.
- Cold start host-measurable parts < 2 s for fresh v1 schema creation and for
  reopening an existing 50k v1 database + first real Home overview query —
  `test/performance/release_performance_test.dart`. No schema upgrade exists
  in v1, so no upgrade migration is claimed. The full process-start-to-first-
  home-frame budget still requires a physical device.
- Deep keyset pagination + filter switching with 50k — host query latency
  recorded and gated in `test/performance/release_performance_test.dart`.
- FTS5 worst-case searches (frequent hit, no hit, umlaut, prefix, special
  characters) — host medians recorded and gated in
  `test/performance/release_performance_test.dart`; query plans in
  `test/core/database/query_plan_test.dart` (FTS join uses integer primary key,
  partial indexes `deleted_at IS NULL`).
- Running balances: fixed 2 SQL queries per page (no N+1) — asserted with
  `RecordingQueryExecutor` in `test/performance/release_performance_test.dart`.
- CSV 50k parse/validate in isolate with progress and cancel-before-commit —
  `test/performance/release_performance_test.dart`; 50k commit in the background
  DB isolate — `test/features/import/import_integration_test.dart`; rollback/
  failed-batch and storage-full rollback in
  `test/features/import/import_integration_test.dart` and
  `test/features/import/import_repository_test.dart`.
- CSV reactive UI after a large import: the wizard test imports 5,000 rows
  through the real isolate validation/commit path (above the engine's 500-row /
  64 KiB isolate thresholds) and verifies reactive Start/list refresh —
  `test/features/import/import_reactivity_test.dart`. Reactive UI is not
  claimed for 50k rows specifically; 50k isolate/commit coverage is separate.
- Backup/restore 50k round-trip, soft-deletes/archives/budgets/rules/imports,
  FTS rebuild, size limits — `test/features/backup/backup_restore_50k_test.dart`,
  `test/features/backup/backup_round_trip_test.dart`,
  `test/performance/release_performance_test.dart`.
- Argon2id profiles (64 MiB/t=3 default; 32 MiB/t=3 low-end; 19 MiB/t=2 minimum)
  derive keys, and all profiles remain readable — host timings recorded in
  `test/performance/release_performance_test.dart`;
  `test/features/backup/backup_crypto_test.dart`.
- Schema v1 is the only released schema version: fresh v1 file creation,
  refusal of a newer schema without destructive fallback, checked-in v1 schema
  snapshot, and 50k data with `foreign_key_check`, FTS rebuild/integrity —
  `test/core/database/migration_test.dart`. No upgrade path exists yet to test.
- `synchronous=FULL`, WAL, `foreign_keys=ON`, `busy_timeout=5000`,
  `cache_size=-8000`, `temp_store=MEMORY`, no `mmap_size` —
  `test/core/database/database_config_test.dart`.
- `PRAGMA optimize` after fresh v1 schema open (`beforeOpen` wasCreated path),
  import commit and restore staging/live verification —
  `test/performance/release_performance_test.dart`. The code also runs it on
  `hadUpgrade`, but no released upgrade exists yet to exercise that path.
- Active Home and report provider listeners plus concurrent list queries stay
  fresh without locks during a 5k-seed import commit and backup snapshot. After
  the commit the test calls the production `refreshLedgerAfterMutation` helper
  used by the import result UI (no raw provider bump) and asserts both active
  listeners emit fresh data and the list query finds the imported row —
  `test/performance/release_performance_test.dart`.

## Pending physical Android device measurements

1. Cold start from process start to complete first home frame < 2 s on a
   midrange API 26+ device with 3–4 GB RAM and 50k rows (DB/isolate part
   separately reported; host fresh-schema and 50k-reopen values above are not
   substitutes for the full frame time).
2. List 60 fps while scrolling deeply, fast flings and filter switches (no
   frame > 16 ms from DB/mapping, stable memory), via Perfetto/DevTools.
3. Save p95 < 100 ms on target flash storage with `synchronous=FULL` and an
   active Home stream (fallback to `NORMAL` only with a documented device
   measurement and retest).
4. Argon2id default profile 0.5–2 s corridor on the target device; if outside,
   measure low-end (32 MiB/t=3) or minimum (19 MiB/t=2) fallback and document;
   restore must still read every header profile.
5. Backup/restore 50k on device: peak memory, file/payload size, swap/journal
   crash tests, share/SAF `content://` behavior.
6. CSV 50k on device: isolate progress/cancel UI responsiveness and commit
   duration/freezes, plus reactive refresh of active Home/list screen streams.
7. 12 E2E journeys on a physical Android device (`tool/ci.sh full`); smoke
   journeys 2/10/11 via `tool/ci.sh smoke` / pre-push.
