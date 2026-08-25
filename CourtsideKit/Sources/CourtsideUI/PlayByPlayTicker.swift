import SwiftUI
import CourtsideEngine

/// The scrolling heart of the card: newest play slides in at the top.
/// Animation is keyed on the newest play's identity, so every streamed
/// event drives exactly one spring insertion.
struct PlayByPlayTicker: View {
    let plays: [Play]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let visiblePlayCount = 6
    private static let slideAnimation = Animation.spring(duration: 0.45)
    // Departing rows fade out fast, clearing the slot before the surviving
    // row above slides down into it; `.clipped()` bounds the slide itself.
    private static let rowTransition = AnyTransition.asymmetric(
        insertion: .move(edge: .top).combined(with: .opacity),
        removal: .opacity.animation(.easeOut(duration: 0.15))
    )

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if plays.isEmpty {
                Text("Waiting for tip-off…")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            ForEach(plays.prefix(Self.visiblePlayCount)) { play in
                PlayRow(play: play)
                    .transition(reduceMotion ? .opacity : Self.rowTransition)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .clipped()
        .animation(CourtsideTheme.motion(Self.slideAnimation, reducedFor: reduceMotion),
                   value: plays.first?.id)
    }
}

struct PlayRow: View {
    let play: Play

    var body: some View {
        HStack(spacing: 8) {
            Text("Q\(play.quarter) \(play.clock)")
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(.tertiary)
                .frame(width: 64, alignment: .leading)
            Text(play.text)
                .font(.footnote)
                .lineLimit(1)
            Spacer(minLength: 0)
            if let delta = play.scoreDelta {
                Text("+\(delta)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(CourtsideTheme.scoringColor)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
