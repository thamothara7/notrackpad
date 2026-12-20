#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p .build
tmp=$(mktemp -d .build/dodge.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
xcrun swiftc -O -target arm64-apple-macos13 -parse-as-library Terminal/*.swift -o "$tmp/dodge"
codesign --force -s - "$tmp/dodge"
if [ -n "${CONTACT_HELPER:-}" ]; then
    codesign --verify --strict "$CONTACT_HELPER"
    cp "$CONTACT_HELPER" "$tmp/contact"
fi
if [ -e .build/NeonDodge ]; then mv .build/NeonDodge "$tmp/previous"; fi
mkdir .build/NeonDodge
mv "$tmp/dodge" .build/NeonDodge/
if [ -f "$tmp/contact" ]; then mv "$tmp/contact" .build/NeonDodge/; fi
ditto -c -k --keepParent .build/NeonDodge .build/NeonDodge-arm64.zip
