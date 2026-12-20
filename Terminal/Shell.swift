import Foundation
import Darwin

var quit = false
let esc = "\u{1b}["
let cyan = esc+"1;96m", pink = esc+"1;95m", gold = esc+"1;93m"
let dim = esc+"90m", reset = esc+"0m"
func now() -> Double { ProcessInfo.processInfo.systemUptime }
func writeScreen(_ lines: [String]) {
    let text = esc+"H"+lines.map { "  "+$0+reset+esc+"K" }.joined(separator: "\r\n")+esc+"J"
    FileHandle.standardOutput.write(Data(text.utf8))
}
func fits() -> Bool {
    var size = winsize()
    return ioctl(STDOUT_FILENO, TIOCGWINSZ, &size) == 0 && size.ws_col >= 58 && size.ws_row >= 23
}
func readKeys(_ fd: Int32) -> String {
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
func sysctlString(_ name: String) -> String {
    var size = 0
    sysctlbyname(name, nil, &size, nil, 0)
    var buf = [CChar](repeating: 0, count: max(1, size))
    sysctlbyname(name, &buf, &size, nil, 0)
    return String(cString: buf)
}

/// Asks the helper, without activating the sensor, whether this Mac matches a reviewed profile.
final class Check {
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

/// One bounded contact helper session. Each line on its output is one event.
final class Helper {
    let process = Process()
    let input = Pipe(), output = Pipe()
    private var buffer = ""

    init(_ url: URL, mode: String) throws {
        process.executableURL = url
        process.arguments = [mode]
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        try input.fileHandleForWriting.write(contentsOf: Data("start\n".utf8))
    }
    func events() -> [String] {
        buffer += readKeys(output.fileHandleForReading.fileDescriptor)
        var lines: [String] = []
        while let end = buffer.firstIndex(of: "\n") {
            lines.append(String(buffer[..<end]))
            buffer.removeSubrange(...end)
        }
        return lines
    }
    /// Closing stdin asks the helper to request detection and reporting off, then exit.
    func close() -> Int32 {
        try? input.fileHandleForWriting.close()
        process.waitUntilExit()
        return process.terminationStatus
    }
}

/// A game played for one bounded round, by keyboard or by Touch ID.
protocol Scene {
    /// The helper mode this game needs.
    static var mode: String { get }
    var over: Bool { get }
    var score: Int { get }
    var summary: String { get }
    /// Feeds helper events before the round. True once the sensor is live and the finger is off.
    mutating func ready(_ event: String) -> Bool
    mutating func touch(_ event: String, _ t: Double)
    mutating func key(_ keys: String, _ t: Double)
    mutating func advance(_ t: Double)
    func draw(_ t: Double, touch: Bool, best: Int, footer: String)
}

enum Ending: Equatable { case finished, skipped, cancelled, early, unsupported, cleanupUnconfirmed }

/// Runs one round. N ends it early (skip), Q or Ctrl-C quits.
func play<S: Scene>(_ scene: inout S, helper: URL?, best: Int, footer: String) -> Ending {
    var sensor: Helper?
    if let helper {
        writeScreen(["", cyan+"Starting Touch ID…", "Keep your finger off the sensor.", "", dim+"Q   Quit"])
        do { sensor = try Helper(helper, mode: S.mode) } catch { return .early }
    }
    var ending = Ending.finished
    let setup = now()
    var start: Double?
    while !quit {
        guard fits() else { ending = .cancelled; break }
        let keys = readKeys(0)
        let lower = keys.lowercased()
        if lower.contains("q") { quit = true; break }
        if lower.contains("n") { ending = .skipped; break }
        if sensor?.process.isRunning == false { ending = .early; break }
        guard let began = start else {
            if let sensor {
                for event in sensor.events() {
                    if start == nil { if scene.ready(event) { start = now() } }
                    else { scene.touch(event, 0) }
                }
                if now() - setup > 10 { ending = .early; break }
            } else { start = now() }
            usleep(15000)
            continue
        }
        let t = now() - began
        if let sensor { for event in sensor.events() { scene.touch(event, t) } }
        else { scene.key(keys, t) }
        scene.advance(t)
        scene.draw(t, touch: sensor != nil, best: best, footer: footer)
        if scene.over { usleep(900_000); break }
        usleep(16000)
    }
    if quit { ending = .cancelled }
    if let sensor {
        writeScreen(["", "Closing Touch ID session…"])
        let code = sensor.close()
        if code == 3 { return .unsupported }
        if code != 0 && code != 4 { return .cleanupUnconfirmed }
        if code == 4 && ending == .finished { return .early }
    }
    return ending
}
