import SwiftUI
import AppKit

@MainActor final class Game: NSObject, ObservableObject, NSApplicationDelegate {
    enum Phase { case menu, preparing, playing, stopping, results }
    @Published var phase: Phase = .menu
    @Published var round = Orbit()
    @Published var touch = false
    @Published var lifted = false
    @Published var note = ""
    @Published var warning = false
    @Published var record = UserDefaults.standard.integer(forKey: "best")
    private var process: Process?
    private var input: FileHandle?
    private var clock: Task<Void, Never>?
    private var startTime = 0.0
    private var pendingQuit = false
    private var completed = false
    private let helper = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/contact")
    var available: Bool { FileManager.default.isExecutableFile(atPath: helper.path) }
    var elapsed: Double { ProcessInfo.processInfo.systemUptime - startTime }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard process != nil else { return .terminateNow }
        pendingQuit = true
        stop()
        return .terminateLater
    }

    func start(touch: Bool) {
        guard phase == .menu || phase == .results, process == nil, !warning else { return }
        self.touch = touch
        completed = false
        lifted = false
        round = Orbit()
        note = ""
        if !touch { begin(); return }
        phase = .preparing
        let task = Process(), output = Pipe(), commands = Pipe()
        task.executableURL = helper
        task.arguments = ["--play"]
        task.standardInput = commands
        task.standardOutput = output
        task.standardError = FileHandle.nullDevice
        do { try task.run() } catch {
            note = "Helper unavailable. Try Space practice."
            phase = .menu
            return
        }
        process = task
        input = commands.fileHandleForWriting
        do { try input?.write(contentsOf: Data("start\n".utf8)) }
        catch { note = "Could not start Touch ID."; stop() }
        DispatchQueue.global(qos: .userInitiated).async {
            var buffer = Data()
            while true {
                let bytes = output.fileHandleForReading.availableData
                if bytes.isEmpty { break }
                buffer.append(bytes)
                while let i = buffer.firstIndex(of: 10) {
                    let line = String(decoding: buffer[..<i], as: UTF8.self)
                    buffer.removeSubrange(...i)
                    DispatchQueue.main.async { self.event(line) }
                }
            }
            task.waitUntilExit()
            DispatchQueue.main.async { self.finished(task.terminationStatus) }
        }
    }
    private func event(_ line: String) {
        guard phase == .preparing || phase == .playing else { return }
        if line == "up" {
            lifted = true
            if phase == .preparing { begin() }
        } else if line == "tap" && lifted && phase == .playing {
            lifted = false
            round.tap(elapsed)
        }
    }
    private func begin() {
        phase = .playing
        startTime = ProcessInfo.processInfo.systemUptime
        clock = Task {
            try? await Task.sleep(nanoseconds: UInt64(Orbit.duration * 1e9))
            if !Task.isCancelled { completed = true; stop() }
        }
    }
    func practiceTap() {
        if phase == .playing && !touch { round.tap(elapsed) }
    }
    func stop() {
        guard phase == .playing || phase == .preparing else { return }
        clock?.cancel()
        if process != nil {
            phase = .stopping
            try? input?.close()
            input = nil
        } else { finished(0) }
    }
    private func finished(_ status: Int32) {
        clock?.cancel()
        process = nil
        input = nil
        if status == 3 {
            note = "This Mac or build is unsupported. Try Space practice."
        } else if status == 5 || status < 0 || status > 5 {
            warning = true
            note = "Touch ID cleanup unconfirmed. Restart your Mac before retrying."
        } else if status != 0 || (touch && phase != .stopping) {
            note = "Touch ID session ended early. Try Space practice."
        }
        phase = completed && status == 0 ? .results : .menu
        if phase == .results && round.score > record {
            record = round.score
            UserDefaults.standard.set(record, forKey:"best")
        }
        if pendingQuit { NSApp.reply(toApplicationShouldTerminate: true) }
    }
}

private let sea = Color(red:0.27,green:0.97,blue:0.82)
private let gold = Color(red:1,green:0.77,blue:0.29)

