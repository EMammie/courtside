import SwiftUI
import Accessibility
import CourtsideEngine

/// The live game card: score header, momentum strip, play-by-play ticker.
/// Rendering only — all state transitions happen in the engine's reducer.
public struct GameCardView: View {
    @State private var model: GameViewModel
    @State private var isCelebrating = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let source: any GameEventSource

    /// Celebration pacing: enter with a pop, linger briefly over the final
    /// scoreboard, exit on a fade. Dismissal keys off `.finished`, so it
    /// behaves the same at any playback speed.
    private static let celebrationEntrance = Animation.spring(duration: 0.5, bounce: 0.4)
    private static let celebrationExit = Animation.easeOut(duration: 0.4)
    private static let celebrationLinger = Duration.seconds(1.2)
    private static let celebrationHiddenScale = 0.6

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
        .background(.thinMaterial, in: .rect(cornerRadius: CourtsideTheme.cardCornerRadius))
        .padding()
        .overlay {
            if isCelebrating, let winner = model.state.gameWinner {
                BuzzerBeaterOverlay(winner: winner)
                    .transition(celebrationTransition)
            }
        }
        // Every bucket taps — except the game-winner's frame, which the
        // `.success` pattern below owns outright.
        .sensoryFeedback(trigger: model.state.home.score + model.state.away.score) { _, _ in
            model.state.gameWinner == nil ? .impact(weight: .light) : nil
        }
        .sensoryFeedback(.success, trigger: model.state.gameWinner?.id)
        .onChange(of: model.state.gameWinner?.id) { _, winnerID in
            if winnerID != nil { celebrate() }
        }
        .task(id: model.state.phase) {
            await dismissCelebrationWhenFinished()
        }
        .task {
            await model.run(source: source)
        }
    }

    private var celebrationTransition: AnyTransition {
        reduceMotion
            ? .opacity
            : .scale(scale: Self.celebrationHiddenScale).combined(with: .opacity)
    }

    private func celebrate() {
        guard let winner = model.state.gameWinner else { return }
        withAnimation(CourtsideTheme.crossfade(Self.celebrationEntrance, reducedFor: reduceMotion)) {
            isCelebrating = true
        }
        AccessibilityNotification.Announcement("Buzzer beater: \(winner.text)").post()
    }

    /// Restarted on every phase change via `.task(id:)`, so the linger is
    /// cancelled cleanly if the view disappears mid-celebration.
    private func dismissCelebrationWhenFinished() async {
        guard model.state.phase == .finished, isCelebrating else { return }
        try? await Task.sleep(for: Self.celebrationLinger)
        guard !Task.isCancelled else { return }
        withAnimation(CourtsideTheme.crossfade(Self.celebrationExit, reducedFor: reduceMotion)) {
            isCelebrating = false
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

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Big rounded score that still scales with the user's Dynamic Type.
    @ScaledMetric(relativeTo: .largeTitle) private var scoreSize = 44.0

    var body: some View {
        VStack(spacing: 4) {
            Text(box.team.abbreviation)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
            Text("\(box.score)")
                .font(.system(size: scoreSize, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(box.score)))
                .animation(CourtsideTheme.motion(.snappy, reducedFor: reduceMotion), value: box.score)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(box.team.name), \(box.score) points")
    }
}

struct GameStatus: View {
    let state: GameState

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
                    .animation(CourtsideTheme.motion(.default, reducedFor: reduceMotion),
                               value: state.secondsRemaining)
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
