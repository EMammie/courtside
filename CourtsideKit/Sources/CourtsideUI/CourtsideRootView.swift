import SwiftUI
import CourtsideEngine

public struct CourtsideRootView: View {
    public init() {}

    /// Playback override for demos and tooling:
    /// `SIMCTL_CHILD_COURTSIDE_SPEED=30 xcrun simctl launch booted …`
    /// fast-forwards the game.
    /// Debug builds only, clamped so a stray value can't freeze the game
    /// or flush it in one frame; Release always uses `demoSpeed`.
    private static var launchSpeed: Double {
        #if DEBUG
        let requested = ProcessInfo.processInfo.environment["COURTSIDE_SPEED"]
            .flatMap(Double.init)
        return requested.map { min(max($0, 0.1), 120) } ?? GameSimulator.demoSpeed
        #else
        return GameSimulator.demoSpeed
        #endif
    }

    public var body: some View {
        GameCardView(source: GameSimulator(speed: Self.launchSpeed))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.primary.opacity(0.03))
    }
}

#Preview {
    CourtsideRootView()
}
