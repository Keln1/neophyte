#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
work="$root/.build/wine"
variant="${1:-baseline}"
case "$variant" in
    baseline|tls) ;;
    *) echo "Usage: $0 [baseline|tls]" >&2; exit 64 ;;
esac
downloads="$work/downloads"
tools="$work/tools"
mkdir -p "$downloads" "$tools"

fetch() {
    local url="$1" digest="$2" file="$3"
    if [ ! -f "$file" ]; then
        curl --fail --location --retry 2 --silent --show-error "$url" -o "$file.partial"
        printf '%s  %s\n' "$digest" "$file.partial" | shasum -a 256 -c -
        mv "$file.partial" "$file"
    fi
    printf '%s  %s\n' "$digest" "$file" | shasum -a 256 -c -
}

export PATH="/usr/bin:/bin:/usr/sbin:/sbin"
export MACOSX_DEPLOYMENT_TARGET=27.0
export SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
clang="$(xcrun --find clang)"
clangxx="$(xcrun --find clang++)"
host="x86_64-apple-darwin$(uname -r)"
jobs="${WARFRAME_BUILD_JOBS:-6}"
/usr/bin/arch -x86_64 /usr/bin/true

cx="$downloads/crossover-sources-26.3.0.tar.gz"
bison="$downloads/bison-3.8.2.tar.xz"
mingw="$downloads/llvm-mingw-20251216-ucrt-macos-universal.tar.xz"
fetch https://media.codeweavers.com/pub/crossover/source/crossover-sources-26.3.0.tar.gz \
    ac99c8ca4b3848f3e81784135f023df266b61c2345726ea55a50b3e030dd6872 "$cx"
fetch https://ftp.gnu.org/gnu/bison/bison-3.8.2.tar.xz \
    9bba0214ccf7f1079c5d59210045227bcf619519840ebfa80cd3849cff5a5bf2 "$bison"
fetch https://github.com/mstorsjo/llvm-mingw/releases/download/20251216/llvm-mingw-20251216-ucrt-macos-universal.tar.xz \
    38bb5e48ec3e0ce95fb901f4efff0bd6ffa966d1b32539a6510af816a959d160 "$mingw"

source="$work/sources/wine"
[ -f "$source/configure" ] || tar -xf "$cx" -C "$work" sources/wine
patch_file="$root/WinePatches/0001-build-without-host-vulkan.patch"
if ! git -C "$source" apply --reverse --check "$patch_file" 2>/dev/null; then
    git -C "$source" apply "$patch_file"
fi
driver_stamp="$source/.warframe-recall-878223c"
if [ ! -f "$driver_stamp" ]; then
    for patch_file in "$root"/WinePatches/Recall/wine-{v1-canvas,mouselook,winemac-activation}.patch; do
        git -C "$source" apply --whitespace=nowarn "$patch_file"
    done
    touch "$driver_stamp"
fi
for patch_file in "$root"/WinePatches/Recall/wine-win32u-display-log.patch "$root"/WinePatches/000{2,3,4}-*.patch; do
    if ! git -C "$source" apply --reverse --check "$patch_file" 2>/dev/null; then
        git -C "$source" apply "$patch_file"
    fi
done
freetype_archive="$downloads/freetype-2.13.3.tar.xz"
fetch https://download.savannah.gnu.org/releases/freetype/freetype-2.13.3.tar.xz \
    0550350666d427c74daeb85d5ac7bb353acba5f76956395995311a9c6f063289 "$freetype_archive"
freetype="$work/freetype-2.13.3"
deps="$work/dependencies"
[ -f "$freetype/configure" ] || tar -xf "$freetype_archive" -C "$work"
if [ ! -f "$deps/lib/libfreetype.6.dylib" ]; then
    (
        cd "$freetype"
        ./configure --prefix="$deps" --build="$host" --host="$host" \
            --without-png --without-harfbuzz --without-brotli --without-bzip2 \
            --enable-shared --disable-static CC="$clang -arch x86_64"
        make -j"$jobs"
        make install
    )
