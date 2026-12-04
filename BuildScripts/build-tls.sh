#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
work="$root/.build/wine"
downloads="$work/downloads"
prefix="$work/tls"
jobs="${WARFRAME_TLS_JOBS:-2}"
export PATH="/usr/bin:/bin:/usr/sbin:/sbin"
export SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
export MACOSX_DEPLOYMENT_TARGET=27.0
export CC="$(xcrun --find clang) -arch x86_64"
export CPPFLAGS="-I$prefix/include"
export LDFLAGS="-L$prefix/lib -Wl,-headerpad_max_install_names"
export CFLAGS="-O2 -g0"
host="x86_64-apple-darwin$(uname -r)"
build="aarch64-apple-darwin$(uname -r)"

archive="$downloads/crossover-sources-26.3.0.tar.gz"
nettle="$downloads/nettle-3.10.2.tar.gz"
printf '%s  %s\n' ac99c8ca4b3848f3e81784135f023df266b61c2345726ea55a50b3e030dd6872 "$archive" | shasum -a 256 -c -
if [ ! -f "$nettle" ]; then
    curl -fsSL --retry 2 https://ftpmirror.gnu.org/gnu/nettle/nettle-3.10.2.tar.gz -o "$nettle.partial"
    printf '%s  %s\n' fe9ff51cb1f2abb5e65a6b8c10a92da0ab5ab6eaf26e7fc2b675c45f1fb519b5 "$nettle.partial" | shasum -a 256 -c -
    mv "$nettle.partial" "$nettle"
fi
printf '%s  %s\n' fe9ff51cb1f2abb5e65a6b8c10a92da0ab5ab6eaf26e7fc2b675c45f1fb519b5 "$nettle" | shasum -a 256 -c -

gmp="$work/sources/gnutls/gmp"
gnutls="$work/sources/gnutls/gnutls"
[ -f "$gmp/configure" ] || tar -xf "$archive" -C "$work" sources/gnutls/gmp
[ -f "$gnutls/configure" ] || tar -xf "$archive" -C "$work" sources/gnutls/gnutls
[ -f "$work/nettle-3.10.2/configure" ] || tar -xf "$nettle" -C "$work"

build_library() (
    local name="$1" source="$2"
    shift 2
    mkdir -p "$work/tls-objects/$name"
    cd "$work/tls-objects/$name"
    "$source/configure" --prefix="$prefix" --host="$host" --build="$build" \
        --enable-shared --disable-static "$@"
    make -j"$jobs"
    make install
)

build_library gmp "$gmp" --disable-assembly
build_library nettle "$work/nettle-3.10.2" --disable-documentation --disable-assembler --disable-openssl
build_library gnutls "$gnutls" \
    --with-included-libtasn1 --with-included-unistring --without-p11-kit --without-idn \
    --without-brotli --without-zstd --without-tpm --without-tpm2 --disable-doc \
    --disable-tests --disable-tools --disable-cxx --disable-nls --disable-guile \
    --disable-libdane --disable-full-test-suite --disable-gost \
    GMP_LIBS=-lgmp NETTLE_LIBS=-lnettle HOGWEED_LIBS=-lhogweed
