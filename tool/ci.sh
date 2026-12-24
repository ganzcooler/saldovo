#!/usr/bin/env bash
# Local quality pipeline for Saldovo. No hosted CI.
#
#   tool/ci.sh fast  format check, analyze (lints incl. riverpod_lint), unit + widget tests
#   tool/ci.sh full  fast + E2E on connected device + release APK + manifest permission check

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

flutter_version() {
  local bin="$1"
  "$bin" --version --machine 2>/dev/null |
    python3 -c 'import json,sys; print(json.load(sys.stdin).get("frameworkVersion", ""))' 2>/dev/null ||
    true
}

find_flutter() {
  local pinned=""
  if [[ -f .fvmrc ]] && command -v python3 >/dev/null 2>&1; then
    pinned="$(python3 -c 'import json;print(json.load(open(".fvmrc"))["flutter"])')"
  fi

  local candidates=()
  if [[ -n "${FLUTTER:-}" ]]; then
    candidates+=("$FLUTTER")
  fi
  if [[ -n "$pinned" && -x "${HOME}/fvm/versions/${pinned}/bin/flutter" ]]; then
    candidates+=("${HOME}/fvm/versions/${pinned}/bin/flutter")
  fi
  if [[ -x "${HOME}/fvm/default/bin/flutter" ]]; then
    candidates+=("${HOME}/fvm/default/bin/flutter")
  fi
  if command -v flutter >/dev/null 2>&1; then
    candidates+=("$(command -v flutter)")
  fi

  if [[ -z "$pinned" ]]; then
    if [[ ${#candidates[@]} -gt 0 ]]; then
      printf '%s\n' "${candidates[0]}"
      return
    fi
    echo "Flutter SDK not found. Install Flutter or set FLUTTER." >&2
    return 1
  fi

  local candidate actual
  for candidate in "${candidates[@]}"; do
    if [[ ! -x "$candidate" ]]; then
      continue
    fi
    actual="$(flutter_version "$candidate")"
    if [[ "$actual" == "$pinned" ]]; then
      printf '%s\n' "$candidate"
      return
    fi
  done
  echo "Flutter ${pinned} (pinned in .fvmrc) not found. Install it with FVM or set FLUTTER to that version." >&2
  return 1
}

FLUTTER_BIN="$(find_flutter)"
FLUTTER_DIR="$(dirname "$FLUTTER_BIN")"
DART_BIN="${FLUTTER_DIR}/dart"
if [[ ! -x "$DART_BIN" ]]; then
  DART_BIN="$(command -v dart)"
fi

if [[ -z "${JAVA_HOME:-}" && -x "${HOME}/develop/jdk-17/bin/java" ]]; then
  export JAVA_HOME="${HOME}/develop/jdk-17"
fi
if [[ -z "${ANDROID_HOME:-}" && -d "${HOME}/Android/Sdk" ]]; then
  export ANDROID_HOME="${HOME}/Android/Sdk"
fi
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
if [[ -n "${JAVA_HOME:-}" ]]; then
  export PATH="${JAVA_HOME}/bin:${PATH}"
fi
if [[ -n "${ANDROID_HOME:-}" ]]; then
  export PATH="${ANDROID_HOME}/platform-tools:${PATH}"
fi

run_fast() {
  echo "==> Format check"
  "$DART_BIN" format --set-exit-if-changed --output=none lib test integration_test tool

  echo "==> Analyze (flutter analyze incl. analyzer plugins)"
  "$FLUTTER_BIN" analyze --fatal-infos --fatal-warnings

  echo "==> Unit and widget tests"
  "$FLUTTER_BIN" test
}

run_full() {
  run_fast

  echo "==> E2E tests (requires connected Android device/emulator)"
  "$FLUTTER_BIN" test integration_test

  echo "==> Release APK"
  "$FLUTTER_BIN" build apk --release

  echo "==> Release manifest check: no INTERNET permission"
  local apk="build/app/outputs/flutter-apk/app-release.apk"
  if [[ ! -f "$apk" ]]; then
    echo "Release APK not found at $apk" >&2
    exit 1
  fi
  local aapt2=""
  if [[ -n "${ANDROID_HOME:-}" ]]; then
    local candidate
    for candidate in "${ANDROID_HOME}"/build-tools/*/aapt2; do
      if [[ -x "$candidate" ]]; then
        aapt2="$candidate"
      fi
    done
  fi
  if [[ -z "$aapt2" ]] && command -v aapt2 >/dev/null 2>&1; then
    aapt2="$(command -v aapt2)"
  fi
  if [[ -z "$aapt2" ]]; then
    echo "aapt2 not found; cannot inspect release manifest." >&2
    exit 1
  fi
  local permissions
  permissions="$("$aapt2" dump permissions "$apk")"
  if printf '%s\n' "$permissions" | grep -q 'android.permission.INTERNET'; then
    echo "FAIL: release APK declares android.permission.INTERNET" >&2
    exit 1
  fi
  echo "OK: release APK has no INTERNET permission"
}

case "${1:-}" in
  fast)
    run_fast
    ;;
  full)
    run_full
    ;;
  *)
    echo "Usage: tool/ci.sh fast|full" >&2
    exit 2
    ;;
esac
