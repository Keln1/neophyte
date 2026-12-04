#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
if [ "$#" -ne 3 ] || [ ! -f "$1" ] ||
   ! [[ "$2" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && "$3" =~ ^[0-9]+$ ]]; then
    echo "Usage: $0 /path/to/Neophyte.dmg version build-number" >&2
    exit 64
fi
artifact="$1"
version="$2"
build="$3"
signer="$("$root/BuildScripts/fetch-sparkle.sh")/bin/sign_update"
account=dev.warframe-mini.launcher.updates
public_key="$("$(dirname "$signer")/generate_keys" --account "$account" -p)"
test "$public_key" = "$(cat "$root/App/UpdatePublicKey.txt")"
signature="$("$signer" --account "$account" -p "$artifact")"
length="$(stat -f %z "$artifact")"
date="$(LC_ALL=C date -u '+%a, %d %b %Y %H:%M:%S GMT')"
mkdir -p "$root/Updates"
staging="$(mktemp -d "$root/Updates/.appcast.XXXXXXXX")"
trap 'rm -rf "$staging"' EXIT
feed="$staging/appcast.xml"
cat > "$feed" <<XML
<?xml version="1.0" encoding="UTF-8"?>
<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" version="2.0">
  <channel>
    <title>Neophyte Releases</title>
    <item>
      <title>Neophyte $version</title>
      <pubDate>$date</pubDate>
      <sparkle:version>$build</sparkle:version>
      <sparkle:shortVersionString>$version</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>27.0</sparkle:minimumSystemVersion>
      <enclosure url="https://github.com/Keln1/neophyte/releases/download/v$version/Neophyte-$version.dmg"
                 length="$length" type="application/octet-stream" sparkle:edSignature="$signature"/>
    </item>
  </channel>
</rss>
XML
"$signer" --account "$account" "$feed"
"$signer" --account "$account" --verify "$feed"
"$signer" --account "$account" --verify "$artifact" "$signature"
mv "$feed" "$root/Updates/appcast.xml"
