#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p .build
tmp=$(mktemp -d .build/span.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
xcrun swiftc -O -target arm64-apple-macos13 -parse-as-library Span/*.swift -o "$tmp/span"
codesign --force -s - "$tmp/span"
if [ -n "${CONTACT_HELPER:-}" ]; then
    codesign --verify --strict "$CONTACT_HELPER"
    cp "$CONTACT_HELPER" "$tmp/contact"
fi
if [ -e .build/Span ]; then mv .build/Span "$tmp/previous"; fi
mkdir .build/Span
mv "$tmp/span" .build/Span/
if [ -f "$tmp/contact" ]; then mv "$tmp/contact" .build/Span/; fi
ditto -c -k --keepParent .build/Span .build/Span-arm64.zip
