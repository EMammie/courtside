import Observation
import CourtsideEngine

/// Bridges the engine's event stream to SwiftUI. Owns a `GameState` and
/// folds events into it; contains no game logic of its own — every rule
/// lives (and is tested) in the engine.
@MainActor
@Observable
public final class GameViewModel {
    public private(set) var state: GameState

    public init(matchup: Matchup = .demo) {
        state = GameState(matchup: matchup)
    }

    /// Consumes the feed for as long as the surrounding task lives.
    /// Designed for SwiftUI `.task {}`: view disappears → task cancelled →
    /// stream terminates → producer cancelled. No manual lifecycle code.
    public func run(source: some GameEventSource) async {
        for await event in source.events() {
            state.apply(event)
        }
    }
}
