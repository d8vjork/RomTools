# RomTools implementation plan

## First release

Ship a macOS app with a Quick Look preview extension and a thumbnail extension. Finder shows embedded icons or artwork when available. Space opens a preview with the recognized platform, title, region, game ID, and other fields the format provides. The SwiftUI app opens files through a picker, drag and drop, or Finder’s **Open With** menu. Keep the existing emulator association where one is configured. Start utilities with metadata export to JSON and embedded image export to PNG.

Start testing with `.nes`, `.gba`, `.nds`, and `.3ds`, plus explicitly selected homebrew fixtures. Nintendo DS and 3DS are useful candidates for testing embedded icons. Validate `.3dsx` and `.smdh` individually, including whether the upstream parser accepts each and what metadata or artwork actually exists. Record results per extension and distinguish parser support, metadata fields, artwork, and Finder registration. Expand toward upstream coverage as formats pass this matrix, and prioritize additional homebrew formats based on real samples. [Upstream format and feature matrix](https://github.com/GerbilSoft/rom-properties#current-file-support-level)

## 1. Prove the parser builds on macOS

Pin an upstream revision and build the minimal `rpcli` and parser targets with CMake on Apple Silicon. Keep Windows and Linux shell integrations out of the macOS build. Capture any required portability patches and offer suitable fixes upstream. Use `rpcli` JSON and image extraction in development to establish expected results on synthetic headers and redistributable homebrew samples. Confirm how the tool reports unsupported files and parse failures. [Upstream build guide](https://github.com/GerbilSoft/rom-properties/blob/master/doc/COMPILING.md) · [rpcli source](https://github.com/GerbilSoft/rom-properties/blob/master/src/rpcli/rpcli.cpp)

Review the selected targets and linked components before deciding the project license and packaging. Upstream declares GPLv2 and identifies optional dependencies that can change the applicable GPL version. Record build flags, notices, the upstream revision, and how each release will provide corresponding source. A GPL-compatible open-source release is the proposed direction. [Upstream license notes](https://github.com/GerbilSoft/rom-properties#license)

## 2. Share the parser across the app and extensions

Put inspection results, errors, and the parser interface in a Swift package with no macOS UI dependencies. Start with a narrow C interface to the upstream C++ parser for the production integration. Keep allocation, cleanup, and exception handling on the C++ side. Return typed metadata and optional images through Swift, and validate the integration inside a sandboxed extension before settling on packaging. Compare its results against `rpcli` on the same fixtures.

Keep automatic previews read-only and offline. Validate file contents, read only the bytes needed for inspection where feasible, and bound image decoding and concurrent work. Return a clear result for unsupported, unreadable, or truncated inputs. Keep network artwork, encrypted content, archives, and multi-file disc layouts as later work, with separate tests for file access and ambiguous extensions such as `.bin` and `.iso`.

## 3. Prove Finder integration on an installed build

Register narrowly scoped content types and reuse established identifiers where available. Build a modern Quick Look preview extension using QuickLookUI and a separate Quick Look Thumbnailing extension. Confirm the registration with Finder itself on a clean user account and repeat with common emulators installed. Test Finder icon and gallery views, Space, Open With, the default opener, and behavior after updating the app. Use a simple platform thumbnail when a supported file has no embedded artwork. [File type declarations](https://developer.apple.com/documentation/uniformtypeidentifiers/defining-file-and-data-types-for-your-app) · [Quick Look previews](https://developer.apple.com/documentation/quicklookui/) · [Quick Look thumbnails](https://developer.apple.com/documentation/quicklookthumbnailing/providing-thumbnails-of-your-custom-file-types)

Prototype a Spotlight importer to determine which standard metadata keys Finder and Spotlight can search for the supported types. On a clean install, verify indexing independently of whether Finder’s Get Info displays those fields. Apple documents thumbnail, preview, and metadata importer APIs. A custom Get Info section remains outside the release criteria unless a supported integration is demonstrated. Quick Look and the app inspector provide access to the full metadata. [Spotlight importers](https://developer.apple.com/documentation/coreservices/file_metadata/mdimporter) · [Finder Sync capabilities](https://developer.apple.com/documentation/findersync)

## 4. Ship the inspector and utilities

Add the native SwiftUI inspector with keyboard navigation, selectable metadata, and accessible image descriptions. Make JSON and PNG export explicit save actions. Verify the app and extensions against valid, truncated, unsupported, and large inputs, using redistributable fixtures in CI. Test the packaged app outside Xcode, including installation and extension discovery. Begin with Apple Silicon and confirm the oldest supported macOS version on a real machine or VM. Add Intel builds if required. Plan for a Developer ID–signed, notarized release through GitHub Releases once signing access and the license strategy are confirmed.

The first release is ready when Finder previews and thumbnails work for the verified format list, the app shows the same metadata, exports open in standard tools, and normal inspection leaves source files untouched. Publish the tested formats with the release.

## 5. Expand format and platform coverage

Use the format matrix to prioritize missing ROM and homebrew support. Consider batch metadata export and upstream texture-to-PNG conversion next. Evaluate online artwork as an opt-in feature in the app after offline inspection works end to end.

Build the portable Swift package and parser for Windows and Linux before choosing a UI framework. Prototype file opening, drag and drop, save dialogs, accessibility, and packaging with SwiftCrossUI’s WinUI and GTK backends. Upstream already ships Windows and Linux shell integrations, so those platforms can initially reuse them alongside a RomTools inspector. [SwiftCrossUI backends](https://github.com/moreSwift/swift-cross-ui) · [ROM Properties desktop support](https://github.com/GerbilSoft/rom-properties#current-desktop-environment-feature-support)

## Open decisions

- Which ROM and homebrew formats should ship first? In particular, should `.3dsx` and `.smdh` be release requirements?
- Does Finder integration mean thumbnails, the preview pane, and Space, or is searchable metadata or a field in Get Info essential?
- What is the oldest macOS version to support, and should the first build run on Intel Macs?
- Which utility should follow metadata and artwork export? Is a public open-source release the intended distribution model?
