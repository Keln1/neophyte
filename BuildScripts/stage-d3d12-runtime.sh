#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
if [ "$#" -ne 2 ] || [ ! -x "$1/bin/wine" ] || [ -e "$2" ] || [ -L "$2" ]; then
    echo "Usage: $0 /path/to/built-wine /path/to/new-runtime" >&2
    exit 64
fi
runtime="$1"
destination="$2"
redist="${WARFRAME_REDIST_DIR:-$root/.build/d3dmetal}"
if [ ! -f "$redist/VERSION" ]; then
    echo "Import an official Apple evaluation image with BuildScripts/import-d3dmetal.sh." >&2
    exit 66
fi
shared="$redist/external/libd3dshared.dylib"
codesign --verify --strict -R '=anchor apple' "$shared"
codesign --verify --strict -R '=anchor apple' "$redist/external/D3DMetal.framework/D3DMetal"

stage="$(mktemp -d "$(dirname "$destination")/.runtime-stage.XXXXXXXX")"
trap 'rm -rf "$stage"' EXIT
ditto "$runtime" "$stage/runtime"
out="$stage/runtime"
ditto "$redist/external" "$out/lib/apple-d3dmetal/external"
ditto "$redist/licenses" "$out/share/licenses/d3dmetal"
cp "$redist/VERSION" "$redist/AppleImage.sha256" "$out/share/licenses/d3dmetal/"
for module in d3d12 d3d12core dxgi; do
    pe="$redist/wine/x86_64-windows/$module.dll"
    unix="$redist/wine/x86_64-unix/$module.so"
    test -f "$pe"
    test "$unix" -ef "$shared"
    install -m 644 "$pe" "$out/lib/wine/x86_64-windows/$module.dll"
    ln -sfn "../../apple-d3dmetal/external/libd3dshared.dylib" "$out/lib/wine/x86_64-unix/$module.so"
done
mv "$out" "$destination"
