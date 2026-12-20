#!/bin/sh
# Download a checksum-pinned release into a temporary directory.
set -eu
run_dodge() {
    [ "$(uname -s)" = Darwin ] && [ "$(/usr/sbin/sysctl -n hw.optional.arm64)" = 1 ] || {
        echo 'Neon Dodge requires Apple silicon.' >&2
        exit 1
    }
    [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 13 ] || exit 1
    [ -t 1 ] || { echo 'Run this inside Terminal.' >&2; exit 1; }
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    version=v0.2.1
    sha=7454827671413a7a636c5856ffa52441e4f3e011345ac6c1c915a5f5160dcacd
    echo "Loading Neon Dodge ${version}..."
    curl -qfsSL --proto '=https' --proto-redir '=https' --retry 2 --max-time 90 "https://github.com/thamothara7/notrackpad/releases/download/$version/NeonDodge-arm64.zip" -o "$tmp/game.zip"
    (cd "$tmp" && printf '%s  game.zip\n' "$sha" | /usr/bin/shasum -a 256 -c -)
    /usr/bin/ditto -xk "$tmp/game.zip" "$tmp"
    /usr/bin/codesign --verify --strict "$tmp/NeonDodge/dodge"
    /usr/bin/codesign --verify --strict "$tmp/NeonDodge/contact"
    "$tmp/NeonDodge/dodge" </dev/tty
}
run_dodge
