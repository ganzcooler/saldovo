## Agent skills

### Issue tracker

Issues live as local markdown files under `.scratch/<feature-slug>/`. See `docs/agents/issue-tracker.md`.

### Triage labels

Default canonical roles, label strings equal to role names. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context. See `docs/agents/domain.md`.

## Local pipeline

- Flutter is pinned to 3.50.4 in `.fvmrc`.
- `tool/ci.sh fast` runs format check, `flutter analyze` (incl. riverpod_lint), unit + widget tests.
- `tool/ci.sh full` adds E2E on a connected Android device, release APK build and no-`INTERNET` manifest check.
- `.githooks/pre-push` runs `fast`; enable with `git config core.hooksPath .githooks`. No hosted CI.
