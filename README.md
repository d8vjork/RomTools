# RomTools

RomTools brings ROM Properties metadata and artwork to macOS. Open a local ROM or homebrew file to inspect its metadata and export JSON or an embedded PNG icon. The development app includes Quick Look preview and thumbnail extensions for `.nes`, `.gba`, `.nds`, `.3ds`, `.3dsx`, and `.smdh`. Spotlight metadata indexing is on the first-release roadmap. [ROM Properties](https://github.com/GerbilSoft/rom-properties)

## Build the development app

Use Xcode with Swift 6.2 or newer, CMake, Ninja, and XcodeGen. From the repository root:

```sh
Scripts/build-rom-properties.sh universal
xcodegen generate
open RomTools.xcodeproj
```

Run the `RomTools` scheme in Xcode. Use **Open File** or drop a file on the window. To try the Finder integration, select a supported file and press Space. The app and its extensions share the native bridge to ROM Properties, with networking and decryption disabled in the upstream build. The build script verifies the pinned upstream source archive and applies the [macOS fixes](Scripts/rom-properties-macos.patch). Use `arm64` or `x86_64` instead of `universal` to build the parser for one architecture.

Run the Swift tests against the reference `rpcli` build with:

```sh
ROMTOOLS_TEST_PARSER="$PWD/.build/rom-properties/bin/rpcli" swift test
```

See the [implementation plan](PLAN.md) for Finder integration, format validation, and the Windows and Linux roadmap.

## CI bundles

The [macOS bundle workflow](.github/workflows/macos.yml) builds and tests a universal Release app on pull requests and pushes to `main`. Download `RomTools-development-universal` from the workflow run for the ad-hoc-signed DMG. The DMG contains the app and an Applications shortcut.

For Developer ID distribution, configure a GitHub Actions environment named `release` and restrict it to the default branch. Add these environment credentials:

| Kind | Name | Value |
| --- | --- | --- |
| Secret | `APPLE_CERTIFICATE_P12_BASE64` | Base64-encoded Developer ID Application certificate and private key exported as a `.p12` |
| Secret | `APPLE_CERTIFICATE_PASSWORD` | Password for the `.p12` export |
| Secret | `APPLE_NOTARY_KEY_BASE64` | Base64-encoded App Store Connect team API key in `.p8` format |
| Variable | `APPLE_NOTARY_KEY_ID` | App Store Connect API key ID |
| Variable | `APPLE_NOTARY_ISSUER_ID` | App Store Connect issuer ID |

Run the workflow manually from the default branch with **notarize** enabled. Download `RomTools-notarized-universal` after Apple accepts the DMG and the workflow staples and validates its ticket. Review the license and corresponding source requirements before publishing a release. [Apple distribution documentation](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution/) · [GitHub Actions environments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments)

## Release announcements

Use an annotated `vX.Y.Z` tag with a summary and notes for the Telegram post. Attach the notarized `RomTools.dmg` to the draft GitHub release before publishing it. The [announcement workflow](.github/workflows/release.yml) uses the OpenSoutheners social card and posts download and release-note links for stable releases with the DMG attached. Prereleases are skipped.
