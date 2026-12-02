#!/usr/bin/env bash
set -euo pipefail
program=$(realpath "$1")
shift
sandbox=$(mktemp -d)
trap 'rm -rf -- "$sandbox"' EXIT

export XDG_CONFIG_HOME="$sandbox/config" XDG_DATA_HOME="$sandbox/data"
export XDG_CACHE_HOME="$sandbox/cache" XDG_STATE_HOME="$sandbox/state"
export XDG_RUNTIME_DIR="$sandbox/runtime"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
mkdir -m 700 -p "$XDG_RUNTIME_DIR" "$XDG_CONFIG_HOME/fancy.ai" "$sandbox/db"
printf '[storage]\ndatabaseFolder=%s\n' "$sandbox/db" > "$XDG_CONFIG_HOME/fancy.ai/fancy.ai.conf"

status=0
timeout 12s "$program" --smoke-test "$@" > "$sandbox/log" 2>&1 || status=$?
if (( status != 0 )) || ! grep -q 'Main window loaded' "$sandbox/log" ||
    grep -Ei 'failed to load component|TypeError|ReferenceError|binding loop|cannot assign|required property.*not' "$sandbox/log"; then
    cat "$sandbox/log" >&2
    exit 1
fi
