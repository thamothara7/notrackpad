import Foundation

@main struct Scoring {
    static func main() {
        var game = Orbit()
        precondition(Orbit.distance(0.99, 0.01) < 0.021)
        game.tap(-1)
        game.tap(40)
        precondition(game.misses == 0)
        game.tap(0)
        precondition(game.misses == 1)
        let first = game.period * game.target
        game.tap(first)
        precondition(game.score == 150 && game.hits == 1)
        precondition(abs(game.position(first) - 0.32) < 1e-8)
        game.tap(first + 0.1)
        precondition(game.misses == 1 && game.streak == 1)
        game.tap(first + game.period * 0.52)
        precondition(game.score == 260 && game.streak == 2)
        game.tap(first + 0.52 * 3.69 + 0.4)
        precondition(game.bestStreak == 2 && game.streak == 0)
        game.tap(40.01)
        precondition(game.misses == 2)
        print("Scoring passed")
    }
}
