import SwiftUI
import CourtsideEngine

/// The live game card: score header, momentum strip, play-by-play ticker.
/// Rendering only — all state transitions happen in the engine's reducer.
public struct GameCardView: View {
    @State private var model: GameViewModel
    private let source: any GameEventSource

    public init(matchup: Matchup = .demo, source: any GameEventSource = GameSimulator()) {
        _model = State(initialValue: GameViewModel(matchup: matchup))
        self.source = source
    }

    public var body: some View {
        VStack(spacing: CourtsideTheme.sectionSpacing) {
            ScoreHeader(state: model.state)
            MomentumStrip(samples: model.state.momentum)
            PlayByPlayTicker(plays: model.state.plays)
            Divider()
            HeadToHeadSection(state: model.state)
        }
        .padding(CourtsideTheme.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: CourtsideTheme.cardCornerRadius)
                .fill(.thinMaterial)
        )
        .padding()
        .overlay {
            if let winner = model.state.gameWinner {
                BuzzerBeaterOverlay(winner: winner)
            }
        }
        // Every bucket taps; the game-winner lands with weight.
        .sensoryFeedback(.impact(weight: .light),
                         trigger: model.state.home.score + model.state.away.score)
        .sensoryFeedback(.success, trigger: model.state.gameWinner?.id)
        .task {
            await model.run(source: source)
        }
    }
}

struct ScoreHeader: View {
    let state: GameState

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            TeamScore(box: state.home, tint: CourtsideTheme.homeColor)
            Spacer()
            GameStatus(state: state)
            Spacer()
            TeamScore(box: state.away, tint: CourtsideTheme.awayColor)
        }
    }
}

struct TeamScore: View {
    let box: TeamBox
    let tint: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(box.team.abbreviation)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
            Text("\(box.score)")
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(box.score)))
                .animation(.snappy, value: box.score)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(box.team.name), \(box.score) points")
    }
}

struct GameStatus: View {
    let state: GameState

    var body: some View {
        VStack(spacing: 4) {
            switch state.phase {
            case .pregame:
                Text("TIP-OFF SOON")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            case .live:
                HStack(spacing: 5) {
                    Circle()
                        .fill(CourtsideTheme.liveColor)
                        .frame(width: 7, height: 7)
                    Text("LIVE")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(CourtsideTheme.liveColor)
                }
                Text("Q\(state.quarter)  \(state.clockDisplay)")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.default, value: state.secondsRemaining)
            case .finished:
                Text("FINAL")
                    .font(.headline.weight(.heavy))
            }
        }
    }
}

#Preview {
    GameCardView(source: GameSimulator(speed: 30))
}