fi
mingw_bin="$tools/llvm-mingw-20251216-ucrt-macos-universal/bin"
[ -x "$mingw_bin/x86_64-w64-mingw32-clang" ] || tar -xf "$mingw" -C "$tools"
if [ ! -x "$tools/bison/bin/bison" ]; then
    tar -xf "$bison" -C "$tools"
    (
        cd "$tools/bison-3.8.2"
        ./configure --prefix="$tools/bison"
        make -j"$jobs"
        make install
    )
fi
export PATH="$tools/bison/bin:$mingw_bin:$PATH"

build="$work/objects"
runtime="$work/runtime"
tls_flags=(--without-gnutls)
if [ "$variant" = tls ]; then
    tls="$work/tls"
    runtime="$work/runtime-tls"
    test -f "$tls/lib/libgnutls.30.dylib" || "$root/BuildScripts/build-tls.sh"
    tls_flags=(--with-gnutls
               "GNUTLS_CFLAGS=-I$tls/include"
               "GNUTLS_LIBS=-L$tls/lib -lgnutls"
               'ac_cv_lib_soname_gnutls=@rpath/libgnutls.30.dylib')
fi
mkdir -p "$build"
cd "$build"
/bin/sh "$source/configure" --build="$host" --host="$host" \
    --prefix="$runtime" --enable-archs=i386,x86_64 --with-mingw=clang \
    --disable-tests --without-x --without-vulkan "${tls_flags[@]}" \
    CC="$clang -arch x86_64" CXX="$clangxx -arch x86_64" \
    CFLAGS='-O2 -g0' CROSSCFLAGS='-O2 -g0' \
    FREETYPE_CFLAGS="-I$deps/include/freetype2" FREETYPE_LIBS="-L$deps/lib -lfreetype" \
    ac_cv_lib_soname_freetype="@rpath/libfreetype.6.dylib" \
    LDFLAGS="-Wl,-rpath,@loader_path/../.."

make -j"$jobs"
make install-lib
mkdir -p "$runtime/share/licenses/wine"
install -m 755 "$deps/lib/libfreetype.6.dylib" "$runtime/lib/libfreetype.6.dylib"
install_name_tool -id @rpath/libfreetype.6.dylib "$runtime/lib/libfreetype.6.dylib"
codesign -f -s - "$runtime/lib/libfreetype.6.dylib"
mkdir -p "$runtime/share/licenses/freetype"
cp "$freetype/docs/FTL.TXT" "$freetype/LICENSE.TXT" "$runtime/share/licenses/freetype/"
cp "$source/COPYING.LIB" "$source/LICENSE" "$runtime/share/licenses/wine/"
if [ "$variant" = tls ]; then
    grep -F '#define SONAME_LIBGNUTLS "@rpath/libgnutls.30.dylib"' include/config.h
    libraries=(libgmp.10.dylib libnettle.8.dylib libhogweed.6.dylib libgnutls.30.dylib)
    for library in "${libraries[@]}"; do
        original="$tls/lib/$library"
        output="$runtime/lib/$library"
        install -m 755 "$original" "$output"
        install_name_tool -id "@rpath/$library" "$output"
        for dependency in "${libraries[@]}"; do
            [ "$dependency" != "$library" ] || continue
            if otool -L "$original" | grep -F "$tls/lib/$dependency (" >/dev/null; then
                install_name_tool -change "$tls/lib/$dependency" "@loader_path/$dependency" "$output"
            fi
        done
        codesign -f -s - "$output"
    done
    mkdir -p "$runtime/share/licenses/"{gmp,nettle,gnutls}
    cp "$work"/sources/gnutls/gmp/COPYING* "$runtime/share/licenses/gmp/"
    cp "$work"/nettle-3.10.2/COPYING* "$runtime/share/licenses/nettle/"
    cp "$work/sources/gnutls/gnutls/LICENSE" "$runtime/share/licenses/gnutls/"
fi
test -x "$runtime/bin/wine"
test -x "$runtime/bin/wineserver"
"$runtime/bin/wine" --version
