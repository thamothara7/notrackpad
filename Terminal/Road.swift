struct Road {
    struct Gate {
        let lane: Int
        let arrival: Double
        let approach: Double
    }
    var lane = 1
    var lives = 3
    var score = 0
    var streak = 0
    var cleared = 0
    var gates: [Gate] = []
    var feedback = "Stay clear of the pink blocks"
    var flash = -10.0
    var crashed = false
    var over: Bool { lives == 0 || gates.isEmpty }

    init() {
        var t = 3.5
        var last = 1
        for i in 0..<19 {
            let next = i == 0 ? 1 : (last + Int.random(in: 1...2)) % 3
            gates.append(Gate(lane: next, arrival: t, approach: 3.4 - Double(i)*0.07))
            last = next
            t += 2.35 - 0.047 * Double(i)
        }
    }
    mutating func move(_ step: Int) {
        if !over { lane = max(0, min(2, lane + step)) }
    }
    mutating func advance(_ seconds: Double) {
        while !over, let gate = gates.first, gate.arrival <= seconds {
            gates.removeFirst()
            flash = gate.arrival
            crashed = lane == gate.lane
            if crashed {
                lives -= 1
                streak = 0
                feedback = "Impact!  -1 shield"
            } else {
                streak += 1
                cleared += 1
                let bonus = 100 + min(5, streak-1)*20
                score += bonus
                feedback = "Clear  +\(bonus)    Streak ×\(streak)"
            }
        }
    }
}
