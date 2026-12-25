# Saldovo

Local-first personal finance app for Android (Flutter). UI in German, code and
database in English. GPL-3.0, no telemetry, no cloud.

## Toolchain

- Flutter **3.50.4**, pinned in `.fvmrc` (FVM).
- JDK 17 and Android SDK (minSdk 26, `applicationId`/`namespace` `de.saldovo.app`).
- Dart package name `saldovo`.

With FVM installed:

```sh
fvm install
fvm flutter pub get
fvm flutter run
```

## Local quality pipeline

There is **no hosted CI**. Everything runs locally:

```sh
tool/ci.sh fast     # format, analyze (strict + riverpod_lint), unit/widget/golden/a11y/error tests (benchmark-tagged excluded)
tool/ci.sh smoke    # fast + smoke E2E journeys 2, 10, 11 on a connected physical Android device
tool/ci.sh full     # fast + all 12 E2E journeys + release APK + no-INTERNET manifest check
tool/ci.sh release  # release APK build + package/label/no-INTERNET manifest check (host only)
tool/benchmark.sh   # tagged 50k host performance gates, pinned Flutter, --concurrency=1 -> build/benchmark_results.txt
```

Enable the pre-push hook once per clone:

```sh
git config core.hooksPath .githooks
```

`.githooks/pre-push` runs `tool/ci.sh smoke` (always `fast` plus the smoke E2E
journeys 2, 10 and 11) and rejects direct pushes to `main`/`master`. Run
`tool/ci.sh full` manually before merge/release on a machine with a connected
physical Android device. Never push directly to `main`.

Golden tests use bundled test-only fonts from `test/fixtures/fonts/` (Roboto,
Apache-2.0; Material Icons, CC BY 4.0; copied from the pinned Flutter SDK, not
app font assets). Heavy wall-clock performance gates are tagged `benchmark`,
excluded from `fast`/pre-push and run sequentially by `tool/benchmark.sh` with
the pinned Flutter version from `.fvmrc`. Performance gates and the reproducible
host benchmark live in `test/performance/`, `tool/benchmark.sh`,
`docs/measurements.md`, `docs/accessibility-matrix.md` and
`docs/release-checklist.md`.

## Code generation

```sh
fvm dart run build_runner build   # drift, freezed, go_router_builder + riverpod_generator
fvm dart run drift_dev schema dump lib/core/database/app_database.dart lib/core/database/schemas/
fvm flutter gen-l10n              # German ARB -> lib/core/l10n/gen
```

Generated files (`*.g.dart`, `*.freezed.dart`, `lib/core/l10n/gen/`) are
committed so the local pipeline does not need to regenerate them. Schema
snapshots are checked in under `lib/core/database/schemas/`.

## Structure

- `lib/app/` – root app widget and bootstrap state machine (`app/bootstrap/`).
- `lib/core/` – cross-cutting: drift database/schema v1 (FTS5, indexes,
  pragmas, logical tables), router/shell/NotFound, theme (fixed D tokens, no
  dynamic colour), l10n/formatting, typed `AppFailure` errors, diagnostics
  export, logging, shared widgets.
- `lib/features/<feature>/{data,domain,presentation}` – feature-first slices.
  Domain models are freezed classes; drift rows/repositories and
  `data/mappers/` stay in `data/`. Presentation never imports drift;
  cross-feature access goes through repository interfaces.
- `android/` – platform config (no release `INTERNET` permission, `FLAG_SECURE`,
  Auto Backup/Device Transfer disabled, adaptive icon).

## Security guardrails

- Release manifest declares no `INTERNET` permission; only debug/profile
  manifests add it for Flutter tooling.
- `FLAG_SECURE` blocks screenshots and Recents previews app-wide.
- Android Auto Backup and Device Transfer are disabled via `allowBackup="false"`
  plus `backup_rules.xml` and `data_extraction_rules.xml`.
- No telemetry, no remote logging. Release writes warnings/errors to rotating
  local files (max. 20 MiB total) without financial data; debug logs to console.
