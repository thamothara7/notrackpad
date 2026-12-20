import Foundation


var failures = 0
var verdict = ""
func check(_ condition: Bool, _ label: String) {
    if !condition { failures += 1; print("FAIL", label) }
}
/// Hold for exactly long enough to reach `column`, then play out the animation.
func cross(_ b: inout Bridge, to column: Int, at t: Double) -> Double {
    let hold = (Double(column - b.edge + 1) - 0.0) / Bridge.growth
    b.press(t)
    b.release(t + hold)
    var clock = t + hold
    while !b.over && b.phase != .ready {
        clock += 0.01
        b.advance(clock)
        switch b.phase { case .crossed, .dropped: verdict = b.message; default: break }
    }
    return clock
}

@main struct BridgeTests {
    static func main() {
        var b = Bridge(seed: 7)
        check(b.phase == .ready && b.lives == 3, "starts ready")
        check(b.gap >= 5 && b.next + b.nextWidth <= Bridge.width, "first gap fits")
        var t = cross(&b, to: b.centers.lowerBound, at: 0.5)
        check(b.crossed == 1 && b.perfects == 1 && b.score == 200, "perfect landing scores 200")
        check(b.platform == b.edge - 2, "far platform becomes the start")

        t = cross(&b, to: b.next, at: t + 0.1)
        let edgePerfect = b.perfects == 2
        check(b.crossed == 2 && b.score == (edgePerfect ? 425 : 325), "edge landing adds streak bonus")

        t = cross(&b, to: b.next - 1, at: t + 0.1)
        check(b.lives == 2 && b.crossed == 2 && b.streak == 0 && verdict.hasPrefix("Too short"), "one column short drops a life")
        let gap = b.gap
        t = cross(&b, to: b.next + b.nextWidth, at: t + 0.1)
        check(b.lives == 1 && b.gap == gap && verdict.hasPrefix("Too long"), "overshoot keeps the same gap")

        // Ignored input: release before press, press while animating.
        var c = Bridge(seed: 1)
        c.release(1)
        check(c.phase == .ready, "release without press is ignored")
        c.press(1); c.release(1.3); c.press(1.31)
        check(c.phase == .falling(1.3), "press during fall is ignored")
        check(abs(c.length - 0.3 * Bridge.growth) < 1e-9, "length follows hold time")

        // Holding forever caps the bridge.
        var d = Bridge(seed: 2)
        d.press(0)
        check(d.stick(10) == Bridge.maxLength, "bridge length is capped")

        // Three misses end the round; the clock ends it too.
        var e = Bridge(seed: 3)
        var clock = 0.0
        for _ in 0..<3 { clock = cross(&e, to: e.next - 2, at: clock + 0.1) }
        check(e.over && e.lives == 0, "three misses end the round")
        var f = Bridge(seed: 4)
        f.advance(Bridge.duration)
        check(f.over && f.finishedAt == Bridge.duration, "clock ends the round")
        f.press(Bridge.duration + 1)
        check(f.phase == .ready, "no input after the round")

        // Generated gaps always fit on screen.
        var g = Bridge(seed: 99)
        for i in 0..<200 {
            g.crossed = i
            g.layout(width: Int.random(in: 2...8))
            check(g.gap >= 5 && g.nextWidth >= 2 && g.next + g.nextWidth <= Bridge.width - 1, "layout \(i) fits")
            check(Double(g.next + g.nextWidth - g.edge) <= Bridge.maxLength, "layout \(i) reachable")
        }

        print(failures == 0 ? "PASS bridge" : "\(failures) failure(s)")
        exit(failures == 0 ? 0 : 1)
    }
}
