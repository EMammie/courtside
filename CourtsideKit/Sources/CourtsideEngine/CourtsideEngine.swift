/// CourtsideEngine is the platform-independent core of Courtside:
/// game models, the mock realtime event script, the deterministic
/// simulator, and the pure reducer that folds events into game state.
///
/// It intentionally has no UI or networking dependencies so the whole
/// engine can be exercised with `swift test` on any platform.
public enum CourtsideEngine {
    public static let version = "0.1.0"
}
