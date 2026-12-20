# NoTrackpad · Orbit

**One light. One gold arc. Forty seconds.** Tap the Touch ID key on a compatible MacBook when the light crosses the arc. Hit the center for 150 points. Every hit speeds up the light and shrinks the target.

## Play in Terminal

Orbit is also game 1 of the NoTrackpad Terminal program, with a character-drawn dial. It opens every Flow. Build it as the [main README](README.md#03--run-them) shows, then press **1**. Space taps in keyboard play.

## Play the macOS app on Apple silicon

[Download the macOS app](https://github.com/thamothara7/notrackpad/releases/download/v0.1.0/NoTrackpad-arm64.zip) or review [the installer](play.sh) and run it from Terminal.

```sh
curl -fsSL https://raw.githubusercontent.com/thamothara7/notrackpad/v0.2.1/play.sh | sh
```

The installer checks the release SHA-256, verifies the local code signature and opens `~/Applications/NoTrackpad.app`. It leaves an existing install alone. To uninstall, quit and move that app to Trash. This preview has an ad hoc signature only. It lacks Apple notarization and macOS may block it.

## How to play

1. Choose **Space practice** to play without the sensor, or **Play with Touch ID** to opt into a single experimental round.
2. Keep your finger off the key until the countdown starts. Tap lightly and lift fully each time. Never push down on the power button.
3. A hit scores 100 points, or 150 in the center third. Streaks add up to 50 points per hit. A miss resets your streak. Escape or switching apps ends the round early.

## Compatibility and privacy

* **Space practice** runs on Apple silicon Macs with macOS 13 or newer. It never launches the Touch ID helper.
* **Touch ID** is experimental. The helper requires a MacBook with one compatible built-in sensor and matching loaded drivers for macOS build 26B123, 26B131 or 26C60. Other builds, external keyboards and iMacs are unsupported. Hardware evidence is limited to one MacBook Pro. Check your build with `sw_vers -buildVersion`.
* The helper uses undocumented macOS interfaces to request contact reporting. It sends tap and lift events to the game. It does not request fingerprint images or templates, identify a finger, or authenticate anyone. There is no network activity during play. The game saves your high score locally.
* Stay unlocked and avoid simultaneous Touch ID use. Detection and reporting are requested off on exit. Their previous state is unknown. An interrupted session may affect normal Touch ID operation. If cleanup fails, restart your Mac before retrying.

## Build the game

The game and tests are Swift source. The optional Touch ID helper is distributed only as a compiled binary inside the release. A normal build has Space practice only. Use Xcode Command Line Tools with a recent Swift compiler on an Apple silicon Mac.

```sh
./build.sh
open .build/NoTrackpad.app
swiftc Sources/Orbit.swift Tests/Scoring.swift -o .build/test && .build/test
```

To use the release helper in a local build, set `CONTACT_HELPER` to the path of the verified release's `Contents/Helpers/contact` when running the build script.

Inspired by [NoSpeaker](https://github.com/os6/nospeaker) and its one-command Mac demo.
