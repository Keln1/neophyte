#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
version=2.10.1
cache="$root/.build/sparkle"
destination="$cache/$version"
if [ ! -x "$destination/bin/sign_update" ]; then
    mkdir -p "$cache"
    work="$(mktemp -d "$cache/.fetch.XXXXXXXX")"
    trap 'rm -rf "$work"' EXIT
    archive="$work/Sparkle-$version.tar.xz"
    curl -fsSL --retry 2 "https://github.com/sparkle-project/Sparkle/releases/download/$version/Sparkle-$version.tar.xz" -o "$archive"
    printf '%s  %s\n' 1a856d2a9edb8e628de88121d7be04cf0e2167f8641650b78fca00b14244cf27 "$archive" | shasum -a 256 -c - >&2
    mkdir "$work/distribution"
    tar -xf "$archive" -C "$work/distribution"
    mv "$work/distribution" "$destination"
fi
codesign --verify --deep --strict "$destination/Sparkle.framework"
printf '%s\n' "$destination"
