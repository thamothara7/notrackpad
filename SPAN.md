# NoTrackpad · Span

```text
────────────────────────  NO TRACKPAD presents  ─────────────────────────

   ███████╗██████╗  █████╗ ███╗   ██╗
   ██╔════╝██╔══██╗██╔══██╗████╗  ██║        ┃
   ███████╗██████╔╝███████║██╔██╗ ██║     ●  ┃
   ╚════██║██╔═══╝ ██╔══██║██║╚██╗██║    ██████        ███▀███
   ███████║██║     ██║  ██║██║ ╚████║    ▓▓▓▓▓▓        ▓▓▓▓▓▓▓
   ╚══════╝╚═╝     ╚═╝  ╚═╝╚═╝  ╚═══╝

─  a one-finger game  ────────────────────────────────────  Touch ID  ─
```

**Your Touch ID key is the only controller you need.**

Touch ID is a fingerprint reader, not a button. Still, the sensor notices the instant a finger lands and the instant it lifts. Span uses those two moments and nothing else. Hold the key and a bridge grows. Lift and it drops across the gap. Land on the far platform to cross. Land on gold for a perfect.

Forty-five seconds. Three lives. A terminal window. No fingerprint data is read.

## 01 / before you start

```text
[ unlock your mac ]        and stay on the desktop
[ rest, don't press ]      a light touch is enough. never push the power button
[ hands off the key ]      until the round starts
[ one at a time ]          close other Touch ID games and prompts first
```

**Q** or **Ctrl-C** ends the round and closes the Touch ID session cleanly.

## 02 / run it

`[ from source ]`

You need the Command Line Tools (`xcode-select --install`) on an Apple silicon Mac. Span is Swift source. The optional Touch ID contact helper ships only as a compiled binary inside the [v0.2.1 release](https://github.com/thamothara7/notrackpad/releases/tag/v0.2.1). Download it, verify it and build Span with it.

```sh
git clone https://github.com/thamothara7/notrackpad
cd notrackpad
curl -fsSLo .build-helper.zip https://github.com/thamothara7/notrackpad/releases/download/v0.2.1/NeonDodge-arm64.zip
echo '7454827671413a7a636c5856ffa52441e4f3e011345ac6c1c915a5f5160dcacd  .build-helper.zip' | shasum -a 256 -c -
ditto -xk .build-helper.zip .build-helper && rm .build-helper.zip
CONTACT_HELPER=.build-helper/NeonDodge/contact ./build-span.sh
.build/Span/span
```

Without `CONTACT_HELPER`, `./build-span.sh` builds a keyboard-only game. The build is ad hoc signed and lacks Apple notarization, so macOS may block it.

## 03 / play with it

```text
.build/Span/span            the game
.build/Span/span --check    model, macOS build and Touch ID support. No sensor activation

T                           Touch ID round (experimental)
K                           keyboard round: Space to start growing, Space to drop
Q                           quit and restore the terminal
```

The bridge grows 18 columns a second, so a typical gap takes a third of a second to a second and a half. A crossing scores 100. A perfect on the gold mark scores 200. Each crossing in a row adds 25, up to 125. Gaps widen and platforms shrink as you go. A miss costs a life and you retry the same gap. Your best score is saved on this Mac.

## 04 / needs

An **Apple silicon MacBook** with macOS 13 or later for keyboard play. Touch ID play also needs

```text
[ sensor ]    the built-in Touch ID key, with a matching internal sensor
[ macOS ]     build 26B123, 26B131 or 26C60     check with: sw_vers -buildVersion
[ drivers ]   the reviewed biometric driver set for that build
```

`span --check` tests all three without turning on the sensor. Other MacBooks that pass are **experimental**. Physical testing has been limited to one MacBook Pro. Magic Keyboards with Touch ID, iMacs, Mac minis and Intel Macs are unsupported. Each macOS update changes the drivers, and the helper refuses to start until that build is reviewed. Keyboard play still works.

## 05 / how it works

```text
finger lands    sensor interrupt  →  helper prints "tap"  →  bridge grows
finger lifts    sensor interrupt  →  helper prints "up"   →  bridge drops
```

Choosing T starts a bounded helper session using undocumented macOS interfaces. Both edges arrive by hardware interrupt within milliseconds, so hold time is precise. Span ignores everything else the sensor reports. Swipe direction and contact position are still unproven.

## 06 / honest limits

* A macOS update can break Touch ID play at any time.
* On exit the helper requests detection and reporting off. Their previous state is unknown.
* If Span says cleanup is unconfirmed, restart your Mac before using Touch ID again.
* Helper sessions stop after 55 seconds. Rounds last 45 seconds to stay inside that limit.
* The helper never requests fingerprint images or templates, never identifies a finger and never authenticates anyone. The game writes no sensor logs and uses no network.

## tests

```sh
swiftc -parse-as-library Span/Bridge.swift Tests/BridgeTests.swift -o .build/span-test && .build/span-test
./build-span.sh && python3 Tests/span.py
```

The terminal test runs the built game in a pseudo-terminal with a temporary fake helper. It covers keyboard play, Ctrl-C, a Touch ID hold and lift, an unsupported Mac and a session that ends early. No sensor required.

Inspired by [NoSpeaker](https://github.com/os6/nospeaker), which taught a trackpad to talk with its haptic motor. Span gives the Touch ID key a game to play.
