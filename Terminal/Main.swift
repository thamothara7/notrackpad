import Foundation
import Darwin

/// The three games, in Flow order.
private struct Game {
    let id: String, number: String, name: String, short: String, color: String
    let how: [String]
    let touchHow: String, keyHow: String
}
private let games = [
    Game(id: "orbit", number: "01", name: "O R B I T", short: "Orbit", color: cyan,
         how: ["A light circles the dial. Tap as it crosses the gold arc.",
               "Hit the center for more. Each hit speeds the light up."],
         touchHow: "Tap Touch ID lightly and lift fully each time.", keyHow: "Press Space to tap."),
    Game(id: "dodge", number: "02", name: "N E O N   D O D G E", short: "Neon Dodge", color: pink,
         how: ["Pink blocks fall down three lanes. Stay out of their way.",
               "Survive 19 gates with three shields."],
         touchHow: "Wait for READY, swipe edge to edge, lift.", keyHow: "Use ← / → or A / D."),
    Game(id: "span", number: "03", name: "S P A N", short: "Span", color: gold,
         how: ["Hold to grow a bridge. Lift to drop it across the gap.",
               "Land on the far platform. Gold is perfect."],
         touchHow: "Hold Touch ID to grow, lift to drop.", keyHow: "Space to start growing, Space to drop."),
]

private enum Intro { case start, skip, quit }

/// A short title card before each game. Starts by itself, or on Space.
private func intro(_ g: Game, touch: Bool, flow: Int?) -> Intro {
    let end = now() + 4
    while !quit {
        let left = Int(ceil(end - now()))
        if left <= 0 { return .start }
        let header = flow.map { "F L O W   ·   \($0 + 1) / 3" } ?? "N O   T R A C K P A D"
        writeScreen(["", dim+header, "", g.color+"\(g.number)   \(g.name)", ""] + g.how + ["",
                     cyan+(touch ? g.touchHow : g.keyHow),
                     touch ? "Keep your finger off Touch ID until the round starts." : dim+"Keyboard round. Touch ID stays off.",
                     "", gold+"Starting in \(left)",
                     dim+"Space   Start now     N   Skip     Q   Quit"])
        let keys = readKeys(0).lowercased()
        if keys.contains("q") { quit = true }
        if keys.contains("n") { return .skip }
        if keys.contains(" ") { return .start }
        usleep(30000)
    }
    return .quit
}

private func run(_ index: Int, helper: URL?, best: Int, footer: String) -> (Ending, Int, String) {
    func go<S: Scene>(_ scene: S) -> (Ending, Int, String) {
        var scene = scene
        let ending = play(&scene, helper: helper, best: best, footer: footer)
        return (ending, scene.score, scene.summary)
    }
    switch index {
    case 0: return go(OrbitScene())
    case 1: return go(DodgeScene())
    default: return go(SpanScene())
    }
}

/// `notrackpad --check`: report this Mac's profile without touching the sensor.
private func report(_ helper: URL?) -> Int32 {
    print("model  \(sysctlString("hw.model"))\nbuild  \(sysctlString("kern.osversion"))")
    guard let helper else { print("touch  helper missing; keyboard play only"); return 1 }
    let task = Process()
    task.executableURL = helper
    task.arguments = ["--check"]
    task.standardInput = FileHandle.nullDevice
    task.standardOutput = FileHandle.nullDevice
    guard (try? task.run()) != nil else { print("touch  helper failed to start"); return 1 }
    task.waitUntilExit()
    print(task.terminationStatus == 0 ? "touch  compatible (experimental)" : "touch  unsupported; keyboard play only")
    return task.terminationStatus
}

private struct Played { let index: Int, score: Int, note: String, finished: Bool }

