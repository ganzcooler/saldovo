# Measurements (Ticket 21 / spec §14)

## Status

Host measurements were executed on the pinned Flutter toolchain; the physical
Android device measurements required by spec §14/§14.3 are **pending** because
no Android device is connected in this environment. No device values are
claimed or fabricated here.

## Environment

- Date: 2026-12-25 (UTC)
- Host: Linux x86_64 (see `build/benchmark_results.txt` header after running
  `tool/benchmark.sh`)
- Flutter: pinned 3.50.4 (`.fvmrc`)
- Database fixture: deterministic `test/helpers/performance_seed.dart`
  — 50,000 bookings across 2017–2026 (10 years), 5 accounts, 19 categories,
  mixed income/expense/transfers, a few soft-deleted rows, FTS-indexed titles.
- Repeatable procedure: `tool/benchmark.sh` (sets `SALDO_BENCHMARK_OUT` and
  runs the performance test files with `--reporter expanded`). It writes the
  environment header and `BENCH name=value` lines to `build/benchmark_results.txt`.

## Host measurement results (measured 2026-12-25)

Environment from the run: `Linux nc-8gb 6.12.122+deb13-amd64 x86_64`,
4 vCPU (QEMU Virtual CPU), Flutter 3.50.4 / Dart 3.14.4, host-only (not a
phone, no device claims). Reproduce with `tool/benchmark.sh`; latest raw
output: `build/benchmark_results.txt`.

| Measurement | Host result (2026-12-25) | Gate |
|---|---:|---|
| Cold start host part: DB open + migration + first page/totals query (50k) | 19.1 ms (range across runs 19–27 ms) | < 2000 ms |
| List deep keyset page (page ~90+, 50k) p95 | 0.59 ms | < 100 ms host query gate |
| List filter switch (5 filters, 5 runs each) median / p95 | 0.59 ms / 1.78 ms | < 200 ms |
| Monthly report median, normal 50k/10 years | 54 ms (range 35–54 ms across host runs) | < 300 ms |
| Monthly report median, worst case (all 50k in one month) | 226 ms (range 212–226 ms across host runs) | < 300 ms |
| Save p95 (100 inserts, FTS/indexes, `synchronous=FULL`, active home stream) | 64.8 ms (median 52.2 ms) | < 100 ms |
| FTS5 worst-case medians: frequent hit / no hit / umlaut / prefix / special | 24.9 / 0.52 / 8.8 / 24.7 / 0.68 ms | < 250 ms |
| Running balances for one 50-row page (50k rows) | 183 ms, **2 SQL SELECTs** (no N+1) | fixed query count asserted |
| CSV 50k isolate parse / validate / cancel-before-commit | 866 ms / 3446 ms / 599 ms | progress + cancel asserted |
| Argon2id key derivation host: default 64 MiB/t=3 / low-end 32 MiB/t=3 / minimum 19 MiB/t=2 | 1412 ms / 543 ms / 234 ms | 0.5–2 s **on target device**; host only reference |
| 50k backup minimum-profile encrypt / file size / decompressed payload | 1558 ms / 1.48 MB / 21.82 MB | ≤ 64 MiB file / ≤ 128 MiB payload |
| Save/backup/restore/import 50k tests (existing suites) | passed | see files below |
| Release APK (`tool/ci.sh release`) | Built `app-release.apk` 71.0 MB; package `de.saldovo.app`, label `Saldovo`, minSdk 26, permissions only `USE_BIOMETRIC`, `USE_FINGERPRINT`, app dynamic-receiver permission; **no `INTERNET`** | release gate |

Host values are faster than a midrange Android device and are **not** device
measurements; target-device budgets remain pending in the section below.

## Fixed gates verified by host tests

- Monthly report < 300 ms with 50k rows: normal and worst case (all 50k in one
  month) — `test/features/reports/monthly_report_performance_test.dart`.
- Save p95 < 100 ms with FTS triggers/indexes, `synchronous=FULL` and active
  home stream — `test/performance/release_performance_test.dart`.
- Cold start host-measurable portion (DB open + migration + first queries) < 2 s
  — `test/performance/release_performance_test.dart` (first home frame still
  requires a physical device).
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
  `test/performance/release_performance_test.dart`; rollback/failed-batch and
  storage-full rollback in `test/features/import/import_integration_test.dart`
  and `test/features/import/import_repository_test.dart`.
- Backup/restore 50k round-trip, soft-deletes/archives/budgets/rules/imports,
  FTS rebuild, size limits — `test/features/backup/backup_restore_50k_test.dart`,
  `test/features/backup/backup_round_trip_test.dart`,
  `test/performance/release_performance_test.dart`.
- Argon2id profiles (64 MiB/t=3 default; 32 MiB/t=3 low-end; 19 MiB/t=2 minimum)
  derive keys, and all profiles remain readable — host timings recorded in
  `test/performance/release_performance_test.dart`;
  `test/features/backup/backup_crypto_test.dart`.
- Migration snapshots for every released schema version (v1), 50k data,
  `foreign_key_check`, FTS rebuild/integrity — `test/core/database/migration_test.dart`.
- `synchronous=FULL`, WAL, `foreign_keys=ON`, `busy_timeout=5000`,
  `cache_size=-8000`, `temp_store=MEMORY`, no `mmap_size` —
  `test/core/database/database_config_test.dart`.
- `PRAGMA optimize` after fresh open/migration, import commit and restore
  verification — `test/performance/release_performance_test.dart`.
- Parallel Home/List/Report reads during import and backup snapshot without
  stale data or lock errors — `test/performance/release_performance_test.dart`.

## Pending physical Android device measurements

1. Cold start from process start to complete first home frame < 2 s on a
   midrange API 26+ device with 3–4 GB RAM and 50k rows (DB/isolate part
   separately reported).
2. List 60 fps while scrolling deeply, fast flings and filter switches (no
   frame > 16 ms from DB/mapping, stable memory), via Perfetto/DevTools.
3. Save p95 < 100 ms on target flash storage with `synchronous=FULL`
   (fallback to `NORMAL` only with a documented device measurement and retest).
4. Argon2id default profile 0.5–2 s corridor on the target device; if outside,
   measure low-end (32 MiB/t=3) or minimum (19 MiB/t=2) fallback and document;
   restore must still read every header profile.
5. Backup/restore 50k on device: peak memory, file/payload size, swap/journal
   crash tests, share/SAF `content://` behavior.
6. CSV 50k on device: isolate progress/cancel UI responsiveness and commit
   duration/freezes.
7. 12 E2E journeys on a physical Android device (`tool/ci.sh full`); smoke
   journeys 2/10/11 via `tool/ci.sh smoke` / pre-push.
