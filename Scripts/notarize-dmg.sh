#!/bin/bash
set -euo pipefail

app=${1:?Provide the RomTools.app path}
dmg=${2:?Provide the output DMG path}
: "${APPLE_CERTIFICATE_P12_BASE64:?Missing Developer ID certificate}"
: "${APPLE_CERTIFICATE_PASSWORD:?Missing Developer ID certificate password}"
: "${APPLE_NOTARY_KEY_BASE64:?Missing App Store Connect key}"
: "${APPLE_NOTARY_KEY_ID:?Missing App Store Connect key ID}"
: "${APPLE_NOTARY_ISSUER_ID:?Missing App Store Connect issuer ID}"

umask 077
work=$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/romtools-signing.XXXXXX")
keychain="$work/signing.keychain-db"
cleanup() {
    security delete-keychain "$keychain" 2>/dev/null || true
    rm -rf "$work"
}
trap cleanup EXIT

printf '%s' "$APPLE_CERTIFICATE_P12_BASE64" | base64 -D > "$work/certificate.p12"
printf '%s' "$APPLE_NOTARY_KEY_BASE64" | base64 -D > "$work/AuthKey.p8"
password=$(openssl rand -hex 32)
security create-keychain -p "$password" "$keychain"
security unlock-keychain -p "$password" "$keychain"
security import "$work/certificate.p12" -k "$keychain" -P "$APPLE_CERTIFICATE_PASSWORD" -T /usr/bin/codesign
security set-key-partition-list -S apple-tool:,apple: -s -k "$password" "$keychain" >/dev/null

identities=$(security find-identity -v -p codesigning "$keychain" | awk '/"Developer ID Application: / {print $2}')
if [[ ! "$identities" =~ ^[[:xdigit:]]{40}$ ]]; then
    echo 'Expected exactly one valid Developer ID Application identity in the certificate file.' >&2
    exit 1
fi
sign=(codesign --force --sign "$identities" --keychain "$keychain" --timestamp)
"${sign[@]}" "$app/Contents/Frameworks/libRomToolsParser.dylib"
for extension in RomToolsPreview RomToolsThumbnail; do
    bundle="$app/Contents/PlugIns/$extension.appex"
    codesign -d --xml --entitlements "$work/$extension.plist" "$bundle"
    /usr/libexec/PlistBuddy -c 'Print :com.apple.security.app-sandbox' "$work/$extension.plist" | grep -qx true
    "${sign[@]}" --options runtime --entitlements "$work/$extension.plist" "$bundle"
done
"${sign[@]}" --options runtime "$app"

bash "$(dirname "$0")/package-dmg.sh" "$app" "$dmg"
"${sign[@]}" "$dmg"
xcrun notarytool submit "$dmg" --key "$work/AuthKey.p8" --key-id "$APPLE_NOTARY_KEY_ID" \
    --issuer "$APPLE_NOTARY_ISSUER_ID" --wait --timeout 20m
xcrun stapler staple "$dmg"
xcrun stapler validate "$dmg"
