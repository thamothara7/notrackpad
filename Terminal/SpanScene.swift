import Foundation

/// Span: hold Touch ID to grow a bridge, lift to drop it.
struct SpanScene: Scene {
    static let mode = "--play"
    static let sky = 14
    var bridge = Bridge()
    var lifted = false
    var down = false
    var over: Bool { bridge.over }
    var score: Int { bridge.score }
    var summary: String { "\(bridge.crossed) crossed · \(bridge.perfects) perfect · \(bridge.lives) lives left" }

    mutating func ready(_ event: String) -> Bool {
        if event == "up" { lifted = true }
        return lifted
    }
    mutating func touch(_ event: String, _ t: Double) {
        if event == "up" {
            lifted = true
            if down { bridge.release(t) }
            down = false
        } else if event == "tap" && lifted {
            down = true
            bridge.press(t)
        }
    }
    mutating func key(_ keys: String, _ t: Double) {
        guard keys.contains(" ") else { return }
        if case .growing = bridge.phase { bridge.release(t) } else { bridge.press(t) }
    }
    mutating func advance(_ t: Double) { bridge.advance(t) }

    func draw(_ t: Double, touch: Bool, best: Int, footer: String) {
        let b = bridge, w = Bridge.width, sky = Self.sky
        var rows = Array(repeating: Array(repeating: " ", count: w), count: sky + 2)
        func put(_ x: Int, _ y: Int, _ s: String) { if x >= 0 && x < w && y >= 0 && y < rows.count { rows[y][x] = s } }
        for x in 0..<w where (x * 7 + Int(t * 2)) % 23 == 0 { put(x, (x * 5) % 6, dim+"·"+reset) }
        for x in 2..<b.edge { put(x, sky, cyan+"█"+reset); put(x, sky+1, cyan+"▓"+reset) }
        for x in b.next..<min(w, b.next + b.nextWidth) {
            put(x, sky, (b.centers.contains(x) ? gold+"▀" : pink+"█")+reset)
            put(x, sky+1, pink+"▓"+reset)
        }
        let length = b.stick(t)
        var vertical = false
        switch b.phase {
        case .growing: vertical = true
        case .falling(let since): vertical = t - since < 0.11
        default: break
        }
        if vertical {
            let tall = min(sky, Int((length / 2).rounded(.up)))
            for y in 0..<tall { put(b.edge - 1, sky - 1 - y, gold+"┃"+reset) }
        } else if length > 0 {
            for x in b.edge..<min(w, b.edge + Int(length.rounded())) { put(x, sky, gold+"━"+reset) }
        }
        let x = b.hero(t)
        if case .dropped = b.phase { put(x, sky, pink+"×"+reset) }
        else { put(x, sky - 1, cyan+"●"+reset) }

        var held = false
        if case .growing = b.phase { held = true }
        let hint = !touch ? (held ? "Space   Drop the bridge" : "Space   Start growing")
            : held ? "Lift your finger to drop" : b.phase == .ready ? "Hold Touch ID to grow" : "Wait…"
        let left = Int(ceil(max(0, Bridge.duration - t)))
        var lines = [cyan+"N O   T R A C K P A D"+reset+"   "+gold+"S P A N",
                     "Score \(b.score)    Best \(best)    \(left)s    "+pink+String(repeating: "♥ ", count: b.lives),
                     dim+"╭"+String(repeating: "─", count: w)+"╮"]
        lines += rows.map { dim+"│"+reset+$0.joined()+dim+"│" }
        lines += [dim+"╰"+String(repeating: "─", count: w)+"╯",
                  gold+b.message+reset+dim+"     \(b.crossed) crossed · \(b.perfects) perfect",
                  (held ? gold : cyan)+hint,
                  dim+footer]
        writeScreen(lines)
    }
}
