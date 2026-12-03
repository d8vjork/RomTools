#!/bin/bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
revision=fd64c79879b26b7ac441d7c07f6400468fedd7c3
checksum=1b62bd4a1c62e8340c231f4b8f0b6a04803a145d692773012dd0b99ecca40780
cache="$root/.build/rom-properties/$revision"
source_dir="$cache/source"
if [[ -f "$root/vendor/rom-properties/CMakeLists.txt" ]]; then
    source_dir="$root/vendor/rom-properties"
fi
output_dir="$root/.build/rom-properties/bin"
minimum_macos=13.0
architecture=${1:-$(uname -m)}

case "$architecture" in
    arm64|x86_64|universal|source-archive) ;;
    *) printf 'Expected arm64, x86_64, universal, or source-archive.\n' >&2; exit 2 ;;
esac

mkdir -p "$cache"
if [[ ! -d "$source_dir" ]]; then
    staging=$(mktemp -d "$cache/extract.XXXXXX")
    trap 'rm -rf "$staging"' EXIT
    curl --fail --silent --show-error --location \
        "https://codeload.github.com/GerbilSoft/rom-properties/tar.gz/$revision" \
        -o "$staging/source.tar.gz"
    printf '%s  %s\n' "$checksum" "$staging/source.tar.gz" | shasum -a 256 --check
    mkdir "$staging/source"
    tar -xzf "$staging/source.tar.gz" --strip-components=1 -C "$staging/source"
    patch --directory "$staging/source" --strip=1 < "$root/Scripts/rom-properties-macos.patch"
    mv "$staging/source" "$source_dir"
fi

if [[ "$architecture" == source-archive ]]; then
    archive_dir=$(mktemp -d "${TMPDIR:-/tmp}/romtools-source.XXXXXX")
    trap 'rm -rf "$archive_dir" ${staging:+"$staging"}' EXIT
    git -C "$root" archive --prefix=RomTools/ HEAD | tar -xf - -C "$archive_dir"
    mkdir -p "$archive_dir/RomTools/vendor"
    cp -R "$source_dir" "$archive_dir/RomTools/vendor/rom-properties"
    mkdir -p "$root/.build/bundle"
    tar -czf "$root/.build/bundle/RomTools-source.tar.gz" -C "$archive_dir" RomTools
    exit
fi

build_slice() {
    local slice=$1
    cmake -G Ninja -S "$source_dir" -B "$cache/$slice" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_OSX_ARCHITECTURES="$slice" \
        -DCMAKE_OSX_DEPLOYMENT_TARGET="$minimum_macos" \
        "-DCMAKE_PROJECT_rom-properties_INCLUDE=$root/Native/ConfigureBridge.cmake" \
        "-DROMTOOLS_BRIDGE_SOURCE=$root/Native" \
        -DUSE_INTERNAL_PNG=ON -DUSE_INTERNAL_FMT=ON -DUSE_INTERNAL_ZSTD=ON \
        -DUSE_INTERNAL_MinizipNG=ON \
        -DENABLE_XML=OFF -DENABLE_LZ4=OFF -DENABLE_LZO=OFF -DENABLE_JPEG=OFF \
        -DENABLE_DECRYPTION=OFF -DENABLE_UNICE68=OFF -DENABLE_LIBMSPACK=OFF \
        -DENABLE_ASTC=OFF -DENABLE_PVRTC=OFF -DENABLE_NLS=OFF \
        -DENABLE_NETWORKING=OFF -DENABLE_ACHIEVEMENTS=OFF
    cmake --build "$cache/$slice" --target rpcli RomToolsParser --parallel "${ROMTOOLS_BUILD_JOBS:-8}"
}

mkdir -p "$output_dir"
if [[ "$architecture" == universal ]]; then
    build_slice arm64
    build_slice x86_64
    lipo -create "$cache/arm64/bin/rpcli" "$cache/x86_64/bin/rpcli" -output "$cache/rpcli-universal"
    lipo -create "$cache/arm64/lib/libRomToolsParser.dylib" "$cache/x86_64/lib/libRomToolsParser.dylib" \
        -output "$cache/libRomToolsParser-universal.dylib"
    install -m 755 "$cache/rpcli-universal" "$output_dir/rpcli"
    install -m 755 "$cache/libRomToolsParser-universal.dylib" "$output_dir/libRomToolsParser.dylib"
else
    build_slice "$architecture"
    install -m 755 "$cache/$architecture/bin/rpcli" "$output_dir/rpcli"
    install -m 755 "$cache/$architecture/lib/libRomToolsParser.dylib" "$output_dir/libRomToolsParser.dylib"
fi
