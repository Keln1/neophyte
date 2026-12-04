#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
output="$root/.build/apps"
mkdir -p "$output"
stage="$(mktemp -d "$output/.launcher.XXXXXXXX")"
trap 'rm -rf "$stage"' EXIT

app="$stage/Warframe Launcher.app"
mkdir -p "$app/Contents/MacOS"
xcrun swiftc -parse-as-library -O -target arm64-apple-macos27.0 \
    "$root/App/LauncherMain.swift" -o "$app/Contents/MacOS/WarframeLauncher"

plist="$app/Contents/Info.plist"
plutil -create xml1 "$plist"
plutil -insert CFBundleIdentifier -string dev.warframe-evaluation.launcher "$plist"
plutil -insert CFBundleExecutable -string WarframeLauncher "$plist"
plutil -insert CFBundleName -string 'Warframe Launcher' "$plist"
plutil -insert CFBundlePackageType -string APPL "$plist"
plutil -insert CFBundleVersion -string 1 "$plist"
plutil -insert LSMinimumSystemVersion -string 27.0 "$plist"
plutil -insert LSUIElement -bool true "$plist"
plutil -insert WarframeWorkspace -string "$root" "$plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ditto "$app" "$output/Warframe Launcher.app"
printf '%s\n' "$output/Warframe Launcher.app"
