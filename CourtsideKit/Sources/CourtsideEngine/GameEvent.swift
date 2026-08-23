/// Domain events — the single vocabulary every layer speaks.
/// The simulator emits them, the reducer folds them, the UI animates them.
public enum GameEvent: Hashable, Sendable {
    case tipOff
    case clock(quarter: Int, secondsRemaining: Int)
    case basket(teamID: Team.ID, playerID: Player.ID, points: Int, assistedBy: Player.ID?)
    case rebound(teamID: Team.ID, playerID: Player.ID)
    case turnover(teamID: Team.ID, playerID: Player.ID)
    case quarterEnd(quarter: Int)
    case buzzerBeater(teamID: Team.ID, playerID: Player.ID, points: Int)
    case final
}
