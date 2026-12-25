#!/usr/bin/env bash
# Reproducible host benchmark procedure for the ticket 21 performance gates.
# Runs only tests tagged `benchmark` sequentially (--concurrency=1) with the
# Flutter version pinned in .fvmrc. Physical-device gates (cold-start home
# frame, 60 fps, target Argon2id corridor) remain a manual device run documented
# in docs/measurements.md.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# shellcheck source=tool/flutter_env.sh
source "$ROOT/tool/flutter_env.sh"
FLUTTER_BIN="$(find_pinned_flutter "$ROOT")"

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

echo "==> Tagged host performance gates (results: $SALDO_BENCHMARK_OUT)"
"$FLUTTER_BIN" test \
  test/performance/release_performance_test.dart \
  test/features/reports/monthly_report_performance_test.dart \
  test/features/backup/backup_restore_50k_test.dart \
  test/features/backup/backup_round_trip_test.dart \
  test/features/import/import_integration_test.dart \
  test/core/database/migration_test.dart \
  --tags benchmark \
  --concurrency=1 \
  --reporter expanded

echo "==> Metrics"
cat "$SALDO_BENCHMARK_OUT"
