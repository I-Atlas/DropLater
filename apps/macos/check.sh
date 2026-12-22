#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
if [[ $(uname -m) != arm64 ]]; then
    echo "DropLater requires an Apple Silicon Mac running natively." >&2
    exit 1
fi

project=(-project apps/macos/DropLater.xcodeproj -scheme DropLater
         -destination platform=macOS,arch=arm64 -derivedDataPath .build/mac)
products=.build/mac/Build/Products
xcodebuild "${project[@]}" -configuration Debug build-for-testing
xcrun xctest "$products/Debug/DropLaterTests.xctest"
xcodebuild "${project[@]}" -configuration Release build
for configuration in Debug Release; do
    app="$products/$configuration/DropLater.app"
    archs=$(lipo -archs "$app/Contents/MacOS/DropLater")
    echo "$configuration architectures: $archs"
    [[ $archs == arm64 ]]
    codesign --verify --strict "$app"
done
