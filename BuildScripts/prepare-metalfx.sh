#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
evaluation="${WARFRAME_DATA_DIR:-$root/.build/warframe-evaluation}"
runtime="$evaluation/runtime"
prefix="$evaluation/prefix"
redist="${WARFRAME_REDIST_DIR:-$root/.build/d3dmetal}"
shared="$runtime/lib/apple-d3dmetal/external/libd3dshared.dylib"
test -d "$prefix/drive_c/windows/system32"
codesign --verify --strict -R '=anchor apple' "$shared"

wine() {
    env -i HOME="$evaluation/home" USER="$(id -un)" PATH=/usr/bin:/bin \
        WINESERVER="$runtime/bin/wineserver" WINEPREFIX="$prefix" \
        WINEMSYNC="${WARFRAME_MSYNC:-1}" WINEESYNC=0 WINEDEBUG=-all WINEDLLOVERRIDES='mscoree,mshtml,winemenubuilder.exe=' \
        "$runtime/bin/wine" "$@"
}

if wine tasklist /NH | grep -Ei 'Launcher\.exe|Warframe\.x64\.exe' >/dev/null; then
    echo "Close the Warframe launcher and game before preparing MetalFX." >&2
    exit 73
fi
backup="$evaluation/backups/metalfx"
mkdir -p "$backup"
if [ ! -e "$evaluation/metalfx-enabled" ]; then
    for module in nvapi64 nvngx; do
        original="$prefix/drive_c/windows/system32/$module.dll"
        if [ -f "$original" ] && [ ! -e "$backup/$module.dll" ]; then
            cp -p "$original" "$backup/$module.dll"
        fi
    done
fi
for module in nvapi64 nvngx; do
    vendor="$module"
    if [ "$module" = nvngx ]; then vendor=nvngx-on-metalfx; fi
    test "$redist/wine/x86_64-unix/$vendor.so" -ef "$redist/external/libd3dshared.dylib"
    for folder in "$runtime/lib/wine/x86_64-windows" "$prefix/drive_c/windows/system32"; do
        install -m 644 "$redist/wine/x86_64-windows/$vendor.dll" "$folder/$module.dll"
    done
    ln -sfn '../../apple-d3dmetal/external/libd3dshared.dylib' "$runtime/lib/wine/x86_64-unix/$module.so"
done
wine reg add 'HKLM\Software\NVIDIA Corporation\Global\NGXCore' /v FullPath \
    /t REG_SZ /d 'C:\windows\system32' /f
touch "$evaluation/metalfx-enabled"
