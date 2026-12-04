#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
runtime="${WARFRAME_TEST_RUNTIME:-$root/.build/warframe-evaluation/runtime}"
compiler="$root/.build/wine/tools/llvm-mingw-20251216-ucrt-macos-universal/bin/x86_64-w64-mingw32-clang"
scratch="$(mktemp -d "${TMPDIR:-/tmp}/warframe-sync.XXXXXXXX")"

cleanup() {
    for profile in 0 1; do
        env -i HOME="$scratch/home" PATH=/usr/bin:/bin WINEPREFIX="$scratch/prefix-$profile" \
            WINEMSYNC="$profile" "$runtime/bin/wineserver" -k >/dev/null 2>&1 || true
    done
    rm -rf "$scratch"
}
trap cleanup EXIT

mkdir "$scratch/home"
"$compiler" -O2 -Wall -Wextra -Werror "$root/Tests/sync-latency.c" -o "$scratch/sync.exe"

wine() {
    local profile="$1"
    shift
    /usr/bin/perl -e 'alarm 90; exec @ARGV or die "exec: $!"' -- env -i HOME="$scratch/home" \
        USER="$(id -un)" PATH=/usr/bin:/bin WINEPREFIX="$scratch/prefix-$profile" \
        WINESERVER="$runtime/bin/wineserver" WINEMSYNC="$profile" WINEESYNC=0 WINEDEBUG=-all \
        WINEDLLOVERRIDES='mscoree,mshtml,winemenubuilder.exe=' "$runtime/bin/wine" "$@"
}

for profile in 0 1; do
    wine "$profile" wineboot --init > "$scratch/boot-$profile.log" 2>&1
    wine "$profile" "$scratch/sync.exe" > "$scratch/verify-$profile.log" 2>&1
    if [ "$profile" -eq 1 ] && ! grep -qi 'msync: up and running' "$scratch/boot-$profile.log" "$scratch/verify-$profile.log"; then
        cat "$scratch/boot-$profile.log" "$scratch/verify-$profile.log" >&2
        echo 'MSync activation could not be verified.' >&2
        exit 1
    fi
done
printf 'profile\trun\tmicroseconds_per_round_trip\n'
for run in 1 2 3 4 5; do
    first=$((run % 2))
    for profile in "$first" "$((1 - first))"; do
        elapsed="$(wine "$profile" "$scratch/sync.exe" 2>"$scratch/stderr.log" | tr -d '\r')"
        printf '%s\t%s\t%s\n' "$profile" "$run" "$elapsed"
    done
done
