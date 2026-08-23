/// Plays a generated script back in time, as an `AsyncStream`.
///
/// A struct, not an actor: the script is immutable after init, so there is
/// no shared mutable state to protect. Each `events()` call owns its own
/// producer task; breaking out of a `for await` loop (or cancelling the
/// consuming task) triggers `onTermination`, which cancels the producer —
/// no orphaned work, no leaks.
public struct GameSimulator: GameEventSource {
    /// Slowest allowed playback, so a bad argument can't stall the feed forever.
    private static let minimumSpeed = 0.1
    public static let demoSpeed = 8.0

    public let script: [ScriptedEvent]
    private let speed: Double

    /// - Parameter speed: playback multiplier. 1 is broadcast-ish pacing;
    ///   `demoSpeed` suits screen recordings; large values effectively
    ///   flush the script (useful in tests).
    public init(matchup: Matchup = .demo, seed: UInt64 = 2026, speed: Double = demoSpeed) {
        self.script = GameScript.generate(matchup: matchup, seed: seed)
        // NaN survives `max` and would trap in `Duration./(Double)` mid-stream.
        self.speed = speed.isNaN ? Self.demoSpeed : max(speed, Self.minimumSpeed)
    }

    public func events() -> AsyncStream<GameEvent> {
        let script = script
        let speed = speed
        return AsyncStream { continuation in
            let producer = Task {
                for scripted in script {
                    do {
                        try await Task.sleep(for: scripted.delay / speed)
                    } catch {
                        break  // cancelled mid-sleep
                    }
                    continuation.yield(scripted.event)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in
                producer.cancel()
            }
        }
    }
}
