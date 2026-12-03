#!/bin/bash
set -euo pipefail

app=${1:?Provide the RomTools.app path}
dmg=${2:?Provide the output DMG path}
codesign --verify --deep --strict "$app"

staging=$(mktemp -d "${TMPDIR:-/tmp}/romtools-dmg.XXXXXX")
trap 'rm -rf "$staging"' EXIT
ditto "$app" "$staging/RomTools.app"
cp "$(dirname "$0")/../LICENSE" "$staging/LICENSE.txt"
ln -s /Applications "$staging/Applications"
mkdir -p "$(dirname "$dmg")"
hdiutil create -volname RomTools -srcfolder "$staging" -ov -format UDZO "$dmg"
hdiutil verify "$dmg"
