#!/bin/bash

# Builds a Release iSnap.app with Apple's Command Line Tools; full Xcode is not needed.
#
# Usage: build-app.sh OUTPUT_APP [SIGNING_IDENTITY]
# Without an identity the app is ad-hoc signed, which is fine for checking a build
# but makes macOS forget the Screen Recording permission on every rebuild.

set -euo pipefail

output_app="${1:?usage: build-app.sh OUTPUT_APP [SIGNING_IDENTITY]}"
identity="${2:--}"
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# These two values must match the Xcode project.
bundle_id="com.mohmedvaid.iSnap"
minimum_macos="13.0"

if [[ "$output_app" != *.app ]]; then
    printf '%s\n' "The output path must end in .app" >&2
    exit 1
fi

rm -rf "$output_app"
mkdir -p "$output_app/Contents/MacOS"

# Build for the actual chip. In a Terminal running under Rosetta, uname reports Intel.
architecture="$(uname -m)"
if [[ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" == "1" ]]; then
    architecture="arm64"
fi

compiler_options=()

# Updating the Command Line Tools can leave behind an old module.modulemap that defines
# the same module as its replacement, bridging.modulemap. Every build then fails with
# "redefinition of module 'SwiftBridging'". Hide the old file from this build only.
swift_headers="$(xcode-select -p)/usr/include/swift"
if grep -qs 'module SwiftBridging' "$swift_headers/module.modulemap" \
    && grep -qs 'module SwiftBridging' "$swift_headers/bridging.modulemap"; then
    overlay_dir="$repo_root/.build/overlay"
    mkdir -p "$overlay_dir"
    : > "$overlay_dir/empty.modulemap"
    cat > "$overlay_dir/overlay.yaml" <<OVERLAY
{"version": 0, "case-sensitive": "false", "roots": [
  {"name": "$swift_headers", "type": "directory", "contents": [
    {"name": "module.modulemap", "type": "file",
     "external-contents": "$overlay_dir/empty.modulemap"}]}]}
OVERLAY
    compiler_options+=(-vfsoverlay "$overlay_dir/overlay.yaml")
fi

# Compiling Apple's SDK modules takes most of the first build, so keep them for the next one.
xcrun swiftc \
    -module-cache-path "$repo_root/.build/module-cache" \
    -swift-version 5 -O -j "$(sysctl -n hw.ncpu)" \
    -module-name iSnap ${compiler_options[@]+"${compiler_options[@]}"} \
    -target "$architecture-apple-macosx$minimum_macos" \
    "$repo_root"/iSnap/*.swift \
    -o "$output_app/Contents/MacOS/iSnap"

# Fill in the values Xcode would normally substitute.
plist="$output_app/Contents/Info.plist"
cp "$repo_root/iSnap/Info.plist" "$plist"
plutil -replace CFBundleDevelopmentRegion -string en "$plist"
plutil -replace CFBundleExecutable -string iSnap "$plist"
plutil -replace CFBundleIdentifier -string "$bundle_id" "$plist"
plutil -replace CFBundleName -string iSnap "$plist"
plutil -replace LSMinimumSystemVersion -string "$minimum_macos" "$plist"
if grep -Fq '$(' "$plist"; then
    printf '%s\n' "Info.plist has a build setting that build-app.sh does not fill in." >&2
    exit 1
fi
printf 'APPL????' > "$output_app/Contents/PkgInfo"

sign_options=(--force --options runtime --timestamp=none --sign "$identity")
if [[ "$identity" != "-" ]]; then
    sign_options+=("-r=designated => identifier \"$bundle_id\" and certificate leaf = H\"$identity\"")
fi
codesign "${sign_options[@]}" "$output_app"
codesign --verify --deep --strict "$output_app"
