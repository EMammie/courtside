import Testing
@testable import CourtsideEngine

@Suite("GameScript generation")
struct GameScriptTests {

    @Test("Same seed produces the identical game")
    func deterministic() {
        let a = GameScript.generate(matchup: .demo, seed: 42)
        let b = GameScript.generate(matchup: .demo, seed: 42)
        #expect(a == b)
    }

    @Test("Different seeds produce different games")
    func seedsDiffer() {
        let a = GameScript.generate(matchup: .demo, seed: 1)
        let b = GameScript.generate(matchup: .demo, seed: 2)
        #expect(a != b)
    }

    @Test("A game spans four quarters")
    func fourQuarters() {
        let events = GameScript.generate(matchup: .demo, seed: 7).map(\.event)
        for quarter in 1...3 {
            #expect(events.contains(.quarterEnd(quarter: quarter)))
        }
        let quarters = Set(events.compactMap { event -> Int? in
            if case let .clock(quarter, _) = event { return quarter }
            return nil
        })
        #expect(quarters == [1, 2, 3, 4])
    }

    @Test("Every game ends with a buzzer-beater, then the final horn")
    func endsAtTheBuzzer() {
        let events = GameScript.generate(matchup: .demo, seed: 99).map(\.event)
        #expect(events.last == .final)
        guard case .buzzerBeater = events[events.count - 2] else {
            Issue.record("Expected a buzzer-beater before the final horn")
            return
        }
    }

    @Test("The trailing team's star hits the buzzer-beater that decides the game",
          arguments: [UInt64](1...20))
    func buzzerBeaterDecides(seed: UInt64) {
        let script = GameScript.generate(matchup: .demo, seed: seed).map(\.event)
        guard case let .buzzerBeater(heroTeamID, shooterID, _) = script[script.count - 2] else {
            Issue.record("No buzzer-beater found for seed \(seed)")
            return
        }

        let heroTeam = heroTeamID == Matchup.demo.home.id ? Matchup.demo.home : Matchup.demo.away
        #expect(shooterID == heroTeam.star.id, "The game-winner belongs to the star")

        var before = GameState(matchup: .demo)
        for event in script.dropLast(2) { before.apply(event) }
        let heroBefore = heroTeamID == Matchup.demo.home.id ? before.home : before.away
        let otherBefore = heroTeamID == Matchup.demo.home.id ? before.away : before.home
        #expect(heroBefore.score <= otherBefore.score, "Hero's team must not lead before the shot")

        var after = before
        for event in script.suffix(2) { after.apply(event) }
        let heroAfter = heroTeamID == Matchup.demo.home.id ? after.home : after.away
        let otherAfter = heroTeamID == Matchup.demo.home.id ? after.away : after.home
        #expect(heroAfter.score > otherAfter.score, "Hero's team must win at the horn")
        #expect(after.phase == .finished)
    }

    @Test("Clock only moves forward within each quarter")
    func clockMonotonic() {
        let events = GameScript.generate(matchup: .demo, seed: 3).map(\.event)
        var lastByQuarter: [Int: Int] = [:]
        for event in events {
            if case let .clock(quarter, seconds) = event {
                if let last = lastByQuarter[quarter] {
                    #expect(seconds <= last, "Clock went backwards in Q\(quarter)")
                }
                lastByQuarter[quarter] = seconds
            }
        }
    }
}
