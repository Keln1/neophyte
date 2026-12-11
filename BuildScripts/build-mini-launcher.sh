#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
output="$root/.build/mini-launcher"
built="$root/.build/wine"
evaluation="$root/.build/warframe-evaluation"
mkdir -p "$output"
stage="$(mktemp -d "$output/.package.XXXXXXXX")"
trap 'rm -rf "$stage"' EXIT

name=Neophyte
bundle_id=dev.warframe-mini.launcher
app="$stage/$name.app"
resources="$app/Contents/Resources"
sparkle="$("$root/BuildScripts/fetch-sparkle.sh")"
frameworks="$app/Contents/Frameworks"
mkdir -p "$resources/BuildScripts" "$app/Contents/MacOS" "$frameworks"
ditto "$sparkle/Sparkle.framework" "$frameworks/Sparkle.framework"
cp "$sparkle/LICENSE" "$resources/Sparkle-LICENSE.txt"
xcrun swiftc -parse-as-library -O -target arm64-apple-macos27.0 \
    -F "$frameworks" -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks \
    "$root/App/"{MiniLauncher,AppleRuntimeDownload,AppUpdates}.swift -o "$app/Contents/MacOS/WarframeMini"

iconset="$stage/icon-build/$name.iconset"
mkdir -p "$iconset"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$root/App/$name.png" \
        --out "$iconset/icon_${size}x${size}.png" >/dev/null
    double_size=$((size * 2))
    sips -z "$double_size" "$double_size" "$root/App/$name.png" \
        --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$iconset" -o "$resources/$name.icns"
rm -r "$stage/icon-build"

ditto "$built/runtime-tls" "$resources/Wine"
unix="$resources/Wine/lib/wine/x86_64-unix"
for entry in 'ntdll:ntdll.so' 'win32u:win32u.so' 'winemac.drv:winemac.so'; do
    directory="${entry%:*}"
    module="${entry#*:}"
    install -m 755 "$built/objects/dlls/$directory/$module" "$unix/$module"
    codesign --force --sign - "$unix/$module"
done
cp "$root/BuildScripts/"{evaluate-warframe,prepare-bundled-runtime,import-d3dmetal,stage-d3d12-runtime,prepare-metalfx}.sh \
    "$resources/BuildScripts/"

plist="$app/Contents/Info.plist"
plutil -create xml1 "$plist"
plutil -insert CFBundleIdentifier -string "$bundle_id" "$plist"
plutil -insert CFBundleExecutable -string WarframeMini "$plist"
plutil -insert CFBundleName -string "$name" "$plist"
plutil -insert CFBundlePackageType -string APPL "$plist"
plutil -insert CFBundleDisplayName -string "$name" "$plist"
plutil -insert CFBundleIconFile -string "$name.icns" "$plist"
plutil -insert CFBundleDevelopmentRegion -string en "$plist"
plutil -insert CFBundleVersion -string 13 "$plist"
plutil -insert CFBundleShortVersionString -string 1.0.2 "$plist"
plutil -insert LSMinimumSystemVersion -string 27.0 "$plist"
plutil -insert LSApplicationCategoryType -string public.app-category.utilities "$plist"
plutil -insert SUFeedURL -string 'https://raw.githubusercontent.com/Keln1/neophyte/main/Updates/appcast.xml' "$plist"
plutil -insert SUPublicEDKey -string "$(cat "$root/App/UpdatePublicKey.txt")" "$plist"
plutil -insert SUVerifyUpdateBeforeExtraction -bool YES "$plist"
plutil -insert SURequireSignedFeed -bool YES "$plist"
plutil -insert SUEnableAutomaticChecks -bool YES "$plist"
plutil -insert SUAutomaticallyUpdate -bool NO "$plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"


mkdir -p "$stage/Sources"
cp "$root/Documentation/MiniLauncher.md" "$stage/Read me.md"
cp "$built/downloads/"{crossover-sources-26.3.0.tar.gz,freetype-2.13.3.tar.xz,nettle-3.10.2.tar.gz} "$stage/Sources/"
ditto "$root/WinePatches" "$stage/Sources/WinePatches"
ditto "$root/BuildScripts" "$stage/Sources/BuildScripts"
ditto "$root/App" "$stage/Sources/App"
ln -s /Applications "$stage/Applications"
artifact="$output/$name.dmg"
hdiutil create -ov -quiet -volname "$name" -srcfolder "$stage" -format UDZO "$artifact"
hdiutil verify "$artifact"
printf '%s\n' "$artifact"

if [ "${1:-}" = --local ]; then
    applications="$HOME/Applications"
    mkdir -p "$applications"
    for installed in "$applications/$name.app" "$applications/Warframe Mini.app"; do
        [ -e "$installed" ] || continue
        installed_id="$(plutil -extract CFBundleIdentifier raw "$installed/Contents/Info.plist")"
        if [ "$installed_id" != "$bundle_id" ]; then
            printf 'Cannot replace unrelated app: %s\n' "$installed" >&2
            exit 1
        fi
    done

    backup="$(mktemp -d "$output/previous.XXXXXXXX")"
    ditto "$app" "$backup/$name.new.app"
    for installed in "$applications/$name.app" "$applications/Warframe Mini.app"; do
        if [ -e "$installed" ]; then mv "$installed" "$backup/"; fi
    done
    mv "$backup/$name.new.app" "$applications/$name.app"
    if ! defaults read "$bundle_id" ExistingEvaluationDirectory >/dev/null 2>&1 &&
        [ ! -d "$HOME/Library/Application Support/Warframe Mini/prefix" ]; then
        defaults write "$bundle_id" ExistingEvaluationDirectory -string "$evaluation"
    fi
    printf 'Installed %s\n' "$applications/$name.app"
fi
