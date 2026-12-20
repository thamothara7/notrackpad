#!/bin/sh
# Install a pinned Orbit build for the current user. No administrator privileges.
set -eu
install_orbit() {
    [ "$(uname -s)" = Darwin ] && [ "$(/usr/sbin/sysctl -n hw.optional.arm64)" = 1 ] || {
        echo 'NoTrackpad requires Apple silicon.' >&2
        exit 1
    }
    [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 13 ] || {
        echo 'macOS 13 or later required.' >&2
        exit 1
    }
    version=v0.1.0
    sha=226b98b67770755088fa3da40a091c8cfb863245c3df909d467a7ac3dec3ce6b
    dest="$HOME/Applications/NoTrackpad.app"
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        echo "Already present at $dest. Move it aside to reinstall." >&2
        exit 1
    fi
    mkdir -p "$HOME/Applications"
    tmp=$(mktemp -d "$HOME/Applications/.notrackpad.XXXXXXXX")
    trap 'rm -rf "$tmp"' EXIT
    echo "Downloading NoTrackpad ${version}..."
    curl -qfsSL --proto '=https' --proto-redir '=https' --retry 2 "https://github.com/thamothara7/notrackpad/releases/download/$version/NoTrackpad-arm64.zip" -o "$tmp/game.zip"
    (cd "$tmp" && printf '%s  game.zip\n' "$sha" | /usr/bin/shasum -a 256 -c -)
    /usr/bin/ditto -xk "$tmp/game.zip" "$tmp"
    /usr/bin/codesign --verify --deep --strict "$tmp/NoTrackpad.app"
    mv -n "$tmp/NoTrackpad.app" "$dest"
    echo "Installed $dest"
    /usr/bin/open "$dest"
}
install_orbit
