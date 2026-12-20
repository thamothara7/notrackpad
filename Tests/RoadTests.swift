@main struct RoadTests {
    static func main() {
        var road = Road()
        precondition(road.gates.count == 19 && road.gates.last!.arrival < 45)
        road.move(-1)
        road.move(-1)
        precondition(road.lane == 0)
        road.move(1)
        road.advance(3.49)
        precondition(road.lives == 3)
        road.advance(3.5)
        precondition(road.lives == 2 && road.streak == 0)
        while !road.over {
            let gate = road.gates.first!
            road.lane = (gate.lane + 1) % 3
            road.advance(gate.arrival)
        }
        precondition(road.cleared == 18 && road.score == 3300)
        road = Road()
        for _ in 1...3 {
            road.lane = road.gates.first!.lane
            road.advance(road.gates.first!.arrival)
        }
        precondition(road.over && road.lives == 0 && road.score == 0)
        print("Road tests passed")
    }
}
