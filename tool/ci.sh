#!/usr/bin/env bash
# Local quality pipeline for Saldovo. No hosted CI.
#
#   tool/ci.sh fast     format check, analyze (strict lints incl. riverpod_lint),
#                       unit + widget + golden tests
#   tool/ci.sh smoke    fast + smoke E2E journeys 2, 10, 11 on a connected
#                       Android device (pre-push)
#   tool/ci.sh full     fast + complete E2E suite on a connected Android device
#                       + release APK build + no-INTERNET manifest check
#   tool/ci.sh release  release APK build + no-INTERNET manifest check (host only)
#
# Device E2E modes require a physically connected Android device (set
# ANDROID_SERIAL if more than one is attached). Emulators are not used for the
# release performance/device gates.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# shellcheck source=tool/flutter_env.sh
source "$ROOT/tool/flutter_env.sh"
FLUTTER_BIN="$(find_pinned_flutter "$ROOT")"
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

SMOKE_JOURNEYS=(
  integration_test/journeys/journey_02_capture_expense_test.dart
  integration_test/journeys/journey_10_backup_restore_test.dart
  integration_test/journeys/journey_11_recurring_test.dart
)

run_fast() {
  echo "==> Format check"
  "$DART_BIN" format --set-exit-if-changed --output=none lib test integration_test tool

  echo "==> Analyze (flutter analyze incl. analyzer plugins, strict casts/inference/raw types)"
  "$FLUTTER_BIN" analyze --fatal-infos --fatal-warnings

  echo "==> Unit, widget, golden and accessibility tests (benchmark-tagged excluded)"
  "$FLUTTER_BIN" test --exclude-tags=benchmark
}

is_emulator_property() {
  local adb_bin="$1"
  local serial="$2"
  local qemu
  qemu="$("$adb_bin" -s "$serial" shell getprop ro.kernel.qemu 2>/dev/null | tr -d '\r\n' || true)"
  [[ "$qemu" == "1" ]]
}

detect_android_device() {
  local adb_bin=""
  if [[ -n "${ANDROID_HOME:-}" && -x "${ANDROID_HOME}/platform-tools/adb" ]]; then
    adb_bin="${ANDROID_HOME}/platform-tools/adb"
  elif command -v adb >/dev/null 2>&1; then
    adb_bin="$(command -v adb)"
  fi
  if [[ -z "$adb_bin" ]]; then
    echo "adb not found. E2E requires a connected physical Android device." >&2
    return 1
  fi

  local devices=()
  local serial
  while IFS= read -r line; do
    if [[ -n "$line" ]]; then
      devices+=("$line")
    fi
  done < <("$adb_bin" devices | awk 'NR > 1 && $2 == "device" {print $1}')

  if [[ -n "${ANDROID_SERIAL:-}" ]]; then
    if [[ "$ANDROID_SERIAL" == emulator-* ]]; then
      echo "ANDROID_SERIAL=$ANDROID_SERIAL is an emulator serial. Smoke/full E2E require a physical Android device." >&2
      return 1
    fi
    local found=0
    for serial in "${devices[@]}"; do
      if [[ "$serial" == "$ANDROID_SERIAL" ]]; then
        found=1
        break
      fi
    done
    if [[ "$found" -ne 1 ]]; then
      echo "ANDROID_SERIAL=$ANDROID_SERIAL is not a connected Android device in state 'device'." >&2
      return 1
    fi
    if is_emulator_property "$adb_bin" "$ANDROID_SERIAL"; then
      echo "ANDROID_SERIAL=$ANDROID_SERIAL reports ro.kernel.qemu=1 (emulator). Smoke/full E2E require a physical Android device." >&2
      return 1
    fi
    printf '%s\n' "$ANDROID_SERIAL"
    return 0
  fi

  local physical=()
  local emulators=()
  for serial in "${devices[@]}"; do
    if [[ "$serial" == emulator-* ]] || is_emulator_property "$adb_bin" "$serial"; then
      emulators+=("$serial")
    else
      physical+=("$serial")
    fi
  done

  if [[ ${#physical[@]} -eq 0 ]]; then
    if [[ ${#emulators[@]} -gt 0 ]]; then
      echo "Only Android emulators are connected (${emulators[*]}). Smoke/full E2E require a physical Android device." >&2
    else
      echo "No connected Android device (adb devices is empty)." >&2
    fi
    echo "Smoke/full E2E require a physical Android device; connect one or set ANDROID_SERIAL." >&2
    return 1
  fi
  if [[ ${#physical[@]} -gt 1 ]]; then
    echo "Multiple Android devices connected; set ANDROID_SERIAL to one of: ${physical[*]}" >&2
    return 1
  fi
  printf '%s\n' "${physical[0]}"
}

run_smoke_e2e() {
  local device
  device="$(detect_android_device)"
  echo "==> Smoke E2E journeys 2, 10, 11 on Android device ${device}"
  "$FLUTTER_BIN" test "${SMOKE_JOURNEYS[@]}" -d "$device"
}

run_full_e2e() {
  local device
  device="$(detect_android_device)"
  echo "==> Complete E2E suite (12 journeys) on Android device ${device}"
  "$FLUTTER_BIN" test integration_test -d "$device"
}

run_release_apk_check() {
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
  local badging
  badging="$("$aapt2" dump badging "$apk")"
  if ! printf '%s\n' "$badging" | grep -q "package: name='de.saldovo.app'"; then
    echo "FAIL: release APK package name is not de.saldovo.app" >&2
    exit 1
  fi
  if ! printf '%s\n' "$badging" | grep -q "application-label:'Saldovo'"; then
    echo "FAIL: release APK label is not Saldovo" >&2
    exit 1
  fi
  if ! printf '%s\n' "$badging" | grep -q "minSdkVersion:'26'"; then
    echo "FAIL: release APK minSdkVersion is not 26" >&2
    exit 1
  fi
  echo "OK: release APK package de.saldovo.app, label Saldovo, minSdk 26"
}

run_smoke() {
  run_fast
  run_smoke_e2e
}

run_full() {
  run_fast
  run_full_e2e
  run_release_apk_check
}

case "${1:-}" in
  fast)
    run_fast
    ;;
  smoke)
    run_smoke
    ;;
  full)
    run_full
    ;;
  release)
    run_release_apk_check
    ;;
  *)
    echo "Usage: tool/ci.sh fast|smoke|full|release" >&2
    exit 2
    ;;
esac
