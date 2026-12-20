#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p .build
stage=$(mktemp -d "$PWD/.build/build.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/NoTrackpad.app"
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents"
xcrun swiftc -O -target arm64-apple-macos13 -parse-as-library Sources/*.swift -o "$app/Contents/MacOS/NoTrackpad"
if [ -n "${CONTACT_HELPER:-}" ]; then
    codesign --verify --strict "$CONTACT_HELPER"
    mkdir "$app/Contents/Helpers"
    cp "$CONTACT_HELPER" "$app/Contents/Helpers/contact"
fi
codesign -f -s - "$app"
codesign --verify --deep --strict "$app"
ditto -c -k --keepParent "$app" .build/NoTrackpad-arm64.zip
if [ -e .build/NoTrackpad.app ]; then mv .build/NoTrackpad.app "$stage/old.app"; fi
mv "$app" .build/
echo "Built .build/NoTrackpad.app"
