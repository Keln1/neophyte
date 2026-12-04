#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
evaluation="${WARFRAME_DATA_DIR:-$root/.build/warframe-evaluation}"
runtime="$evaluation/runtime"
prefix="$evaluation/prefix"
mode="${1:-}"
sync_default=1
if [ -f "$evaluation/default-sync" ]; then read -r sync_default < "$evaluation/default-sync"; fi

usage() {
    echo "Usage: $0 install /path/to/official-Warframe.msi [existing-game-folder] | prepare-launcher | launch [--steam] | play [--hud] | stop" >&2
    exit 64
}

steam_environment=()
wine() {
    env -i HOME="${wine_home:-$evaluation/home}" USER="$(id -un)" PATH=/usr/bin:/bin \
        WINESERVER="$runtime/bin/wineserver" WINEPREFIX="$prefix" \
        WINEMSYNC="${WARFRAME_MSYNC:-$sync_default}" WINEESYNC=0 \
        CX_APPLEGPTK_LIBD3DSHARED_PATH="$runtime/lib/apple-d3dmetal/external/libd3dshared.dylib" \
        WINE_APP_DPI="$(test ! -e "$evaluation/retina-display" || printf '192:Launcher.exe')" \
        D3DM_MTL4="${WARFRAME_D3DM_MTL4:-1}" \
        MTL_HUD_ENABLED="${metal_hud:-0}" MTL_HUD_LOG_ENABLED="${metal_hud:-0}" \
        WINEMAC_MOUSELOOK='Warframe.x64.exe' WINEMAC_RAW_SOURCE=hid WINEMAC_INPUT_VARIANT=precise \
        D3DM_ENABLE_METALFX="$(test ! -e "$evaluation/metalfx-enabled" || printf '1')" \
        WINEDEBUG="${wine_debug:--all,err+all}" WINEDLLOVERRIDES="${launcher_overrides:-mscoree,mshtml,winemenubuilder.exe=}" \
        ${steam_environment[@]+"${steam_environment[@]}"} "$runtime/bin/wine" "$@"
}

prepare_steam_launch() {
    local bridge="$evaluation/steam-bridge"
    local client="${WARFRAME_STEAM_CLIENT_DIR:-}"
    local steam="$prefix/drive_c/Program Files (x86)/Steam"
    local steam_registry='HKCU\Software\Digital Extremes\Warframe\SteamLauncher'
    local file source target
    local mappings=(
        'steam.exe|Program Files (x86)/Steam/steam.exe'
        'steamclient64.dll|Program Files (x86)/Steam/steamclient64.dll'
        'x86_64-windows/lsteamclient.dll|windows/system32/lsteamclient.dll'
    )

    if [ -z "$client" ] || ! codesign --verify --strict --architecture x86_64 \
        -R '=anchor apple generic and certificate leaf[subject.OU] = "MXGJJ98X76"' \
        "$client/steamclient.dylib" || ! lipo -verify_arch x86_64 "$client/steamclient.dylib"; then
        echo "Could not verify the installed Mac Steam client." >&2
        exit 78
    fi
    if [ ! -f "$bridge/x86_64-unix/lsteamclient.so" ] || [ -L "$steam" ]; then
        echo "The local Steam bridge is unavailable." >&2
        exit 78
    fi
    for file in "${mappings[@]}"; do
        source="$bridge/${file%%|*}"
        target="$prefix/drive_c/${file#*|}"
        if [ ! -f "$source" ] || [ -L "$target" ] ||
            { [ -e "$target" ] && ! cmp -s "$source" "$target"; }; then
            echo "Steam bridge file missing or conflicts with an existing installation: $target" >&2
            exit 78
        fi
    done
    mkdir -p "$steam"
    for file in "${mappings[@]}"; do
        source="$bridge/${file%%|*}"
        target="$prefix/drive_c/${file#*|}"
        if [ ! -e "$target" ]; then install -m 644 "$source" "$target"; fi
    done

    if ! wine reg query "$steam_registry" /v DownloadDir >/dev/null 2>&1; then
        wine reg add "$steam_registry" /v DownloadDir /t REG_SZ /d "$(local_app_data)\Warframe\Downloaded" /f
    fi
    if ! wine reg query "$steam_registry" /v GraphicsAPI >/dev/null 2>&1; then
        wine reg add "$steam_registry" /v GraphicsAPI /t REG_DWORD /d 1 /f
    fi
    steam_environment=(
        SteamAppId=230410 SteamGameId=230410 SteamOverlayGameId=230410 STEAM_COMPAT_APP_ID=230410
        STEAM_COMPAT_CLIENT_INSTALL_PATH="$client" WINEDLLPATH="$bridge"
    )
    wine_home="$HOME"
    launcher_overrides="$launcher_overrides;steamclient64=n;lsteamclient=b"
    arguments=( "$steam/steam.exe" --cwd "$(wine winepath -w "$(dirname "$launcher")" | tr -d '\r')" \
        "$(wine winepath -w "$launcher" | tr -d '\r')" ${arguments[@]+"${arguments[@]}"} \
        -cluster:public -registry:Steam )
}

