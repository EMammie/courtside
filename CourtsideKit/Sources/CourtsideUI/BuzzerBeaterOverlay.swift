import SwiftUI
import CourtsideEngine

/// The celebration moment: the game-winning call, flashed over the card.
/// Pure presentation — `GameCardView` owns when it appears and leaves, so
/// dismissal can track game state instead of wall-clock time, and the view
/// unmounts entirely once the moment has passed.
struct BuzzerBeaterOverlay: View {
    let winner: Play

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "basketball.fill")
                .font(.title)
            Text(winner.text)
                .font(.headline.weight(.heavy))
                .multilineTextAlignment(.center)
        }
        .padding(CourtsideTheme.cardPadding)
        .background(.regularMaterial, in: .rect(cornerRadius: CourtsideTheme.cardCornerRadius))
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Buzzer beater: \(winner.text)")
    }
}