struct Dial: View {
    let round: Orbit
    let time: Double
    let playing: Bool
    var body: some View {
        ZStack {
            Circle().stroke(.white.opacity(0.08), lineWidth: 1).padding(6)
            ForEach(0..<60, id: \.self) { tick in
                Capsule().fill(.white.opacity(tick % 5 == 0 ? 0.55 : 0.18))
                    .frame(width:2, height:tick % 5 == 0 ? 10 : 4)
                    .offset(y:-148).rotationEffect(.degrees(Double(tick)*6))
            }
            Circle().stroke(.white.opacity(0.10),lineWidth:17).padding(35)
            Circle().trim(from:0,to:2*round.radius)
                .stroke(gold,style:StrokeStyle(lineWidth:17,lineCap:.butt))
                .rotationEffect(.degrees((round.target-round.radius)*360-90)).padding(35)
                .shadow(color:gold.opacity(0.45),radius:10)
            ForEach(0..<12, id: \.self) { n in
                Circle().fill(sea.opacity(0.45 - Double(n)*0.035))
                    .frame(width:9,height:9).offset(y:-135)
                    .rotationEffect(.degrees(round.position(time)*360-Double(n)*2))
            }
            Circle().fill(sea).frame(width:22,height:22)
                .overlay(Circle().stroke(.white,lineWidth:2))
                .shadow(color:sea,radius:10).offset(y:-135)
                .rotationEffect(.degrees(round.position(time)*360))
            VStack(spacing:4) {
                Text(playing ? "SCORE" : "ORBIT").font(.caption.bold()).tracking(4).foregroundStyle(sea)
                Text(playing ? String(round.score) : "40s")
                    .font(.system(size:52,weight:.bold,design:.rounded)).monospacedDigit()
                Text(playing ? "× \(round.streak)  streak" : "Timing challenge")
                    .font(.callout).foregroundStyle(.secondary)
            }
        }.frame(width:340,height:340)
    }
}

struct Board: View {
    @ObservedObject var game: Game
    var body: some View {
        VStack(spacing:14) {
            HStack {
                Image(systemName:"touchid").foregroundStyle(sea)
                Text("NO TRACKPAD").fontWeight(.heavy).tracking(2)
                Spacer()
                Image(systemName:"trophy.fill").foregroundStyle(gold)
                Text("Best  \(game.record)").monospacedDigit()
            }.font(.headline)
            TimelineView(.animation(minimumInterval:1.0/60, paused:game.phase == .results)) { _ in
                let live = game.phase == .playing
                let t = live ? game.elapsed : ProcessInfo.processInfo.systemUptime
                VStack(spacing:12) {
                    if game.phase == .results {
                        VStack(spacing:14) {
                            Image(systemName:"sparkles").font(.system(size:46)).foregroundStyle(gold)
                            Text("Round complete").font(.title2.bold())
                            Text("\(game.round.score)").font(.system(size:76,weight:.heavy,design:.rounded)).foregroundStyle(sea)
                            Text("\(game.round.hits) hits   ·   \(game.round.misses) misses   ·   Best streak \(game.round.bestStreak)")
                        }.frame(height:340)
                    } else {
                        Dial(round:live ? game.round : Orbit(), time:t, playing:live)
                    }
                    if live {
                        ProgressView(value:max(0,1-t/Orbit.duration)).tint(sea)
                        Text("\(Int(ceil(max(0,Orbit.duration-t))))s   ·   " + game.round.message)
                            .font(.headline.monospacedDigit()).foregroundStyle(gold)
                    }
                }
            }
            if game.phase == .playing {
                Text(game.touch ? (game.lifted ? "Tap Touch ID inside gold" : "Lift your finger") : "Press Space inside gold")
                    .font(.title3.bold())
                if !game.touch {
                    Button("Space  ·  Tap") { game.practiceTap() }.keyboardShortcut(.space, modifiers: [])
                }
                Button("End round") { game.stop() }.keyboardShortcut(.cancelAction)
            } else if game.phase == .preparing || game.phase == .stopping {
                ProgressView().controlSize(.small)
                Text(game.phase == .preparing ? "Checking Mac · Keep your finger off Touch ID" : "Closing Touch ID session…")
                if game.phase == .preparing { Button("Cancel") { game.stop() }.keyboardShortcut(.cancelAction) }
            } else {
                Text("Tap as the light enters the gold arc.").font(.title3.bold())
                Text("Aim for the center. Chain hits for bonus points.").foregroundStyle(.secondary)
                HStack(spacing:12) {
                    Button("Play with Touch ID") { game.start(touch:true) }
                        .buttonStyle(.borderedProminent).tint(sea).foregroundStyle(.black)
                        .disabled(!game.available || game.warning)
                    Button("Space practice") { game.start(touch:false) }
                }.controlSize(.large)
                if !game.note.isEmpty { Text(game.note).foregroundStyle(.orange).font(.callout) }
                Text("Experimental built-in sensor. Rest a finger lightly and lift. Never press.\nExit requests detection and reporting off. Previous state is unknown.")
                    .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            Spacer(minLength:0)
        }.padding(26).frame(width:520,height:630)
            .background(RadialGradient(colors:[Color(red:0.08,green:0.16,blue:0.21),Color(red:0.035,green:0.05,blue:0.09)],center:.center,startRadius:0,endRadius:330))
            .preferredColorScheme(.dark)
            .onDisappear { game.stop() }
            .onReceive(NotificationCenter.default.publisher(for:NSApplication.didResignActiveNotification)) { _ in game.stop() }
            .onReceive(NSWorkspace.shared.notificationCenter.publisher(for:NSWorkspace.willSleepNotification)) { _ in game.stop() }
    }
}

@main struct NoTrackpad: App {
    @NSApplicationDelegateAdaptor(Game.self) var game
    var body: some Scene {
        Window("NoTrackpad · Orbit",id:"game") { Board(game:game) }.windowResizability(.contentSize)
    }
}
