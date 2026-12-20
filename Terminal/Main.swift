import Foundation
import Darwin

private var quit = false
private let esc = "\u{1b}["
private let cyan = esc+"1;96m", pink = esc+"1;95m", gold = esc+"1;93m"
private let dim = esc+"90m", reset = esc+"0m"
private func now() -> Double { ProcessInfo.processInfo.systemUptime }
private func writeScreen(_ lines:[String]) {
    let text = esc+"H"+lines.map { "  "+$0+reset+esc+"K" }.joined(separator:"\r\n")+esc+"J"
    FileHandle.standardOutput.write(Data(text.utf8))
}

private func fits() -> Bool {
    var size = winsize()
    return ioctl(STDOUT_FILENO, TIOCGWINSZ, &size) == 0 && size.ws_col >= 54 && size.ws_row >= 23
}

private func readKeys(_ fd:Int32) -> String {
    var p = pollfd(fd:fd,events:Int16(POLLIN),revents:0)
    if fd != STDIN_FILENO && poll(&p,1,0) <= 0 { return "" }
    var bytes = [UInt8](repeating:0,count:256)
    let count = read(fd,&bytes,bytes.count)
    if count <= 0 {
        if count < 0 && fd == STDIN_FILENO && errno != EINTR { quit = true }
        return ""
    }
    return String(decoding:bytes.prefix(count),as:UTF8.self)
}

private final class Sensor {
    let process = Process()
    let input = Pipe(), output = Pipe()
    var buffer = ""
    var started = false
    var feedback = "Lift and wait"
    var ready = false

    init(_ url: URL) throws {
        process.executableURL = url
        process.arguments = ["--swipes"]
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        try input.fileHandleForWriting.write(contentsOf:Data("start\n".utf8))
    }
    func update(_ road: inout Road) {
        buffer += readKeys(output.fileHandleForReading.fileDescriptor)
        while let end = buffer.firstIndex(of:"\n") {
            let event = String(buffer[..<end])
            buffer.removeSubrange(...end)
            switch event {
            case "ready":
                ready = true
                started = true
                feedback = "READY   Swipe across Touch ID"
            case "left","right":
                if ready { road.move(event == "left" ? -1 : 1) }
                ready = false
                feedback = "Lift and wait for READY"
            case "retry":
                feedback = ready ? "Try edge to edge, then lift" : "Lift and wait for READY"
            default: break
            }
        }
    }
    func close() -> Int32 {
        try? input.fileHandleForWriting.close()
        process.waitUntilExit()
        return process.terminationStatus
    }
}

private func draw(_ road:Road, _ t:Double, _ controls:String, _ best:Int) {
    let barrier = dim+"│"+reset
    var lines = [cyan+"N O   T R A C K P A D"+reset+"       "+pink+"NEON DODGE",
                 "Score \(road.score)     Best \(best)     "+gold+String(repeating:"◆ ", count:road.lives),
                 dim+"╭─────────────┬─────────────┬─────────────╮"]
    var blocks = [Int:Int]()
    for g in road.gates {
        let remaining = g.arrival - t
        if remaining > g.approach { break }
        blocks[g.lane] = Int((1-remaining/g.approach)*13)
    }
    let impact = t-road.flash < 0.35 && road.crashed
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
                line += (y+Int(t*7)+x)%4 == 0 ? dim+"      ·      "+reset : "             "
            }
            line += barrier
        }
        lines.append(line)
    }
    lines += [dim+"╰─────────────┴─────────────┴─────────────╯",
              (impact ? pink : gold)+road.feedback, cyan+controls, dim+"Q   Quit     ·     \(19-road.gates.count)/19 gates"]
    writeScreen(lines)
}

