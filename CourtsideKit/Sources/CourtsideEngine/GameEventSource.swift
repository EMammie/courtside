/// The boundary the UI depends on. `GameSimulator` is one implementation;
/// a real backend feed (SSE, WebSocket) would be another — nothing above
/// this abstraction would change.
public protocol GameEventSource: Sendable {
    func events() -> AsyncStream<GameEvent>
}
