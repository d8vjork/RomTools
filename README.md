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
