import SwiftUI
import CourtsideEngine

public struct CourtsideRootView: View {
    public init() {}

    /// Playback override for demos and tooling:
    /// `simctl launch --setenv COURTSIDE_SPEED=30 …` fast-forwards the game.
    private static var launchSpeed: Double {
        ProcessInfo.processInfo.environment["COURTSIDE_SPEED"]
            .flatMap(Double.init) ?? GameSimulator.demoSpeed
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