local_app_data() {
    wine cmd /d /c 'echo %LOCALAPPDATA%' | tr -d '\r'
}

case "$mode" in
    install)
        [ "$#" -ge 2 ] && [ "$#" -le 3 ] && [ -f "$2" ] || usage
        if [ "$#" -eq 3 ] && [ ! -d "$3/Cache.Windows" ]; then
            echo "The existing game folder must contain Cache.Windows." >&2
            exit 66
        fi
        if [ -d "$prefix/drive_c" ] && find "$prefix/drive_c/users" -type f -path '*/Downloaded/Public/Tools/Launcher.exe' -print -quit | grep -q .; then
            echo "Warframe Launcher is already installed. Use launch to open it." >&2
            exit 73
        fi
        installer="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
        mkdir -p "$evaluation/home"
        if [ -n "${WARFRAME_BASE_RUNTIME:-}" ] && [ ! -d "$prefix" ]; then
            # Keep bootstrap and MSI services on Wine's default waits.
            sync_default=0
            printf '%s\n' "$sync_default" > "$evaluation/default-sync"
        fi
        if [ ! -e "$runtime" ]; then
            "$root/BuildScripts/stage-d3d12-runtime.sh" "${WARFRAME_BASE_RUNTIME:-$root/.build/wine/runtime-tls}" "$runtime"
        fi
        if [ ! -d "$prefix/drive_c/windows/system32" ]; then
            wine wineboot --init
            # Start installer services in a new server after the first boot.
            # The first session can still have outstanding RPC registration.
            WINEPREFIX="$prefix" "$runtime/bin/wineserver" -k
            WINEPREFIX="$prefix" "$runtime/bin/wineserver" -w
        fi
        key='HKCU\Software\Wine\AppDefaults\Launcher.exe\DllOverrides'
        for component in dwrite libglesv2; do
            wine reg add "$key" /v "$component" /t REG_SZ /d '' /f
        done
        downloads="$(local_app_data)\Warframe\Downloaded"
        wine reg add 'HKCU\Software\Digital Extremes\Warframe\Launcher' /v DownloadDir \
            /t REG_SZ /d "$downloads" /f
        if [ "$#" -eq 3 ]; then
            target="$(wine winepath -u "$downloads\Public" | tr -d '\r')"
            mkdir -p "$target"
            python3 - "$3/Cache.Windows" "$target/Cache.Windows" <<'PY_CLONE'
import ctypes
import os
import sys

source, destination = map(os.fsencode, sys.argv[1:])
clonefile = ctypes.CDLL(None, use_errno=True).clonefile
clonefile.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_uint]
clonefile.restype = ctypes.c_int
if clonefile(source, destination, 0) != 0:
    error = ctypes.get_errno()
    raise OSError(error, os.strerror(error), os.fsdecode(destination))
