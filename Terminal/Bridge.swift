import Foundation

/// A seeded generator so tests can replay a round.
struct SplitMix: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

/// Hold to grow a bridge, lift to drop it across the gap. Positions are terminal columns.
/// The current platform always starts at column 2. The hero stands one column in from its edge.
struct Bridge {
    enum Phase: Equatable {
        case ready, growing(Double), falling(Double), walking(Double), crossed(Double), dropped(Double)
    }
    static let duration = 45.0
    /// Columns per second of hold.
    static let growth = 18.0
    static let maxLength = 28.0
    static let width = 52
    static let walkSpeed = 45.0

    var phase = Phase.ready
    var platform = 5
    var gap = 6
    var nextWidth = 6
    var length = 0.0
    var lives = 3
    var score = 0
    var crossed = 0
    var perfects = 0
    var streak = 0
    var finishedAt: Double?
    var message = "Hold Touch ID to grow the bridge"
    var rng: SplitMix

    init(seed: UInt64 = .random(in: 0 ... .max)) {
        rng = SplitMix(state: seed)
        layout(width: 5)
    }

    var over: Bool { finishedAt != nil }
    var edge: Int { 2 + platform }
    var next: Int { edge + gap }
    /// The middle column, or the two middle columns of an even platform.
    var centers: ClosedRange<Int> { next + (nextWidth - 1) / 2 ... next + nextWidth / 2 }
    var tip: Int { edge + Int(length.rounded()) - 1 }
    var lands: Bool { tip >= next && tip < next + nextWidth }

    mutating func layout(width: Int) {
        platform = width
        let hi = min(10 + crossed * 2, 22)
        nextWidth = Int.random(in: max(2, 5 - crossed / 3)...max(3, 8 - crossed / 3), using: &rng)
        gap = Int.random(in: 5...max(6, min(hi, Self.width - 2 - edge - nextWidth)), using: &rng)
        length = 0
    }

    func stick(_ t: Double) -> Double {
        if case .growing(let since) = phase { return min(Self.maxLength, (t - since) * Self.growth) }
        return length
    }
    /// Where the hero stands on the screen.
    func hero(_ t: Double) -> Int {
        switch phase {
        case .walking(let since):
            let goal = lands ? next + nextWidth - 1 : tip + 1
            return min(goal, edge - 2 + Int((t - since) * Self.walkSpeed))
        case .crossed: return next + nextWidth - 1
        case .dropped: return tip + 1
        default: return edge - 2
        }
    }

    mutating func press(_ t: Double) {
        guard !over, phase == .ready, t < Self.duration else { return }
        phase = .growing(t)
        message = "Lift to drop it"
    }
    mutating func release(_ t: Double) {
        guard !over, case .growing = phase else { return }
        length = stick(t)
        phase = .falling(t)
    }

    mutating func advance(_ t: Double) {
        guard !over else { return }
        switch phase {
        case .falling(let since) where t - since >= 0.22:
            phase = .walking(since + 0.22)
        case .walking(let since):
            let goal = lands ? next + nextWidth - 1 : tip + 1
            let arrival = since + Double(goal - (edge - 2)) / Self.walkSpeed
            guard t >= arrival else { break }
            if lands {
                let perfect = centers.contains(tip)
                streak += 1
                crossed += 1
                if perfect { perfects += 1 }
                let points = (perfect ? 200 : 100) + min(streak - 1, 5) * 25
                score += points
                message = (perfect ? "Perfect" : "Across") + "  +\(points)"
                phase = .crossed(arrival)
            } else {
                lives -= 1
                streak = 0
                message = (tip < next ? "Too short" : "Too long") + (lives > 0 ? "  ·  \(lives) left" : "")
                phase = .dropped(arrival)
                if lives == 0 { finishedAt = arrival }
            }
        case .crossed(let since) where t - since >= 0.35:
            layout(width: nextWidth)
            phase = .ready
            message = "Hold Touch ID to grow the bridge"
        case .dropped(let since) where t - since >= 0.6:
            length = 0
            phase = .ready
            message = "Try that gap again"
        default: break
        }
        if t >= Self.duration && finishedAt == nil { finishedAt = Self.duration }
    }
}
