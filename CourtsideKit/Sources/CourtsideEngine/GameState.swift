/// Live box score for one side.
public struct TeamBox: Hashable, Sendable {
    public let team: Team
    // fileprivate(set), not private(set): the reducer below is the one
    // legal writer, and it lives in this file rather than in this type.
    public fileprivate(set) var score = 0
    public fileprivate(set) var stats: [Player.ID: StatLine] = [:]

    public init(team: Team) {
        self.team = team
    }
}

/// A player's live counting stats.
public struct StatLine: Hashable, Sendable {
    public fileprivate(set) var points = 0
    public fileprivate(set) var rebounds = 0
    public fileprivate(set) var assists = 0

    public init() {}
}

/// One row in the play-by-play ticker.
public struct Play: Identifiable, Hashable, Sendable {
    public let id: Int
    public let quarter: Int
    public let clock: String
    public let text: String
    /// Points scored on this play; nil for non-scoring plays.
    public let scoreDelta: Int?
}

/// The whole game folded into one value. Mutated only by `apply(_:)` —
/// a pure state transition with no side effects, so every rule here is
/// unit-testable without a simulator or a UI.
public struct GameState: Hashable, Sendable {
    public enum Phase: Hashable, Sendable {
        case pregame, live, finished
    }

    public static let quarterLengthSeconds = 720
    public static let finalQuarter = 4
    /// The final quarter with at most this remaining counts as crunch time.
    public static let crunchTimeSeconds = 60
    /// How many score-differential samples the momentum strip keeps.
    private static let momentumSampleWindow = 32
    /// Ticker history cap, so a long game can't grow memory unbounded.
    private static let playHistoryLimit = 60

    public private(set) var home: TeamBox
    public private(set) var away: TeamBox
    public private(set) var quarter = 1
    public private(set) var secondsRemaining = Self.quarterLengthSeconds
    public private(set) var phase = Phase.pregame
    /// Rolling score-differential samples (home-positive), newest last.
    public private(set) var momentum: [Int] = []
    /// Newest first, bounded by `playHistoryLimit`.
    public private(set) var plays: [Play] = []
    /// The game-winning play, set when a buzzer-beater lands. UI layers key
    /// celebration moments off this rather than inspecting ticker text.
    public private(set) var gameWinner: Play?

    private var nextPlayID = 0

    public init(matchup: Matchup) {
        home = TeamBox(team: matchup.home)
        away = TeamBox(team: matchup.away)
    }

    public var clockDisplay: String {
        Self.format(seconds: secondsRemaining)
    }

    /// The live closing seconds of the final quarter — the window where the
    /// endgame is the story. One definition here so every consumer (the
    /// head-to-head auto-expand today; haptics or notifications tomorrow)
    /// agrees on when it starts, and so a finished game never counts.
    public var isCrunchTime: Bool {
        phase == .live
            && quarter == Self.finalQuarter
            && secondsRemaining <= Self.crunchTimeSeconds
    }

    /// Pure-Swift mm:ss (the engine deliberately never imports Foundation).
    public static func format(seconds: Int) -> String {
        let remainder = seconds % 60
        return "\(seconds / 60):" + (remainder < 10 ? "0\(remainder)" : "\(remainder)")
    }

    // MARK: Reducer

    public mutating func apply(_ event: GameEvent) {
        switch event {
        case .tipOff:
            phase = .live
            addPlay(text: "Tip-off", delta: nil)

        case let .clock(quarter, secondsRemaining):
            self.quarter = quarter
            self.secondsRemaining = secondsRemaining

        case let .basket(teamID, playerID, points, assistedBy):
            scoreBasket(teamID: teamID, playerID: playerID, points: points, assistedBy: assistedBy,
                        text: "\(playerName(playerID)) \(points == 3 ? "drills a three" : "scores")")

        case let .rebound(teamID, playerID):
            mutateBox(teamID) { $0.stats[playerID, default: StatLine()].rebounds += 1 }
            addPlay(text: "\(playerName(playerID)) grabs the rebound", delta: nil)

        case let .turnover(_, playerID):
            addPlay(text: "Turnover — \(playerName(playerID))", delta: nil)

        case let .quarterEnd(quarter):
            addPlay(text: "End of Q\(quarter)", delta: nil)
            if quarter < Self.finalQuarter {
                self.quarter = quarter + 1
                secondsRemaining = Self.quarterLengthSeconds
            }

        case let .buzzerBeater(teamID, playerID, points):
            gameWinner = scoreBasket(teamID: teamID, playerID: playerID, points: points,
                                     assistedBy: nil,
                                     text: "\(playerName(playerID)) WINS IT AT THE BUZZER!")

        case .final:
            phase = .finished
            addPlay(text: "Final", delta: nil)
        }
    }

    // MARK: Private

    @discardableResult
    private mutating func scoreBasket(teamID: Team.ID, playerID: Player.ID, points: Int,
                                      assistedBy: Player.ID?, text: String) -> Play {
        mutateBox(teamID) { box in
            box.score += points
            box.stats[playerID, default: StatLine()].points += points
            if let assistedBy {
                box.stats[assistedBy, default: StatLine()].assists += 1
            }
        }
        momentum.append(home.score - away.score)
        if momentum.count > Self.momentumSampleWindow {
            momentum.removeFirst(momentum.count - Self.momentumSampleWindow)
        }
        return addPlay(text: text, delta: points)
    }

    private mutating func mutateBox(_ teamID: Team.ID, _ mutate: (inout TeamBox) -> Void) {
        if home.team.id == teamID {
            mutate(&home)
        } else {
            mutate(&away)
        }
    }

    @discardableResult
    private mutating func addPlay(text: String, delta: Int?) -> Play {
        let play = Play(id: nextPlayID, quarter: quarter, clock: clockDisplay,
                        text: text, scoreDelta: delta)
        plays.insert(play, at: 0)
        nextPlayID += 1
        if plays.count > Self.playHistoryLimit {
            plays.removeLast(plays.count - Self.playHistoryLimit)
        }
        return play
    }

    private func playerName(_ id: Player.ID) -> String {
        (home.team.players + away.team.players).first { $0.id == id }?.name ?? "—"
    }
}
