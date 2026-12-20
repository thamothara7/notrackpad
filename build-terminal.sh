#!/bin/sh
# Builds the NoTrackpad Terminal edition: Orbit, Neon Dodge and Span in one program.
set -eu
cd "$(dirname "$0")"
mkdir -p .build
tmp=$(mktemp -d .build/terminal.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
xcrun swiftc -O -target arm64-apple-macos13 -parse-as-library Terminal/*.swift Sources/Orbit.swift -o "$tmp/notrackpad"
codesign --force -s - "$tmp/notrackpad"
if [ -n "${CONTACT_HELPER:-}" ]; then
    codesign --verify --strict "$CONTACT_HELPER"
    cp "$CONTACT_HELPER" "$tmp/contact"
fi
if [ -e .build/NoTrackpad-Terminal ]; then mv .build/NoTrackpad-Terminal "$tmp/previous"; fi
mkdir .build/NoTrackpad-Terminal
mv "$tmp/notrackpad" .build/NoTrackpad-Terminal/
if [ -f "$tmp/contact" ]; then mv "$tmp/contact" .build/NoTrackpad-Terminal/; fi
ditto -c -k --keepParent .build/NoTrackpad-Terminal .build/NoTrackpad-Terminal-arm64.zip
