import Observation
import CourtsideEngine

/// Bridges the engine's event stream to SwiftUI. Owns a `GameState` and
/// folds events into it; contains no game logic of its own — every rule
/// lives (and is tested) in the engine.
@MainActor
@Observable
public final class GameViewModel {
    public private(set) var state: GameState

    private let matchup: Matchup

    public init(matchup: Matchup = .demo) {
        self.matchup = matchup
        state = GameState(matchup: matchup)
    }

    /// Consumes the feed for as long as the surrounding task lives.
    /// Designed for SwiftUI `.task {}`: view disappears → task cancelled →
    /// stream terminates → producer cancelled. No manual lifecycle code.
    /// Starts from a fresh state, so a re-run (e.g. the hosting view losing
    /// and regaining identity) replays the game instead of folding a second
    /// feed into a finished one.
    public func run(source: some GameEventSource) async {
        state = GameState(matchup: matchup)
        for await event in source.events() {
            state.apply(event)
        }
    }
}
