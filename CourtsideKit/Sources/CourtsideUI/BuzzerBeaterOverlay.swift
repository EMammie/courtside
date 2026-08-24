import SwiftUI
import CourtsideEngine

/// The celebration moment: flashes the game-winning call over the card,
/// holds just long enough to land, then gets out of the way of FINAL.
/// Under Reduce Motion the pop becomes a plain crossfade.
struct BuzzerBeaterOverlay: View {
    let winner: Play

    @State private var isShowing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let holdDuration = Duration.seconds(2.4)
    private static let entrance = Animation.spring(duration: 0.5, bounce: 0.4)
    private static let exit = Animation.easeOut(duration: 0.4)
    private static let hiddenScale = 0.6

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "basketball.fill")
                .font(.title)
            Text(winner.text)
                .font(.headline.weight(.heavy))
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .background(RoundedRectangle(cornerRadius: 20).fill(.regularMaterial))
        .scaleEffect(isShowing || reduceMotion ? 1 : Self.hiddenScale)
        .opacity(isShowing ? 1 : 0)
        .accessibilityLabel("Buzzer beater: \(winner.text)")
        .task {
            withAnimation(reduceMotion ? .default : Self.entrance) { isShowing = true }
            try? await Task.sleep(for: Self.holdDuration)
            withAnimation(Self.exit) { isShowing = false }
        }
    }
}