@main struct NeonDodge {
    static func main() {
        guard isatty(0)==1, isatty(1)==1, fits() else {
            print("Open a Terminal window at least 54 columns × 23 rows.")
            exit(1)
        }
        let helper = URL(fileURLWithPath:CommandLine.arguments[0]).resolvingSymlinksInPath()
            .deletingLastPathComponent().appendingPathComponent("contact")
        let available = FileManager.default.isExecutableFile(atPath:helper.path)
        var original = termios()
        guard tcgetattr(0,&original)==0 else { exit(1) }
        var mode = original
        withUnsafeMutableBytes(of: &mode.c_cc) {
            $0[Int(VMIN)] = 0
            $0[Int(VTIME)] = 0
        }
        mode.c_lflag &= ~tcflag_t(ICANON|ECHO)
        for sig in [SIGINT,SIGHUP,SIGTERM,SIGTSTP] { signal(sig) { _ in quit = true } }
        signal(SIGPIPE,SIG_IGN)
        guard tcsetattr(0,TCSANOW,&mode)==0 else { exit(1) }
        print(esc+"?1049h"+esc+"?25l",terminator:"")
        fflush(stdout)
        var warning = false
        defer {
            tcsetattr(0,TCSAFLUSH,&original)
            print(reset+esc+"?25h"+esc+"?1049l",terminator:"")
            if warning { print("Touch ID cleanup unconfirmed. Restart before retrying.") }
        }
        let defaults = UserDefaults(suiteName:"com.github.thamothara7.neondodge")!
        var best = defaults.integer(forKey:"highScore")
        var result = "Dodge 19 gates with three shields."
        while !quit {
            writeScreen(["",cyan+"N O   T R A C K P A D     /     02","",
                         pink+"      ▟█████▙              ▟█████▙",
                         cyan+"                  /▲\\","",gold+"          N E O N   D O D G E","",
                         result,"Best  \(best)","",
                         available ? cyan+"T   Touch ID   ·   Experimental" : dim+"Touch ID helper absent",
                         "K   Keyboard   ·   A / D or arrows", "Q   Quit","",
                         "Swipe left or right in under half a second.",
                         "Lift fully. Wait for READY. Never press.",
                         dim+"Built-in sensor only. Exit requests detection",
                         dim+"and reporting off. Prior state unknown."])
            var choice = ""
            while !quit && choice.isEmpty {
                let keys = readKeys(0).lowercased()
                if keys.contains("q") { return }
                if keys.contains("k") { choice="k" }
                else if available && keys.contains("t") { choice="t" }
                usleep(20000)
            }
            if quit { break }
            if !fits() { result="Enlarge to 54 × 23 and choose again."; continue }
            var road = Road()
            var sensor: Sensor?
            if choice=="t" {
                writeScreen(["",cyan+"Checking Touch ID…", "Keep your finger off the sensor.","Q   Quit"])
                do { sensor = try Sensor(helper) }
                catch { result="Cannot start helper. Try K."; continue }
            }
            let setup = now()
            var start: Double?
            var keyBuffer = ""
            while !quit && !road.over && fits() {
                let keys = readKeys(0)
                if keys.lowercased().contains("q") { quit=true; break }
                if sensor?.process.isRunning == false { break }
                if start == nil {
                    sensor?.update(&road)
                    if sensor == nil || sensor?.started == true { start=now() }
                    if now()-setup > 12 { break }
                    usleep(15000)
                    continue
                }
                let t = now()-start!
                road.advance(t)
                if let sensor { sensor.update(&road) }
                else {
                    for byte in keys.utf8 {
                        if byte==27 { keyBuffer=esc.prefix(1).description; continue }
                        if byte==91 && keyBuffer=="\u{1b}" { keyBuffer=esc; continue }
                        if keyBuffer==esc {
                            if byte==68 { road.move(-1) }
                            if byte==67 { road.move(1) }
                        } else if byte==97 || byte==65 { road.move(-1) }
                        else if byte==100 || byte==68 { road.move(1) }
                        keyBuffer=""
                    }
                }
                draw(road,t,sensor?.feedback ?? "← / →   Change lanes",best)
                usleep(33000)
            }
            if let sensor {
                writeScreen(["Closing Touch ID session…"])
                let code = sensor.close()
                if code == 3 { result="Unsupported Mac or build. Try K."; continue }
                if code != 0 && code != 4 { warning=true; return }
                if code == 4 || !road.over { result="Session ended early. Try K."; continue }
            }
            if road.over {
                best = max(best,road.score)
                defaults.set(best,forKey:"highScore")
                result = (road.lives>0 ? "Finish!" : "Game over") + "   \(road.score) pts   \(road.cleared) cleared"
            } else { result = "Round cancelled." }
        }
    }
}
