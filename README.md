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

The Touch ID key on a MacBook is a fingerprint reader, not a game controller. It still notices the instant a finger lands and the instant it lifts. NoTrackpad turns those moments into games.

Three games. One key. No fingerprint data read.

## 01 / before you start

```text
[ unlock your mac ]        stay on the desktop with the game in front
[ rest, don't press ]      a light touch is enough. never push the power button
[ hands off the key ]      until the game says go
[ one at a time ]          no other Touch ID prompts or games during a round
```

**Q** or **Ctrl-C** ends a Terminal game and closes the Touch ID session cleanly. In Orbit, press **Escape**.

## 02 / the games

```text
03  SPAN          hold to grow a bridge, lift to drop it      Terminal · 45 s
02  NEON DODGE    swipe across Touch ID to change lanes       Terminal · 19 gates
01  ORBIT         tap as the light crosses the gold arc       macOS window · 40 s
```

`[ 03 · span ]` **newest**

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

`[ 02 · neon dodge ]`

Dodge 19 pink blocks across three lanes with three shields. Swipe edge to edge across Touch ID to move one lane. [Full guide](DODGE.md)

`[ 01 · orbit ]`

A light circles a dial. Tap Touch ID as it crosses the gold arc. Every hit speeds it up. [Full guide](ORBIT.md)

## 03 / run them

`[ span · from source ]`

You need the Command Line Tools (`xcode-select --install`). The Touch ID helper comes from the v0.2.1 release and is checked against its SHA-256.

```sh
git clone https://github.com/thamothara7/notrackpad
cd notrackpad
curl -fsSLo .build-helper.zip https://github.com/thamothara7/notrackpad/releases/download/v0.2.1/NeonDodge-arm64.zip
echo '7454827671413a7a636c5856ffa52441e4f3e011345ac6c1c915a5f5160dcacd  .build-helper.zip' | shasum -a 256 -c -
ditto -xk .build-helper.zip .build-helper && rm .build-helper.zip
CONTACT_HELPER=.build-helper/NeonDodge/contact ./build-span.sh
.build/Span/span
```

`[ neon dodge · one line ]`

```sh
curl -fsSL https://raw.githubusercontent.com/thamothara7/notrackpad/v0.2.1/dodge.sh | sh
```

`[ orbit · one line ]`

```sh
curl -fsSL https://raw.githubusercontent.com/thamothara7/notrackpad/v0.2.1/play.sh | sh
```

Review [dodge.sh](dodge.sh) and [play.sh](play.sh) before running them. Both verify the release SHA-256 and code signatures. No administrator access or Python is needed. These are development previews. They are ad hoc signed, not notarized, and macOS may block them.

`[ no touch id? ]`

Every game has a mode that never starts the sensor. Press **K** in Span and Neon Dodge, or choose **Space practice** in Orbit.

## 04 / needs

```text
[ mac ]       an Apple silicon MacBook with macOS 13 or later
[ key ]       the built-in Touch ID key, with a matching internal sensor
[ macOS ]     build 26B123, 26B131 or 26C60     check with: sw_vers -buildVersion
[ drivers ]   the reviewed biometric driver set for that build
[ terminal ]  58 × 23 for Span, 54 × 23 for Neon Dodge
```

To check whether a Mac qualifies without turning on the sensor, run `.build/Span/span --check`. Other MacBooks that pass are **experimental**. Physical testing has been limited to one MacBook Pro. Sensor play does not support Magic Keyboards with Touch ID, iMacs, Mac minis or Intel Macs. Each macOS update changes the drivers, and the helper refuses to start until that build is reviewed.

## 05 / privacy and limits

* The games are Swift source. The optional contact helper ships only as a compiled release asset.
* Touch ID rounds start a bounded helper session using undocumented macOS interfaces. A macOS update can break them at any time.
* The helper sends tap, lift, readiness and direction events. It never requests fingerprint images or templates, never identifies a finger and never authenticates anyone.
* No sensor logs. No network use during play. High scores stay on your Mac.
* On exit the helper requests detection and reporting off. Their previous state is unknown. If a game says cleanup is unconfirmed, restart your Mac before using Touch ID again.

## 06 / tests

```sh
swiftc -parse-as-library Span/Bridge.swift Tests/BridgeTests.swift -o .build/span-test && .build/span-test
./build-span.sh && python3 Tests/span.py
swiftc -parse-as-library Terminal/Road.swift Tests/RoadTests.swift -o .build/road-test && .build/road-test
./build-dodge.sh && python3 Tests/terminal.py
swiftc -parse-as-library Sources/Orbit.swift Tests/Scoring.swift -o .build/test && .build/test
```

The terminal tests use a temporary fake helper. No sensor required.

Inspired by [NoSpeaker](https://github.com/os6/nospeaker), which taught a MacBook trackpad to talk with its haptic motor and set the bar for a one-command Mac demo.
