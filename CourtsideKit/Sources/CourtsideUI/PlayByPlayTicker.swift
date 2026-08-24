import SwiftUI
import CourtsideEngine

/// The scrolling heart of the card: newest play slides in at the top.
/// Animation is keyed on the newest play's identity, so every streamed
/// event drives exactly one spring insertion.
struct PlayByPlayTicker: View {
    let plays: [Play]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let visiblePlayCount = 6
    // Departing rows fade in place rather than sliding, so an incoming row
    // never draws over outgoing text; `.clipped()` bounds the slide itself.
    private static let rowTransition = AnyTransition.asymmetric(
        insertion: .move(edge: .top).combined(with: .opacity),
        removal: .opacity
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
        .animation(reduceMotion ? .default : .spring(duration: 0.45), value: plays.first?.id)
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
