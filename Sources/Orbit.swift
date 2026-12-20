import Foundation

/// A turn is measured in revolutions, starting at twelve o'clock.
struct Orbit {
    static let duration = 40.0
    var score = 0
    var streak = 0
    var bestStreak = 0
    var hits = 0
    var misses = 0
    var target = 0.32
    var anchor = 0.0
    var anchorTime = 0.0
    var lastTap = -1.0
    var message = "Find the gold arc"

    var period: Double { max(2.1, 3.8 - Double(hits) * 0.11) }
    var radius: Double { max(0.065, 0.105 - Double(hits) * 0.003) }
    func position(_ t: Double) -> Double {
        let turns = anchor + (t - anchorTime) / period
        return turns - floor(turns)
    }
    static func distance(_ a: Double, _ b: Double) -> Double {
        let d = abs(a - b)
        return min(d, 1 - d)
    }
    mutating func tap(_ t: Double) {
        guard t >= 0, t < Self.duration, t - lastTap >= 0.18 else { return }
        lastTap = t
        let p = position(t)
        let d = Self.distance(p, target)
        guard d <= radius else {
            misses += 1
            streak = 0
            message = "Miss · Try the next pass"
            return
        }
        anchor = p
        anchorTime = t
        hits += 1
        streak += 1
        bestStreak = max(bestStreak, streak)
        let perfect = d < radius / 3
        let points = (perfect ? 150 : 100) + min(streak - 1, 5) * 10
        score += points
        message = (perfect ? "Perfect" : "Hit") + "  +\(points)"
        let offsets = [0.47, 0.63, 0.40, 0.55, 0.68, 0.44, 0.59]
        target = (p + offsets[(hits - 1) % offsets.count]).truncatingRemainder(dividingBy: 1)
    }
}