PY_CLONE
        fi
        if [ -n "${WARFRAME_BASE_RUNTIME:-}" ]; then
            wine reg add 'HKCU\Software\Digital Extremes\Warframe\Launcher' /v GraphicsAPI /t REG_DWORD /d 1 /f
            "$0" prepare-launcher
            WARFRAME_MSYNC="${WARFRAME_MSYNC:-$sync_default}" "$root/BuildScripts/prepare-metalfx.sh"
        fi
        case "$installer" in
            *.[mM][sS][iI]) wine msiexec /i "$(wine winepath -w "$installer")" /qn '/L*v' 'C:\warframe-install.log' ;;
            *.[eE][xX][eE]) cd "$(dirname "$installer")"; wine "$installer" ;;
            *) usage ;;
        esac
        ;;
    prepare-launcher)
        [ "$#" -eq 1 ] || usage
        test -d "$prefix/drive_c/windows/system32"
        gecko="$evaluation/downloads/wine-gecko-2.47.4-x86_64.msi"
        expected="e590b7d988a32d6aa4cf1d8aa3aa3d33766fdd4cf4c89c2dcc2095ecb28d066f"
        if [ ! -f "$gecko" ]; then
            mkdir -p "$(dirname "$gecko")"
            curl -fsSL --retry 2 "https://dl.winehq.org/wine/wine-gecko/2.47.4/${gecko##*/}" -o "$gecko.partial"
            printf '%s  %s\n' "$expected" "$gecko.partial" | shasum -a 256 -c -
            mv "$gecko.partial" "$gecko"
        fi
        printf '%s  %s\n' "$expected" "$gecko" | shasum -a 256 -c -
        wine msiexec /i "$(wine winepath -w "$gecko")" /qn
        ;;
    launch)
        if [ "$#" -ne 1 ]; then
            [ "$#" -eq 2 ] && [ "$2" = "--steam" ] || usage
        fi
        test -d "$prefix/drive_c/windows/system32"
        if wine tasklist /FI 'IMAGENAME eq Launcher.exe' /NH | grep -i 'Launcher.exe' >/dev/null; then
            echo "Warframe Launcher is already running in this prefix." >&2
            exit 73
        fi
        if wine tasklist /FI 'IMAGENAME eq Warframe.x64.exe' /NH | grep -i 'Warframe.x64.exe' >/dev/null; then
            echo "Close the running game before starting its updater." >&2
            exit 75
        fi
        launcher="$(wine winepath -u "$(local_app_data)\Warframe\Downloaded\Public\Tools\Launcher.exe" | tr -d '\r')"
        test -f "$launcher"
        cd "$(dirname "$launcher")"
        launcher_overrides='mscoree,winemenubuilder.exe='
        arguments=(-nocef)
        if [ -f "$evaluation/modern-launcher" ]; then arguments=(); fi
        metal_hud="${WARFRAME_METAL_HUD:-0}"
        if [ "${2:-}" = "--steam" ]; then
            prepare_steam_launch
            wine "${arguments[@]}" > "$evaluation/launcher-wine.log" 2>&1
        else
            wine "$launcher" ${arguments[@]+"${arguments[@]}"} > "$evaluation/launcher-wine.log" 2>&1
        fi
        ;;
    play)
        case "${2:-}" in
            '') [ "$#" -eq 1 ] || usage ;;
            --hud) [ "$#" -eq 2 ] || usage; metal_hud=1 ;;
            *) usage ;;
        esac
        test -d "$prefix/drive_c/windows/system32"
        appdata="$(local_app_data)"
        game_directory="$(wine winepath -u "$appdata\Warframe\Downloaded\Public" | tr -d '\r')"
        launcher_log="$(wine winepath -u "$appdata\Warframe\Launcher.log" | tr -d '\r')"
        if ! grep -Fq 'Finished Defrag1 (' "$launcher_log"; then
            echo "Wait for the official launcher to finish updating the evaluation installation." >&2
            exit 66
        fi
        if wine tasklist /FI 'IMAGENAME eq Warframe.x64.exe' /NH | grep -i 'Warframe.x64.exe' >/dev/null; then
            echo "Warframe is already running in this prefix." >&2
            exit 73
        fi
        cd "$game_directory"
        test -f Warframe.x64.exe
        language="$(wine reg query 'HKCU\Software\Digital Extremes\Warframe\Launcher' /v Language 2>/dev/null \
            | tr -d '\r' | awk '$1 == "Language" && $2 == "REG_SZ" { print $3 }')"
        if [[ ! "$language" =~ ^[a-zA-Z]{2}([_-][a-zA-Z]{2})?$ ]]; then language=en; fi
        wine_debug="${WARFRAME_WINEDEBUG:--all,err+all}"
        wine "$game_directory/Warframe.x64.exe" -graphicsDriver:dx12 \
            -cluster:public "-language:$language" > "$evaluation/warframe-game.log" 2>&1
        ;;
    stop)
        [ "$#" -eq 1 ] || usage
        test -d "$prefix/drive_c/windows/system32"
        env -i HOME="$evaluation/home" PATH=/usr/bin:/bin WINEPREFIX="$prefix" \
            "$runtime/bin/wineserver" -k
        env -i HOME="$evaluation/home" PATH=/usr/bin:/bin WINEPREFIX="$prefix" \
            "$runtime/bin/wineserver" -w
        ;;
    *) usage ;;
esac
