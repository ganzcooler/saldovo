#!/usr/bin/env bash
# Reproducible host benchmark procedure for the ticket 21 performance gates.
# Measures host-side SQLite/isolate/UI-provider budgets with the pinned Flutter
# toolchain; physical-device gates (cold-start home frame, 60 fps, target
# Argon2id corridor) remain a manual device run documented in docs/measurements.md.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

pinned="$(python3 -c 'import json;print(json.load(open(".fvmrc"))["flutter"])')"
FLUTTER_BIN="${FLUTTER:-${HOME}/fvm/versions/${pinned}/bin/flutter}"
if [[ ! -x "$FLUTTER_BIN" ]]; then
  FLUTTER_BIN="$(command -v flutter || true)"
fi
if [[ -z "$FLUTTER_BIN" || ! -x "$FLUTTER_BIN" ]]; then
  echo "Flutter ${pinned} not found; install via FVM or set FLUTTER." >&2
  exit 1
fi

export SALDO_BENCHMARK_OUT="${SALDO_BENCHMARK_OUT:-$ROOT/build/benchmark_results.txt}"
mkdir -p "$(dirname "$SALDO_BENCHMARK_OUT")"
rm -f "$SALDO_BENCHMARK_OUT"

{
  echo "# Saldovo host benchmark $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "# uname: $(uname -a)"
  echo "# cpu: $(nproc) cores$(lscpu 2>/dev/null | awk -F: '/Model name/{gsub(/^ +/,"",$2); print " (" $2 ")"}' | head -1)"
  echo "# flutter: $("$FLUTTER_BIN" --version --machine 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("frameworkVersion", ""), d.get("dartSdkVersion", ""))' 2>/dev/null || true)"
  echo "# note: host-only; Android device gates are pending physical hardware (see docs/measurements.md)"
} >> "$SALDO_BENCHMARK_OUT"

echo "==> Host performance gates (results: $SALDO_BENCHMARK_OUT)"
"$FLUTTER_BIN" test \
  test/performance/release_performance_test.dart \
  test/features/reports/monthly_report_performance_test.dart \
  test/features/backup/backup_restore_50k_test.dart \
  test/features/backup/backup_round_trip_test.dart \
  test/features/import/import_integration_test.dart \
  test/core/database/migration_test.dart \
  test/core/database/query_plan_test.dart \
  --reporter expanded

echo "==> Metrics"
cat "$SALDO_BENCHMARK_OUT"
