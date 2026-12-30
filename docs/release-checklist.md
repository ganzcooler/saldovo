# Release checklist and gates (Ticket 21 / spec §13.3)

The local pipeline has no hosted CI. `tool/ci.sh fast` runs on every change;
`.githooks/pre-push` runs `tool/ci.sh smoke` (fast + E2E journeys 2, 10, 11 on
a connected Android device); `tool/ci.sh full` is the manual pre-merge/pre-release
run (fast + all 12 E2E journeys + release APK + manifest check).

## Gate status (host-verifiable items executed on 2026-12-25)

| Gate | Evidence / command | Status |
|---|---|---|
| Format, analyze (strict casts/inference/raw types, lints incl. riverpod_lint), unit/widget/golden tests | `tool/ci.sh fast` | Host verified |
| 12 E2E journeys as separate files, production DB opener/bootstrap/migration on a real file DB, real router/crypto, platform-edge mocks, injectable clocks | `integration_test/journeys/journey_01..12_*_test.dart`; `integration_test/support/journey_harness.dart`. File picker uses production `FilePickerAndroid` with mocked method channel; local_auth uses mocked Android Pigeon channels plus legacy method channel; share/package_info use method-channel mocks; path_provider is overridden at `PathProviderPlatform` because `path_provider_android` 2.3.2 uses JNI/FFI, not a method channel. | Code/analyze verified; **on-device execution pending (no device connected)** |
| Smoke journeys 2, 10, 11 wired into pre-push | `.githooks/pre-push` -> `tool/ci.sh smoke` | Wired; on-device execution pending |
| Release APK builds and manifest contains no `INTERNET`, package `de.saldovo.app`, label `Saldovo`, minSdk 26 | `tool/ci.sh release` (also part of `full`) | Host verified 2026-12-25: 71.0 MB APK, package/label/minSdk OK, permissions `USE_BIOMETRIC`, `USE_FINGERPRINT`, app dynamic-receiver only, no `INTERNET` |
| Accessibility matrix | `docs/accessibility-matrix.md`, `test/a11y/*` | Automated host tests pass; TalkBack/Switch Access/device checks pending |
| Goldens with bundled test fonts (Roboto Apache-2.0 + Material Icons CC BY 4.0, no app font asset) | `test/goldens/*_test.dart` + PNGs, `test/fixtures/fonts/README.md`, `test/platform/android_config_test.dart` (license README/License header agreement) | Host verified |
| Error injection (SQLITE_FULL rollback/retry, corrupt bootstrap DB, restore/journal/reset/catch-up) | `test/features/errors/error_injection_test.dart` + existing backup/reset/recurring/bootstrap suites | Host verified |
| 50k performance host gates and query plans | `tool/benchmark.sh` (pinned Flutter, tagged `benchmark` tests, `--concurrency=1`; fast excludes the tag), `test/performance/*`, `test/core/database/query_plan_test.dart`, `test/features/reports/monthly_report_performance_test.dart`, backup/import/migration 50k tests | Host verified; physical-device budgets pending (see `docs/measurements.md`) |
| `synchronous=FULL`, WAL, FKs, busy timeout, cache, temp_store=MEMORY, no mmap_size | `test/core/database/database_config_test.dart` | Host verified |
| `PRAGMA optimize` after fresh v1 open, import commit and restore verification (code also covers the future `hadUpgrade` path; no upgrade exists yet) | `test/performance/release_performance_test.dart` | Host verified |
| Schema v1 (only released version) fresh creation with 50k, `foreign_key_check`, FTS rebuild; no upgrade migration path exists yet | `test/core/database/migration_test.dart` | Host verified |
| GPL-3.0 license bundled and shown in-app; no telemetry/network; financial data absent from logs | `LICENSE`, `assets/licenses/GPL-3.0.txt`, `test/platform/release_gates_test.dart`, `test/core/logging/logging_test.dart` | Host verified |
| App label `Saldovo`, `de.saldovo.app`, adaptive icon kit "Zwei Hälften", no custom splash/legacy PNGs, `FLAG_SECURE`, Auto Backup/Device Transfer excluded | `test/platform/android_config_test.dart`, `test/platform/release_gates_test.dart` | Host verified |
| No open product decisions | Spec §15; ADRs 0001–0007; this checklist | None open |

## Integration-test runner

All 12 journeys use `package:integration_test` with the modern
`flutter test integration_test -d <device>` runner (`tool/ci.sh`). They
intentionally do not use `flutter_driver`, `test_driver/integration_test.dart`,
or `enableFlutterDriverExtension()` from the legacy skill workflow.

## Manual device gates (pending, require physical Android device)

1. Run all 12 journeys: `tool/ci.sh full` (smoke subset via `tool/ci.sh smoke`).
2. Cold start < 2 s to first complete home frame (DB open/migration/first
   query + Flutter first frame) on midrange API 26+/3–4 GB RAM with 50k rows.
3. 60 fps scrolling, deep keyset pages, fast flings and filter switches
   (Perfetto/DevTools: no frame > 16 ms from DB/mapping).
4. Save p95 < 100 ms on target flash storage with `synchronous=FULL`
   (fallback `NORMAL` only with documented measurement and retest).
5. Argon2id default profile timing corridor 0.5–2 s on target device; if out
   of corridor, measure and document low-end (32 MiB/t=3) or minimum
   (19 MiB/t=2) fallback profile; restore supports all profiles.
6. CSV import 50k on device isolate: progress, cancel before commit,
   rollback, UI responsiveness.
7. Backup/restore 50k on device: memory peak, 64 MiB file/128 MiB payload
   limits, Argon2id timing, journal/swap.
8. Android manual security/UX: `adb shell bmgr backupnow de.saldovo.app` +
   Logcat shows no data; D2D transfer excludes everything; SAF/FileProvider
   share (`content://`, `application/octet-stream`); biometric/PIN fallback
   and lockout; swipe/Recents screenshot block (`FLAG_SECURE`); launcher icon
   on physical launchers (parallax, themed/monochrome).
9. Manual accessibility pass (TalkBack, Switch Access, external keyboard,
   system 200 % text, reduced motion, landscape, 48 dp comfort).

## Release packaging note

`android/app/build.gradle.kts` currently signs local release builds with the
debug signing config (marked with a TODO in the file). Configure the
production/upload keystore before publishing to a store; this is release
packaging configuration, not an open product decision.
