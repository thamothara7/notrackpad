import Foundation
import Darwin

private var quit = false
private let esc = "\u{1b}["
private let cyan = esc+"1;96m", pink = esc+"1;95m", gold = esc+"1;93m"
private let dim = esc+"90m", reset = esc+"0m"
private let sky = 14
private func now() -> Double { ProcessInfo.processInfo.systemUptime }
private func writeScreen(_ lines: [String]) {
    let text = esc+"H"+lines.map { "  "+$0+reset+esc+"K" }.joined(separator: "\r\n")+esc+"J"
    FileHandle.standardOutput.write(Data(text.utf8))
}
private func fits() -> Bool {
    var size = winsize()
    return ioctl(STDOUT_FILENO, TIOCGWINSZ, &size) == 0 && size.ws_col >= 58 && size.ws_row >= 23
}
private func readKeys(_ fd: Int32) -> String {
    var p = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
    if fd != STDIN_FILENO && poll(&p, 1, 0) <= 0 { return "" }
    var bytes = [UInt8](repeating: 0, count: 256)
    let count = read(fd, &bytes, bytes.count)
    if count <= 0 {
        if count < 0 && fd == STDIN_FILENO && errno != EINTR { quit = true }
        return ""
    }
    return String(decoding: bytes.prefix(count), as: UTF8.self)
}
private func system(_ name: String) -> String {
    var size = 0
    sysctlbyname(name, nil, &size, nil, 0)
    var buf = [CChar](repeating: 0, count: max(1, size))
    sysctlbyname(name, &buf, &size, nil, 0)
    return String(cString: buf)
}

/// Asks the helper, without activating the sensor, whether this Mac matches a reviewed profile.
private final class Check {
    private let lock = NSLock()
    private var value: Bool?
    var compatible: Bool? { lock.lock(); defer { lock.unlock() }; return value }
    init(_ helper: URL?) {
        guard let helper else { value = false; return }
        Thread.detachNewThread { [self] in
            let task = Process()
            task.executableURL = helper
            task.arguments = ["--check"]
            task.standardInput = FileHandle.nullDevice
            task.standardOutput = FileHandle.nullDevice
            task.standardError = FileHandle.nullDevice
            var ok = false
            if (try? task.run()) != nil { task.waitUntilExit(); ok = task.terminationStatus == 0 }
            lock.lock(); value = ok; lock.unlock()
        }
    }
}

/// The contact helper reports `up` when the finger lifts and `tap` when it lands.
private final class Sensor {
    let process = Process()
    let input = Pipe(), output = Pipe()
    var buffer = ""
    var ready = false
    var down = false

    init(_ url: URL) throws {
        process.executableURL = url
        process.arguments = ["--play"]
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        try input.fileHandleForWriting.write(contentsOf: Data("start\n".utf8))
    }
    func update(_ bridge: inout Bridge, _ t: Double) {
        buffer += readKeys(output.fileHandleForReading.fileDescriptor)
        while let end = buffer.firstIndex(of: "\n") {
            let event = String(buffer[..<end])
            buffer.removeSubrange(...end)
            if event == "up" {
                ready = true
                if down { bridge.release(t) }
                down = false
            } else if event == "tap" && ready {
                down = true
                bridge.press(t)
            }
        }
    }
    func close() -> Int32 {
        try? input.fileHandleForWriting.close()
        process.waitUntilExit()
        return process.terminationStatus
    }
}

private func draw(_ b: Bridge, _ t: Double, _ controls: String, _ best: Int, _ held: Bool) {
    let w = Bridge.width
    var rows = Array(repeating: Array(repeating: " ", count: w), count: sky + 2)
    func put(_ x: Int, _ y: Int, _ s: String) { if x >= 0 && x < w && y >= 0 && y < rows.count { rows[y][x] = s } }
    // Distant skyline dots drift slowly.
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

    let left = Int(ceil(max(0, Bridge.duration - t)))
    var lines = [cyan+"N O   T R A C K P A D"+reset+"   "+gold+"S P A N"+reset+dim+"     hold · lift · cross",
                 "Score \(b.score)    Best \(best)    \(left)s    "+pink+String(repeating: "♥ ", count: b.lives),
                 dim+"╭"+String(repeating: "─", count: w)+"╮"]
    lines += rows.map { dim+"│"+reset+$0.joined()+dim+"│" }
    lines += [dim+"╰"+String(repeating: "─", count: w)+"╯",
              gold+b.message+reset+dim+"     \(b.crossed) crossed · \(b.perfects) perfect",
              (held ? gold : cyan)+controls,
              dim+"Q   Quit"]
    writeScreen(lines)
}

