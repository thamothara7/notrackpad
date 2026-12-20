# NoTrackpad · Neon Dodge

**Play a three-lane arcade game in your Mac's Terminal.** Dodge 19 gates with three shields. A quick swipe across the built-in Touch ID key steers the ship one lane.

```text
   N O   T R A C K P A D       NEON DODGE
   Score 600     Best 1240     ◆ ◆ ◆
   ╭─────────────┬─────────────┬─────────────╮
   │             │             │   ▟█████▙   │
   │      ·      │             │             │
   │             │   ▟█████▙   │             │
   │             │             │      ·      │
   │     /▲\     │  ─────────  │  ─────────  │
   ╰─────────────┴─────────────┴─────────────╯
   Clear  +140    Streak ×3
   READY   Swipe across Touch ID
```

## Play

Use macOS 13+ on Apple silicon. Make your terminal at least 54 columns wide and 23 rows tall. Review [dodge.sh](dodge.sh) before running it.

```sh
curl -fsSL https://raw.githubusercontent.com/thamothara7/notrackpad/v0.2.1/dodge.sh | sh
```

The script downloads the pinned [release](https://github.com/thamothara7/notrackpad/releases/tag/v0.2.1), verifies the archive SHA-256 and both code signatures, runs the game and removes the temporary files on exit. No administrator access or Python required. This development preview is ad hoc signed and lacks Apple notarization. macOS may block it.

| Key | What happens |
|---|---|
| **K** | Keyboard round. Use ← / → or A / D. No Touch ID access. |
| **T** | Experimental Touch ID round. Keep off until READY, then swipe edge to edge in under half a second. Lift fully between moves. Never press the power button. |
| **Q** | Quit and restore the terminal. |

Stay out of the pink block's lane when it reaches your ship. The first block heads straight down the middle. Each dodge earns 100 points plus up to 100 streak points. Survive all 19 to win. The high score stays on your Mac.

## Touch ID preview

Requires a MacBook with a matching internal sensor and driver set on build 26B123, 26B131 or 26C60. Check with `sw_vers -buildVersion`. External keyboards and desktop Macs are unsupported for sensor play. The detector is experimental and can miss or misread gestures. Physical testing has been limited to one MacBook Pro.

The game is Swift source. The optional contact helper ships as a compiled release asset only. Choosing T starts a bounded session using undocumented macOS interfaces. The helper sends direction and readiness events to the game. It does not request fingerprint images, templates or authentication. The game writes no sensor logs and uses no network during play.

Keep Terminal active, stay unlocked and avoid other Touch ID use during a round. Quit before switching apps. On exit the helper requests detection and reporting off. Their previous state is unknown. An interrupted session may affect Touch ID. Restart the Mac if cleanup fails.

## Build from source

The keys above describe the pinned v0.2.1 release. In source, Neon Dodge is now game 2 of the NoTrackpad Terminal program, next to Orbit and Span. It also plays second in a Flow. With Swift and the Command Line Tools installed on an Apple silicon Mac, run

```sh
./build-terminal.sh
.build/NoTrackpad-Terminal/notrackpad
```

Press **2** for Neon Dodge, **F** for a Flow, and **T** to switch between Touch ID and keyboard. To include the binary helper, set `CONTACT_HELPER` to the verified v0.2.1 release's contact executable at build time. The [main README](README.md#03--run-them) shows the full commands.

```sh
swiftc -parse-as-library Terminal/Road.swift Tests/RoadTests.swift -o .build/road-test && .build/road-test
./build-terminal.sh && python3 Tests/terminal.py
```

The integration tests use a temporary fake helper. No sensor required.

Back to [all NoTrackpad games](README.md).
