#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
if [ "$#" -ne 1 ] || [ ! -f "$1" ]; then
    echo "Usage: $0 /path/to/Apple-issued-Game-Porting-Toolkit.dmg" >&2
    exit 64
fi
image="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
destination="${WARFRAME_REDIST_DIR:-$root/.build/d3dmetal}"
if [ -e "$destination" ]; then
    echo "An import already exists at $destination" >&2
    exit 73
fi
mkdir -p "$(dirname "$destination")"
scratch="$(mktemp -d "$(dirname "$destination")/.d3dmetal-import.XXXXXXXX")"
mounted=()
cleanup() {
    local index
    for (( index=${#mounted[@]}-1; index>=0; index-- )); do
        hdiutil detach "${mounted[index]}" >&2 || return
    done
    rm -rf "$scratch"
}
trap cleanup EXIT
mount_image() {
    mkdir "$2"
    hdiutil attach -readonly -nobrowse -mountpoint "$2" "$1" >&2
    mounted+=("$2")
}

volume="$scratch/outer"
mount_image "$image" "$volume"
if [ ! -d "$volume/redist/lib" ]; then
    candidates=("$volume"/Evaluation\ environment\ for\ Windows\ games*.dmg)
    [ "${#candidates[@]}" -eq 1 ] && [ -f "${candidates[0]}" ] || {
        echo "Expected exactly one Apple evaluation environment disk image." >&2
        exit 65
    }
    volume="$scratch/evaluation"
    mount_image "${candidates[0]}" "$volume"
fi

source="$volume/redist/lib"
framework="$source/external/D3DMetal.framework"
test -f "$source/external/libd3dshared.dylib"
test -f "$source/wine/x86_64-windows/d3d12.dll"
test -f "$source/wine/x86_64-windows/dxgi.dll"
for component in "$framework/D3DMetal" "$source/external/libd3dshared.dylib"; do
    codesign --verify --strict -R '=anchor apple' "$component"
    lipo -verify_arch x86_64 "$component"
done

version="$(plutil -extract CFBundleVersion raw "$framework/Resources/Info.plist")"
stage="$scratch/stage"
mkdir -p "$stage/licenses"
ditto "$source/external" "$stage/external"
ditto "$source/wine" "$stage/wine"
cp "$volume/License.rtf" "$volume/Acknowledgements.rtf" "$stage/licenses/"
printf '%s\n' "$version" > "$stage/VERSION"
shasum -a 256 "$image" | awk '{print $1}' > "$stage/AppleImage.sha256"
mv "$stage" "$destination"
printf 'Imported D3DMetal %s to %s\n' "$version" "$destination"