@main struct NoTrackpadTerminal {
    static func main() {
        let helperURL = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath()
            .deletingLastPathComponent().appendingPathComponent("contact")
        let helper = FileManager.default.isExecutableFile(atPath: helperURL.path) ? helperURL : nil
        if CommandLine.arguments.dropFirst().first == "--check" { exit(report(helper)) }
        guard isatty(0) == 1, isatty(1) == 1, fits() else {
            print("Open a Terminal window at least 58 columns × 23 rows.")
            exit(1)
        }
        let check = Check(helper)
        var original = termios()
        guard tcgetattr(0, &original) == 0 else { exit(1) }
        var mode = original
        withUnsafeMutableBytes(of: &mode.c_cc) {
            $0[Int(VMIN)] = 0
            $0[Int(VTIME)] = 0
        }
        mode.c_lflag &= ~tcflag_t(ICANON | ECHO)
        for sig in [SIGINT, SIGHUP, SIGTERM, SIGTSTP] { signal(sig) { _ in quit = true } }
        signal(SIGPIPE, SIG_IGN)
        guard tcsetattr(0, TCSANOW, &mode) == 0 else { exit(1) }
        print(esc+"?1049h"+esc+"?25l", terminator: "")
        fflush(stdout)
        var warning = false
        defer {
            tcsetattr(0, TCSAFLUSH, &original)
            print(reset+esc+"?25h"+esc+"?1049l", terminator: "")
            if warning { print("Touch ID cleanup unconfirmed. Restart your Mac before using Touch ID again.") }
        }
        let defaults = UserDefaults(suiteName: "com.github.thamothara7.notrackpad.terminal")!
        var unsupported = false
        var wantTouch = true
        var result = "Three games. One key. Play one, or all three in a Flow."

        /// Plays games in order. Returns false when the whole program should stop.
        func session(_ order: [Int], flow: Bool) -> Bool {
            var played: [Played] = []
            for (step, index) in order.enumerated() {
                let g = games[index]
                let touch = wantTouch && !unsupported && check.compatible == true
                switch intro(g, touch: touch, flow: flow ? step : nil) {
                case .quit: return false
                case .skip: played.append(Played(index: index, score: 0, note: "skipped", finished: false)); continue
                case .start: break
                }
                let best = defaults.integer(forKey: g.id)
                let footer = flow ? "Flow \(step + 1)/3    N   Next game    Q   Quit" : "N   End round    Q   Quit"
                let (ending, score, summary) = run(index, helper: touch ? helper : nil, best: best, footer: footer)
                switch ending {
                case .cleanupUnconfirmed: warning = true; return false
                case .cancelled:
                    if quit { return false }
                    result = "Enlarge to 58 × 23 and choose again."
                    return true
                case .unsupported:
                    unsupported = true
                    result = "Touch ID is unsupported on this Mac or build. Keyboard from here."
                    played.append(Played(index: index, score: 0, note: "Touch ID unsupported", finished: false))
                case .early:
                    result = "Touch ID session ended early."
                    played.append(Played(index: index, score: score, note: "ended early", finished: false))
                case .skipped:
                    played.append(Played(index: index, score: score, note: "skipped", finished: false))
                case .finished:
                    if score > best { defaults.set(score, forKey: g.id) }
                    played.append(Played(index: index, score: score, note: summary, finished: true))
                }
            }
            if !flow {
                if let p = played.first, p.finished { result = "\(games[p.index].short)   \(p.score) pts   \(p.note)" }
                return true
            }
            let total = played.reduce(0) { $0 + $1.score }
            let complete = played.count == 3 && played.allSatisfy(\.finished)
            let best = defaults.integer(forKey: "flow")
            if complete && total > best { defaults.set(total, forKey: "flow") }
            var lines = ["", dim+"F L O W   C O M P L E T E", ""]
            for p in played {
                let g = games[p.index]
                let name = g.short.padding(toLength: 12, withPad: " ", startingAt: 0)
                lines.append(g.color+g.number+"  "+name+reset+String(format: "%6d", p.score)+dim+"   "+p.note)
            }
            let record = complete && total > best ? cyan+"   New best Flow!" : dim+"   Best Flow \(max(best, complete ? total : 0))"
            lines += ["", gold+"Total  \(total)"+reset+record,
                      complete ? "" : dim+"A Flow sets a best only when all three games finish.",
                      "", cyan+"Press any key"]
            writeScreen(lines)
            while !quit && readKeys(0).isEmpty { usleep(30000) }
            result = "Last Flow   \(total) pts"
            return !quit
        }

        while !quit {
            var choice: [Int]?
            var flow = false
            while !quit && choice == nil {
                let compatible = unsupported ? false : check.compatible
                let touch = wantTouch && compatible == true
                let controls = compatible == nil ? dim+"T   Controls      checking this Mac…"
                    : compatible == false ? dim+"T   Controls      Keyboard (Touch ID unavailable)"
                    : cyan+"T   Controls      "+(touch ? "Touch ID (experimental)" : "Keyboard")
                writeScreen(["", cyan+"N O   T R A C K P A D"+reset+dim+"     three games · one key", "",
                             cyan+"    ·  ◉  ·"+reset+"         "+pink+"▟█████▙"+reset+"            "+gold+"┃",
                             cyan+"  ·   "+gold+"█"+cyan+"   ·"+reset+"          "+cyan+"/▲\\"+reset+"              "+cyan+"●"+gold+"┃",
                             cyan+"    ·  ·  ·"+reset+"                        "+cyan+"█████     "+pink+"██"+gold+"▀"+pink+"██",
                             "", result, "",
                             gold+"F   Flow          Orbit → Neon Dodge → Span",
                             "1   Orbit         tap as the light crosses gold",
                             "2   Neon Dodge    swipe to change lanes",
                             "3   Span          hold to grow, lift to drop",
                             controls, "Q   Quit", "",
                             dim+"Best  Flow \(defaults.integer(forKey: "flow"))  ·  Orbit \(defaults.integer(forKey: "orbit"))  ·  Dodge \(defaults.integer(forKey: "dodge"))  ·  Span \(defaults.integer(forKey: "span"))",
                             "",
                             "Rest your finger lightly. Never press the power button.",
                             dim+"Built-in sensor only. Exit requests detection and",
                             dim+"reporting off. The earlier state is unknown."])
                let keys = readKeys(0).lowercased()
                if keys.contains("q") { return }
                if keys.contains("t") && compatible == true { wantTouch.toggle() }
                if keys.contains("f") { choice = [0, 1, 2]; flow = true }
                else if keys.contains("1") { choice = [0] }
                else if keys.contains("2") { choice = [1] }
                else if keys.contains("3") { choice = [2] }
                usleep(20000)
            }
            guard let order = choice, !quit else { break }
            if !fits() { result = "Enlarge to 58 × 23 and choose again."; continue }
            if !session(order, flow: flow) { break }
        }
    }
}
