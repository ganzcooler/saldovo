#!/usr/bin/env bash
# Shared pinned-Flutter detection for local scripts.
# Source this file, then call find_pinned_flutter <repo-root>.

flutter_framework_version() {
  local bin="$1"
  "$bin" --version --machine 2>/dev/null |
    python3 -c 'import json,sys; print(json.load(sys.stdin).get("frameworkVersion", ""))' 2>/dev/null ||
    true
}

# Prints the path to a Flutter binary matching .fvmrc, or fails with a clear
# message. The version is verified against `flutter --version --machine`; a
# fallback to an arbitrary `flutter` is never accepted for a pinned repo.
find_pinned_flutter() {
  local root="${1:-$(pwd)}"
  local pinned=""
  if [[ -f "${root}/.fvmrc" ]]; then
    if ! command -v python3 >/dev/null 2>&1; then
      echo "python3 is required to read ${root}/.fvmrc" >&2
      return 1
    fi
    pinned="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["flutter"])' "${root}/.fvmrc")"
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
      return 0
    fi
    echo "Flutter SDK not found. Install Flutter or set FLUTTER." >&2
    return 1
  fi

  local candidate actual
  for candidate in "${candidates[@]}"; do
    if [[ ! -x "$candidate" ]]; then
      continue
    fi
    actual="$(flutter_framework_version "$candidate")"
    if [[ "$actual" == "$pinned" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  echo "Flutter ${pinned} (pinned in .fvmrc) not found. Install it with FVM or set FLUTTER to that version." >&2
  return 1
}
