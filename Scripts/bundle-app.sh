#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

Scripts/build-rom-properties.sh universal
ROMTOOLS_TEST_PARSER="$PWD/.build/rom-properties/bin/rpcli" swift test --scratch-path .build/bundle-tests
xcodegen generate

set -- -project RomTools.xcodeproj -scheme RomTools -configuration Release \
    -destination 'generic/platform=macOS' -derivedDataPath .build/bundle \
    'ARCHS=arm64 x86_64' ONLY_ACTIVE_ARCH=NO CODE_SIGN_IDENTITY=- \
    CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO
if [[ -n ${ROMTOOLS_MARKETING_VERSION:-} ]]; then
    set -- "$@" "MARKETING_VERSION=$ROMTOOLS_MARKETING_VERSION"
fi
xcodebuild "$@" build

app=.build/bundle/Build/Products/Release/RomTools.app
verify_universal() {
    local binary=$1 architectures
    architectures=$(lipo -archs "$binary")
    if [[ " $architectures " != *" arm64 "* || " $architectures " != *" x86_64 "* ]]; then
        printf 'Expected an Intel and Apple Silicon slice in %s, found %s\n' "$binary" "$architectures" >&2
        return 1
    fi
}
verify_universal "$app/Contents/MacOS/RomTools"
verify_universal "$app/Contents/Frameworks/libRomToolsParser.dylib"
for extension in RomToolsPreview RomToolsThumbnail; do
    verify_universal "$app/Contents/PlugIns/$extension.appex/Contents/MacOS/$extension"
done
codesign --verify --deep --strict "$app"
