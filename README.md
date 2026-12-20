# NoTrackpad

```text
─────────────────────────────  NO TRACKPAD  ─────────────────────────────

                     N  O     T  R  A  C  K  P  A  D

                 ┃                    /▲\              ·  ·
             ●   ┃                                  ·        ·
          ██████        ███▀███     ▟█████▙        ·    ●     ·

─  touch id games  ───────────────────────────────────────────  macbook  ─
```

**Put the trackpad down. Play with your fingerprint key.**

The Touch ID key on a MacBook is a fingerprint reader, not a game controller. It still notices the instant a finger lands and the instant it lifts. NoTrackpad turns those moments into three Terminal games, and a Flow that plays them back to back.

Three games. One key. One program. No fingerprint data read.

## 01 / before you start

```text
[ unlock your mac ]        stay on the desktop with the game in front
[ rest, don't press ]      a light touch is enough. never push the power button
[ hands off the key ]      until the game says go
[ one at a time ]          no other Touch ID prompts or games during a round
```

**N** ends the current game (in a Flow, it moves on to the next one). **Q** or **Ctrl-C** quits and closes the Touch ID session cleanly.

## 02 / the games

```text
F   FLOW          Orbit → Neon Dodge → Span, one total score    about 2½ min
1   ORBIT         tap as the light crosses the gold arc         40 s
2   NEON DODGE    swipe across Touch ID to change lanes         19 gates
3   SPAN          hold to grow a bridge, lift to drop it        45 s
```

`[ flow ]` **all three in a row**

Pick **F** and the games run back to back. A title card before each one explains the move and counts down from four. Press Space to start sooner or N to skip. The Flow ends with every game's score and a total. A Flow sets a best only when all three games finish. Each game opens its own short Touch ID session, so the sensor is never on for longer than one round.

`[ 1 · orbit ]`

```text
                 ███████·        ·  · · •
             ████                         · ·
          ███             S C O R E           ·
        ███                  450               ·•
       ██                 × 3  streak            ·
             · ·                          · ·
                 • · ·  ·        ◉•••···•
```

A light circles the dial. Tap Touch ID as it crosses the gold arc. Hit the center for more. Every hit speeds the light up and shrinks the arc. [Full guide](ORBIT.md)

`[ 2 · neon dodge ]`

Dodge 19 pink blocks across three lanes with three shields. Swipe edge to edge across Touch ID to move one lane. [Full guide](DODGE.md)

`[ 3 · span ]`

```text
   N O   T R A C K P A D   S P A N
   Score 300    Best 900    31s    ♥ ♥ ♥
   ╭──────────────────────────────────────╮
   │      ┃                               │
   │      ┃                               │
   │     ●┃                               │
   │  █████          ███▀███              │
   │  ▓▓▓▓▓          ▓▓▓▓▓▓▓              │
   ╰──────────────────────────────────────╯
   Perfect  +225     2 crossed · 1 perfect
```

Hold Touch ID and the bridge grows. Lift and it drops. Land on the far platform to cross, and on gold for a perfect. Span uses only the land and lift moments, the steadiest signals the sensor gives. [Full guide](SPAN.md)

## 03 / run them

`[ from source ]`

You need the Command Line Tools (`xcode-select --install`). One program holds all three games. The Touch ID helper comes from the v0.2.1 release and is checked against its SHA-256.

```sh
git clone https://github.com/thamothara7/notrackpad
cd notrackpad
curl -fsSLo .build-helper.zip https://github.com/thamothara7/notrackpad/releases/download/v0.2.1/NeonDodge-arm64.zip
echo '7454827671413a7a636c5856ffa52441e4f3e011345ac6c1c915a5f5160dcacd  .build-helper.zip' | shasum -a 256 -c -
ditto -xk .build-helper.zip .build-helper && rm .build-helper.zip
CONTACT_HELPER=.build-helper/NeonDodge/contact ./build-terminal.sh
.build/NoTrackpad-Terminal/notrackpad
```

Without `CONTACT_HELPER` you get keyboard play only. **T** on the menu switches between Touch ID and keyboard. The build is ad hoc signed, not notarized, and macOS may block it.

`[ earlier releases ]`

These one-line installers still run the pinned v0.2.1 Neon Dodge and the v0.1.0 Orbit macOS window app.

`[ neon dodge · one line ]`

```sh
curl -fsSL https://raw.githubusercontent.com/thamothara7/notrackpad/v0.2.1/dodge.sh | sh
```

`[ orbit · one line ]`

```sh
curl -fsSL https://raw.githubusercontent.com/thamothara7/notrackpad/v0.2.1/play.sh | sh
```

Review [dodge.sh](dodge.sh) and [play.sh](play.sh) before running them. Both verify the release SHA-256 and code signatures, and need no administrator access or Python.

`[ no touch id? ]`

Press **T** on the menu to switch to keyboard play. The sensor never starts. Orbit and Span use Space, and Neon Dodge uses ← / → or A / D.

## 04 / needs

```text
[ mac ]       an Apple silicon MacBook with macOS 13 or later
[ key ]       the built-in Touch ID key, with a matching internal sensor
[ macOS ]     build 26B123, 26B131 or 26C60     check with: sw_vers -buildVersion
[ drivers ]   the reviewed biometric driver set for that build
[ terminal ]  at least 58 × 23
```

To check whether a Mac qualifies without turning on the sensor, run `.build/NoTrackpad-Terminal/notrackpad --check`. Other MacBooks that pass are **experimental**. Physical testing has been limited to one MacBook Pro. Sensor play does not support Magic Keyboards with Touch ID, iMacs, Mac minis or Intel Macs. Each macOS update changes the drivers, and the helper refuses to start until that build is reviewed.

## 05 / privacy and limits

* The games are Swift source. The optional contact helper ships only as a compiled release asset.
* Touch ID rounds start a bounded helper session using undocumented macOS interfaces. A macOS update can break them at any time.
* The helper sends tap, lift, readiness and direction events. It never requests fingerprint images or templates, never identifies a finger and never authenticates anyone.
* No sensor logs. No network use during play. High scores stay on your Mac.
* On exit the helper requests detection and reporting off. Their previous state is unknown. If a game says cleanup is unconfirmed, restart your Mac before using Touch ID again.

## 06 / tests

```sh
swiftc -parse-as-library Sources/Orbit.swift Tests/Scoring.swift -o .build/test && .build/test
swiftc -parse-as-library Terminal/Road.swift Tests/RoadTests.swift -o .build/road-test && .build/road-test
swiftc -parse-as-library Terminal/Bridge.swift Tests/BridgeTests.swift -o .build/span-test && .build/span-test
./build-terminal.sh && python3 Tests/terminal.py
```

The terminal test drives the built program with a temporary fake helper. It covers a full Flow, each game's Touch ID events, keyboard play, Ctrl-C, an unsupported Mac and a session that ends early. No sensor required.

Inspired by [NoSpeaker](https://github.com/os6/nospeaker), which taught a MacBook trackpad to talk with its haptic motor and set the bar for a one-command Mac demo.
