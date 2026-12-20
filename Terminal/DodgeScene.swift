import Foundation

/// Neon Dodge: swipe across Touch ID to change lanes.
struct DodgeScene: Scene {
    static let mode = "--swipes"
    var road = Road()
    var ready = false
    var feedback = "Lift and wait"
    var keyBuffer = ""
    var over: Bool { road.over }
    var score: Int { road.score }
    var summary: String { "\(road.cleared) cleared · \(road.lives) shields left" }

    mutating func ready(_ event: String) -> Bool {
        touch(event, 0)
        return event == "ready"
    }
    mutating func touch(_ event: String, _ t: Double) {
        switch event {
        case "ready":
            ready = true
            feedback = "READY   Swipe across Touch ID"
        case "left", "right":
            if ready { road.move(event == "left" ? -1 : 1) }
            ready = false
            feedback = "Lift and wait for READY"
        case "retry":
            feedback = ready ? "Try edge to edge, then lift" : "Lift and wait for READY"
        default: break
        }
    }
    mutating func key(_ keys: String, _ t: Double) {
        for byte in keys.utf8 {
            if byte == 27 { keyBuffer = "\u{1b}"; continue }
            if byte == 91 && keyBuffer == "\u{1b}" { keyBuffer = esc; continue }
            if keyBuffer == esc {
                if byte == 68 { road.move(-1) }
                if byte == 67 { road.move(1) }
            } else if byte == 97 || byte == 65 { road.move(-1) }
            else if byte == 100 || byte == 68 { road.move(1) }
            keyBuffer = ""
        }
    }
    mutating func advance(_ t: Double) { road.advance(t) }

    func draw(_ t: Double, touch: Bool, best: Int, footer: String) {
        let barrier = dim+"│"+reset
        var lines = [cyan+"N O   T R A C K P A D"+reset+"   "+pink+"N E O N   D O D G E",
                     "Score \(road.score)     Best \(best)     "+gold+String(repeating: "◆ ", count: road.lives),
                     dim+"╭─────────────┬─────────────┬─────────────╮"]
        var blocks = [Int: Int]()
        for g in road.gates {
            let remaining = g.arrival - t
            if remaining > g.approach { break }
            blocks[g.lane] = Int((1 - remaining / g.approach) * 13)
        }
        let impact = t - road.flash < 0.35 && road.crashed
        for y in 0...13 {
            var line = barrier
            for x in 0..<3 {
                if y == 13 && x == road.lane {
                    line += (impact ? pink+"    * × *    " : cyan+"     /▲\\     ")+reset
                } else if blocks[x] == y {
                    line += pink+"   ▟█████▙   "+reset
                } else if y == 13 {
                    line += dim+"  ─────────  "+reset
                } else {
                    line += (y + Int(t * 7) + x) % 4 == 0 ? dim+"      ·      "+reset : "             "
                }
                line += barrier
            }
            lines.append(line)
        }
        lines += [dim+"╰─────────────┴─────────────┴─────────────╯",
                  (impact ? pink : gold)+road.feedback,
                  cyan+(touch ? feedback : "← / →   Change lanes"),
                  dim+footer+"     \(19 - road.gates.count)/19 gates"]
        writeScreen(lines)
    }
}
