## Agent skills

### Issue tracker

Issues live as local markdown files under `.scratch/<feature-slug>/`. See `docs/agents/issue-tracker.md`.

### Triage labels

Default canonical roles, label strings equal to role names. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context. See `docs/agents/domain.md`.

## Local pipeline

- Flutter is pinned to 3.50.4 in `.fvmrc`; `tool/flutter_env.sh` verifies the pinned version for both `tool/ci.sh` and `tool/benchmark.sh`.
- `tool/ci.sh fast` runs format check, `flutter analyze` (strict casts/inference/raw types, lints incl. riverpod_lint), and unit + widget + golden + accessibility/error tests via `flutter test --exclude-tags=benchmark`.
- `tool/ci.sh smoke` runs `fast` + Smoke E2E journeys 2, 10, 11 on a connected physical Android device (pre-push).
- `tool/ci.sh full` adds all 12 E2E journeys on a connected Android device, release APK build and no-`INTERNET` manifest check; `tool/ci.sh release` runs only the APK/manifest gate on the host.
- `.githooks/pre-push` runs `smoke`; enable with `git config core.hooksPath .githooks`. No hosted CI.
- `tool/benchmark.sh` runs the `benchmark`-tagged host 50k performance gates with pinned Flutter and `--concurrency=1`, writing metrics to `build/benchmark_results.txt`; device measurements remain pending. See `docs/accessibility-matrix.md`, `docs/measurements.md`, `docs/release-checklist.md`.
- Golden tests use `test/fixtures/fonts/` loaded via `FontLoader`; do not add app font assets (`spec §5.2`).
