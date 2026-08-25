import Testing
@testable import CourtsideEngine

@Suite("GameState reducer")
struct GameStateTests {
    let matchup = Matchup.demo
    var state: GameState

    init() {
        state = GameState(matchup: matchup)
        state.apply(.tipOff)
    }

    @Test("Tip-off starts the game")
    func tipOff() {
        #expect(state.phase == .live)
        #expect(state.plays.first?.text == "Tip-off")
    }

    @Test("A basket updates team score, player points, and assist credit")
    mutating func basketScores() {
        let shooter = matchup.home.star
        let assister = matchup.home.players[1]
        state.apply(.basket(teamID: matchup.home.id, playerID: shooter.id, points: 3,
                            assistedBy: assister.id))

        #expect(state.home.score == 3)
        #expect(state.away.score == 0)
        #expect(state.home.stats[shooter.id]?.points == 3)
        #expect(state.home.stats[assister.id]?.assists == 1)
    }

    @Test("Rebounds and turnovers land in stats and the ticker, newest first")
    mutating func nonScoringPlays() {
        let rebounder = matchup.away.players[2]
        state.apply(.rebound(teamID: matchup.away.id, playerID: rebounder.id))
        state.apply(.turnover(teamID: matchup.home.id, playerID: matchup.home.star.id))

        #expect(state.away.stats[rebounder.id]?.rebounds == 1)
        #expect(state.plays[0].text.contains("Turnover"))
        #expect(state.plays[1].text.contains("rebound"))
    }

    @Test("Quarter end advances the quarter and resets the clock")
    mutating func quarterAdvances() {
        state.apply(.clock(quarter: 1, secondsRemaining: 12))
        state.apply(.quarterEnd(quarter: 1))

        #expect(state.quarter == 2)
        #expect(state.secondsRemaining == GameState.quarterLengthSeconds)
    }

    @Test("Final quarter end does not roll into a fifth quarter")
    mutating func noFifthQuarter() {
        state.apply(.clock(quarter: 4, secondsRemaining: 0))
        state.apply(.quarterEnd(quarter: 4))

        #expect(state.quarter == 4)
    }

    @Test("Final whistle finishes the game")
    mutating func finalFinishes() {
        state.apply(.final)
        #expect(state.phase == .finished)
    }

    @Test("Momentum tracks score differential and stays bounded")
    mutating func momentumBounded() {
        for _ in 0..<50 {
            state.apply(.basket(teamID: matchup.home.id, playerID: matchup.home.star.id,
                                points: 2, assistedBy: nil))
        }
        #expect(state.momentum.count <= 32)
        #expect(state.momentum.last == state.home.score - state.away.score)
    }

    @Test("Crunch time is the final minute of the final quarter")
    mutating func crunchTimeWindow() {
        #expect(!state.isCrunchTime)

        state.apply(.clock(quarter: GameState.finalQuarter, secondsRemaining: 61))
        #expect(!state.isCrunchTime)

        state.apply(.clock(quarter: GameState.finalQuarter, secondsRemaining: 60))
        #expect(state.isCrunchTime)

        state.apply(.final)
        #expect(!state.isCrunchTime)
    }

    @Test("Crunch time requires a live game")
    func crunchTimeRequiresLive() {
        var pregame = GameState(matchup: matchup)
        pregame.apply(.clock(quarter: GameState.finalQuarter, secondsRemaining: 30))
        #expect(!pregame.isCrunchTime)
    }

    @Test("The buzzer-beater play is the game winner, even after later plays")
    mutating func gameWinnerRecorded() {
        #expect(state.gameWinner == nil)
        state.apply(.basket(teamID: matchup.away.id, playerID: matchup.away.star.id,
                            points: 2, assistedBy: nil))
        #expect(state.gameWinner == nil)

        state.apply(.buzzerBeater(teamID: matchup.home.id,
                                  playerID: matchup.home.star.id, points: 3))
        state.apply(.final)

        #expect(state.gameWinner?.text.contains("BUZZER") == true)
        #expect(state.gameWinner?.scoreDelta == 3)
        #expect(state.plays.first?.text == "Final")
        #expect(state.home.score == 3)
    }

    @Test("Clock formatting zero-pads seconds")
    func clockFormat() {
        #expect(GameState.format(seconds: 720) == "12:00")
        #expect(GameState.format(seconds: 65) == "1:05")
        #expect(GameState.format(seconds: 4) == "0:04")
    }
}
