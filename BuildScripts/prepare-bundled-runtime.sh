#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
: "${WARFRAME_DATA_DIR:?}" "${WARFRAME_REDIST_DIR:?}" "${WARFRAME_BASE_RUNTIME:?}"
test "$#" -eq 1
mkdir -p "$WARFRAME_DATA_DIR"
/usr/bin/arch -x86_64 /usr/bin/true
if [ ! -f "$WARFRAME_REDIST_DIR/VERSION" ]; then
    scratch="$(mktemp -d "$WARFRAME_DATA_DIR/.image.XXXXXXXX")"
    trap 'rm -rf "$scratch"' EXIT
    cp "$1" "$scratch/Apple.dmg"
    "$root/BuildScripts/import-d3dmetal.sh" "$scratch/Apple.dmg"
fi
"$root/BuildScripts/stage-d3d12-runtime.sh" "$WARFRAME_BASE_RUNTIME" "$WARFRAME_DATA_DIR/runtime"
