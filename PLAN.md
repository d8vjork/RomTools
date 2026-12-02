# RomTools implementation plan

## First release

Ship a macOS app with a Quick Look preview extension and a thumbnail extension. Finder shows embedded icons or artwork when available. Space opens a preview with the recognized platform, title, region, game ID, and other fields the format provides. The SwiftUI app opens files through a picker, drag and drop, or Finder’s **Open With** menu. Keep the existing emulator association where one is configured. Start utilities with metadata export to JSON and embedded image export to PNG.

Support `.nes`, `.gba`, `.nds`, `.3ds`, `.3dsx`, and `.smdh` in the first release. Test a `.3dsx` with embedded SMDH metadata, a `.3dsx` without it, and a standalone `.smdh`. Use Nintendo DS and 3DS fixtures to test embedded artwork. Document which fields each format actually supplies and what happens when optional metadata is missing. For `.nes` files with no usable title or developer, display the filename separately from the format and cartridge details. [Upstream format matrix](https://github.com/GerbilSoft/rom-properties#current-file-support-level) · [Upstream 3DS and homebrew support](https://github.com/GerbilSoft/rom-properties/blob/master/NEWS.md#v10-released-20170520) · [3DSX format](https://www.3dbrew.org/wiki/3DSX_Format)

Plan for one universal app with `arm64` and `x86_64` slices in the app, embedded extensions, and native parser. Use macOS 13 Ventura as the provisional minimum and verify it on an installed build. Evaluate macOS 12 Monterey during the compatibility check if the toolchain and dependencies support it. [Apple macOS compatibility](https://support.apple.com/en-ie/109033)

## 1. Prove the parser builds on macOS

The inspector and Quick Look extensions use the native C bridge. The initial fixture suite covers all six planned extensions, and the bridge returned the same metadata as `rpcli` on those fixtures. The pinned upstream parser requires at least `0x2020` bytes to open a `.3dsx`; validate smaller valid homebrew files before release.

Pin an upstream revision and build the minimal `rpcli` and parser targets with CMake on Apple Silicon. Keep Windows and Linux shell integrations out of the macOS build. Capture any required portability patches and offer suitable fixes upstream. Use `rpcli` JSON and image extraction in development to establish expected results on synthetic headers and redistributable homebrew samples. Confirm how the tool reports unsupported files and parse failures. [Upstream build guide](https://github.com/GerbilSoft/rom-properties/blob/master/doc/COMPILING.md) · [rpcli source](https://github.com/GerbilSoft/rom-properties/blob/master/src/rpcli/rpcli.cpp)

Publish RomTools as open source under a GPL-compatible license. Choose the exact license after reviewing the selected upstream targets and linked components. Upstream declares GPLv2 and identifies optional dependencies that can change the applicable GPL version. Record build flags, notices, the upstream revision, and how each release will provide corresponding source. [Upstream license notes](https://github.com/GerbilSoft/rom-properties#license)

## 2. Share the parser across the app and extensions

Put inspection results, errors, and the parser interface in a Swift package with no macOS UI dependencies. Start with a narrow C interface to the upstream C++ parser for the production integration. Keep allocation, cleanup, and exception handling on the C++ side. Return typed metadata and optional images through Swift, and validate the integration inside a sandboxed extension before settling on packaging. Compare its results against `rpcli` on the same fixtures.

Keep automatic previews read-only and offline. Validate file contents, read only the bytes needed for inspection where feasible, and bound image decoding and concurrent work. Return a clear result for unsupported, unreadable, or truncated inputs. Keep network artwork, encrypted content, archives, and multi-file disc layouts as later work, with separate tests for file access and ambiguous extensions such as `.bin` and `.iso`.

## 3. Prove Finder integration on an installed build

Register narrowly scoped content types and reuse established identifiers where available. Build a modern Quick Look preview extension using QuickLookUI and a separate Quick Look Thumbnailing extension. Confirm the registration with Finder itself on a clean user account and repeat with common emulators installed. Test Finder icon and gallery views, Space, Open With, the default opener, and behavior after updating the app. Use a simple platform thumbnail when a supported file has no embedded artwork. [File type declarations](https://developer.apple.com/documentation/uniformtypeidentifiers/defining-file-and-data-types-for-your-app) · [Quick Look previews](https://developer.apple.com/documentation/quicklookui/) · [Quick Look thumbnails](https://developer.apple.com/documentation/quicklookthumbnailing/providing-thumbnails-of-your-custom-file-types)

Ship a Spotlight importer for recognized formats with usable embedded metadata. Map title to `kMDItemTitle`, credited developers or authors to `kMDItemAuthors`, publishers to `kMDItemPublishers`, and game IDs to `kMDItemIdentifier` where their semantics fit. Preserve the difference between developer and publisher and omit fields the file cannot supply. Verify imported values with `mdls` and confirm that Finder search and Spotlight can find fixtures by embedded title and developer even when the filename contains neither. Check which additional fields are searchable before documenting them. [Spotlight importers](https://developer.apple.com/documentation/coreservices/file_metadata/mdimporter) · [Standard metadata keys](https://developer.apple.com/documentation/coreservices/file_metadata/mditem/common_metadata_attribute_keys)

Check which imported fields appear in Finder’s Get Info on each supported macOS version. Treat that visibility as a separate goal and document what macOS exposes. A custom Get Info section depends on finding a supported integration. Quick Look and the app inspector provide the full metadata. [Finder Sync capabilities](https://developer.apple.com/documentation/findersync)

## 4. Ship the inspector and utilities

Add the native SwiftUI inspector with keyboard navigation, selectable metadata, and accessible image descriptions. Make JSON and PNG export explicit save actions. Verify the app and extensions against valid, truncated, unsupported, and large inputs, using redistributable fixtures in CI. Test the packaged app outside Xcode on both Intel and Apple Silicon. Verify extension discovery and indexing on the minimum supported macOS, at least one intermediate release, and the latest supported release for each architecture. Plan for a Developer ID–signed, notarized release through GitHub Releases once signing access and the license strategy are confirmed.

The first release is ready when Finder thumbnails and Quick Look work for all six formats, embedded title and developer metadata are searchable on representative fixtures, the inspector shows the same metadata, and exports open in standard tools. Verify this on both architectures and confirm that inspection leaves source files untouched. Publish the tested format and macOS compatibility matrix with the release.

## 5. Expand format and platform coverage

Use the format matrix to prioritize missing ROM and homebrew support. Keep batch metadata export and upstream texture-to-PNG conversion on the roadmap for homebrew developers and people inspecting ROM collections. Evaluate online artwork as an opt-in feature in the app after offline inspection works end to end.

Build the portable Swift package and parser for Windows and Linux before choosing a UI framework. Prototype file opening, drag and drop, save dialogs, accessibility, and packaging with SwiftCrossUI’s WinUI and GTK backends. Upstream already ships Windows and Linux shell integrations, so those platforms can initially reuse them alongside a RomTools inspector. [SwiftCrossUI backends](https://github.com/moreSwift/swift-cross-ui) · [ROM Properties desktop support](https://github.com/GerbilSoft/rom-properties#current-desktop-environment-feature-support)
