import Foundation

/// Orbit in the terminal: tap as the light crosses the gold arc.
struct OrbitScene: Scene {
    static let mode = "--play"
    var round = Orbit()
    var lifted = false
    var finished = false
    var over: Bool { finished }
    var score: Int { round.score }
    var summary: String { "\(round.hits) hits · \(round.misses) misses · best streak \(round.bestStreak)" }

    mutating func ready(_ event: String) -> Bool {
        if event == "up" { lifted = true }
        return lifted
    }
    mutating func touch(_ event: String, _ t: Double) {
        if event == "up" { lifted = true }
        else if event == "tap" && lifted { lifted = false; round.tap(t) }
    }
    mutating func key(_ keys: String, _ t: Double) {
        if keys.contains(" ") { round.tap(t) }
    }
    mutating func advance(_ t: Double) {
        if t >= Orbit.duration { finished = true }
    }

    func draw(_ t: Double, touch: Bool, best: Int, footer: String) {
        let w = 54, h = 17, cx = 26.5, cy = 8.0, rx = 23.0, ry = 7.6
        var rows = Array(repeating: Array(repeating: " ", count: w), count: h)
        func put(_ turns: Double, _ s: String) {
            let a = turns * 2 * .pi
            let x = Int((cx + rx * sin(a)).rounded()), y = Int((cy - ry * cos(a)).rounded())
            if x >= 0 && x < w && y >= 0 && y < h { rows[y][x] = s }
        }
        for tick in 0..<60 { put(Double(tick) / 60, tick % 5 == 0 ? dim+"•"+reset : dim+"·"+reset) }
        var arc = round.target - round.radius
        while arc <= round.target + round.radius { put(arc, gold+"█"+reset); arc += 0.004 }
        let p = min(t, Orbit.duration)
        for n in stride(from: 6, through: 1, by: -1) { put(round.position(p) - Double(n) * 0.008, cyan+(n > 3 ? "·" : "•")+reset) }
        put(round.position(p), cyan+"◉"+reset)
        func center(_ y: Int, _ text: String, _ color: String) {
            let chars = Array(text), x0 = (w - chars.count) / 2
            for (i, c) in chars.enumerated() { rows[y][x0 + i] = (i == 0 ? color : "") + String(c) + (i == chars.count - 1 ? reset : "") }
        }
        center(6, "S C O R E", cyan)
        center(8, String(round.score), gold)
        center(10, "× \(round.streak)  streak", dim)
        let left = Int(ceil(max(0, Orbit.duration - t)))
        let bar = Int((max(0, 1 - t / Orbit.duration) * 30).rounded())
        var lines = [cyan+"N O   T R A C K P A D"+reset+"   "+gold+"O R B I T",
                     "Best \(best)    \(left)s    "+cyan+String(repeating: "━", count: bar)+dim+String(repeating: "━", count: 30 - bar)]
        lines += rows.map { $0.joined() }
        let hint = touch ? (lifted ? "Tap Touch ID inside gold" : "Lift your finger") : "Space   Tap inside gold"
        lines += [gold+round.message, cyan+hint, dim+footer]
        writeScreen(lines)
    }
}
