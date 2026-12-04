#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
work="$root/.build/wine"
runtime="$work/runtime"
mingw="$work/tools/llvm-mingw-20251216-ucrt-macos-universal/bin"
mode="${1:-win32}"
case "$mode" in
    win32|https|d3d12|audio) ;;
    *) echo "Usage: $0 [win32|https|d3d12|audio]" >&2; exit 64 ;;
esac
if [ "$mode" = https ]; then
    runtime="$work/runtime-tls"
fi
runtime="${WARFRAME_TEST_RUNTIME:-$runtime}"
test -x "$runtime/bin/wine"
test -x "$runtime/bin/wineserver"

scratch="$(mktemp -d "${TMPDIR:-/tmp}/warframe-wine-test.XXXXXXXX")"
mkdir "$scratch/home"
cleanup() {
    env -i HOME="$scratch/home" PATH=/usr/bin:/bin WINEPREFIX="$scratch/prefix" \
        WINEMSYNC="${WARFRAME_TEST_MSYNC:-0}" WINEESYNC=0 \
        "$runtime/bin/wineserver" -k >/dev/null 2>&1 || true
    rm -rf "$scratch"
}
trap cleanup EXIT

bounded() {
    /usr/bin/perl -e 'alarm 90; exec @ARGV or die "exec: $!"' -- "$@"
}

wine() {
    bounded env -i HOME="$scratch/home" USER="$(id -un)" PATH=/usr/bin:/bin \
        WINESERVER="$runtime/bin/wineserver" WINEPREFIX="$scratch/prefix" \
        WINEMSYNC="${WARFRAME_TEST_MSYNC:-0}" WINEESYNC=0 \
        WINEDEBUG=-all WINEDLLOVERRIDES='mscoree,mshtml,winemenubuilder.exe=' "$runtime/bin/wine" "$@"
}

if [ "$mode" = d3d12 ]; then
    "$root/BuildScripts/stage-d3d12-runtime.sh" "$runtime" "$scratch/runtime"
    runtime="$scratch/runtime"
    shared="$runtime/lib/apple-d3dmetal/external/libd3dshared.dylib"
    "$mingw/x86_64-w64-mingw32-clang++" -Wall -Wextra -Werror -static \
        "$root/Tests/d3d12-smoke.cpp" -ld3d12 -o "$scratch/d3d12.exe"
    wine wineboot --init
    bounded env -i HOME="$scratch/home" USER="$(id -un)" PATH=/usr/bin:/bin \
        WINESERVER="$runtime/bin/wineserver" WINEPREFIX="$scratch/prefix" \
        WINEMSYNC="${WARFRAME_TEST_MSYNC:-0}" WINEESYNC=0 \
        WINEDEBUG='-all,err+all,+loaddll' WINEDLLOVERRIDES='mscoree,mshtml,winemenubuilder.exe,winedbg.exe=' \
        CX_APPLEGPTK_LIBD3DSHARED_PATH="$shared" DYLD_PRINT_LIBRARIES=1 \
        "$runtime/bin/wine" "$scratch/d3d12.exe" 2>"$scratch/dyld.log" || {
            grep -E 'err:|Unhandled|failed|D3DMetal.framework' "$scratch/dyld.log" | tail -25 >&2
            exit 1
        }
    if ! grep -E 'D3DMetal.framework/.*D3DMetal' "$scratch/dyld.log"; then
        echo "D3DMetal framework load was not observed." >&2
        exit 1
    fi
    exit 0
fi

ditto "$runtime" "$scratch/runtime"
runtime="$scratch/runtime"
wine wineboot --init
if [ "$mode" = https ]; then
    "$mingw/x86_64-w64-mingw32-clang" -Wall -Wextra -Werror \
        "$root/Tests/https-smoke.c" -lwinhttp -o "$scratch/https.exe"
    wine "$scratch/https.exe"
    exit 0
fi

if [ "$mode" = audio ]; then
    "$mingw/x86_64-w64-mingw32-clang" -Wall -Wextra -Werror \
        "$root/Tests/audio-endpoint.c" -lole32 -luuid -o "$scratch/audio-endpoint.exe"
    wine "$scratch/audio-endpoint.exe"
    exit 0
fi

for target in x86_64 i686; do
    "$mingw/$target-w64-mingw32-clang" -Wall -Wextra -Werror \
        "$root/Tests/win32-smoke.c" -ladvapi32 -o "$scratch/$target.exe"
    wine "$scratch/$target.exe"
done