/// `span --check`: report this Mac's profile without touching the sensor.
private func report(_ helper: URL?) -> Int32 {
    print("model  \(system("hw.model"))\nbuild  \(system("kern.osversion"))")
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

@main struct Span {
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
        let defaults = UserDefaults(suiteName: "com.github.thamothara7.span")!
        var best = defaults.integer(forKey: "highScore")
        var result = "Cross as many gaps as you can in 45 seconds."
        var unsupported = false
        while !quit {
            var choice = ""
            while !quit && choice.isEmpty {
                let touch = unsupported ? false : check.compatible
                writeScreen(["", cyan+"N O   T R A C K P A D     /     03", "",
                             dim+"                              "+gold+"┃",
                             cyan+"               ●              "+gold+"┃",
                             cyan+"          ██████            "+pink+"████"+gold+"▀"+pink+"██",
                             cyan+"          ▓▓▓▓▓▓            "+pink+"▓▓▓▓▓▓▓", "",
                             result, "Best  \(best)", "",
                             touch == true ? cyan+"T   Touch ID   ·   Experimental"
                                 : touch == nil ? dim+"T   Checking this Mac…"
                                 : dim+"T   Touch ID unavailable on this Mac",
                             "K   Keyboard   ·   Space to grow, Space to drop", "Q   Quit", "",
                             "Hold the Touch ID key. The bridge grows while you hold.",
                             "Lift to drop it. Land on the far platform. Gold = perfect.",
                             "Rest your finger lightly. Never press the power button.",
                             dim+"Built-in sensor only. Exit requests detection and",
                             dim+"reporting off. The earlier state is unknown."])
                let keys = readKeys(0).lowercased()
                if keys.contains("q") { return }
                if keys.contains("k") { choice = "k" }
                else if touch == true && keys.contains("t") { choice = "t" }
                usleep(20000)
            }
            if quit { break }
            if !fits() { result = "Enlarge to 58 × 23 and choose again."; continue }
            var bridge = Bridge()
            var sensor: Sensor?
            if choice == "t" {
                writeScreen(["", cyan+"Starting Touch ID…", "Keep your finger off the sensor until the round begins.", "", "Q   Quit"])
                do { sensor = try Sensor(helper!) }
                catch { result = "Cannot start the helper. Try K."; continue }
            }
            let setup = now()
            var start: Double?
            while !quit && fits() {
                let keys = readKeys(0)
                if keys.lowercased().contains("q") { quit = true; break }
                if sensor?.process.isRunning == false { break }
                guard let began = start else {
                    // The first `up` means the sensor is live and the finger is off.
                    sensor?.update(&bridge, 0)
                    if sensor == nil || sensor?.ready == true { start = now() }
                    if now() - setup > 8 { break }
                    usleep(15000)
                    continue
                }
                let t = now() - began
                if let sensor { sensor.update(&bridge, t) }
                else if keys.contains(" ") {
                    if case .growing = bridge.phase { bridge.release(t) } else { bridge.press(t) }
                }
                bridge.advance(t)
                if bridge.over { draw(bridge, t, "", best, false); usleep(900_000); break }
                let held: Bool
                if case .growing = bridge.phase { held = true } else { held = false }
                let hint = sensor == nil ? (held ? "Space   Drop the bridge" : "Space   Start growing")
                    : (held ? "Lift your finger to drop" : bridge.phase == .ready ? "Hold Touch ID to grow" : "Wait…")
                draw(bridge, t, hint, best, held)
                usleep(16000)
            }
            if let sensor {
                writeScreen(["", "Closing Touch ID session…"])
                let code = sensor.close()
                if code == 3 { unsupported = true; result = "This Mac or build is unsupported. Try K."; continue }
                if code != 0 && code != 4 { warning = true; return }
                if code == 4 || !bridge.over { result = "Touch ID session ended early. Try again or press K."; continue }
            }
            if bridge.over {
                best = max(best, bridge.score)
                defaults.set(best, forKey: "highScore")
                result = (bridge.lives > 0 ? "Time!" : "Out of lives") + "   \(bridge.score) pts   \(bridge.crossed) crossed   \(bridge.perfects) perfect"
            } else { result = "Round cancelled." }
        }
    }
}
