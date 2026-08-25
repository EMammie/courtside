import SwiftUI
import CourtsideEngine

/// Live comparison of the two featured players — the modern take on a
/// season-comparison card, updating as events stream in.
///
/// Collapsed by default; expands on tap. It also expands itself in crunch
/// time (late Q4, close game is implied by the scripted finale), because
/// that's when the star matchup *is* the story. A manual collapse wins over
/// the automatic rule — the user always has the last word.
struct HeadToHeadSection: View {
    let state: GameState

    @State private var isExpanded = false
    @State private var userHasToggled = false
    @Namespace private var heroNamespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let expandAnimation = Animation.spring(duration: 0.45, bounce: 0.2)

    private var toggleAnimation: Animation {
        CourtsideTheme.crossfade(Self.expandAnimation, reducedFor: reduceMotion)
    }

    private var homeStar: Player { state.home.team.star }
    private var awayStar: Player { state.away.team.star }

    var body: some View {
        VStack(spacing: 12) {
            header
            if isExpanded {
                comparisonPanel
                    .transition(.opacity)
            }
        }
        .onChange(of: state.isCrunchTime) { _, nowCrunch in
            if nowCrunch && !userHasToggled {
                withAnimation(toggleAnimation) { isExpanded = true }
            }
        }
    }

    private var header: some View {
        Button(action: toggleExpanded) {
            HStack(spacing: 10) {
                if !isExpanded {
                    StarAvatar(player: homeStar, tint: CourtsideTheme.homeColor)
                        .matchedGeometryEffect(id: homeStar.id, in: heroNamespace,
                                               isSource: !isExpanded && !reduceMotion)
                }
                Spacer(minLength: 0)
                Text("Head-to-Head")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.tertiary)
                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    .animation(CourtsideTheme.motion(Self.expandAnimation, reducedFor: reduceMotion),
                               value: isExpanded)
                Spacer(minLength: 0)
                if !isExpanded {
                    StarAvatar(player: awayStar, tint: CourtsideTheme.awayColor)
                        .matchedGeometryEffect(id: awayStar.id, in: heroNamespace,
                                               isSource: !isExpanded && !reduceMotion)
                }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Head-to-head, \(homeStar.name) versus \(awayStar.name)")
        .accessibilityValue(isExpanded ? "expanded" : "collapsed")
    }

    private func toggleExpanded() {
        userHasToggled = true
        withAnimation(toggleAnimation) { isExpanded.toggle() }
    }

    private var comparisonPanel: some View {
        VStack(spacing: 12) {
            HStack {
                StarIdentity(player: homeStar, tint: CourtsideTheme.homeColor, alignment: .leading)
                    .matchedGeometryEffect(id: homeStar.id, in: heroNamespace,
                                           isSource: isExpanded && !reduceMotion)
                Spacer()
                StarIdentity(player: awayStar, tint: CourtsideTheme.awayColor, alignment: .trailing)
                    .matchedGeometryEffect(id: awayStar.id, in: heroNamespace,
                                           isSource: isExpanded && !reduceMotion)
            }
            statRow("PTS", live: \.points, average: \.points)
            statRow("REB", live: \.rebounds, average: \.rebounds)
            statRow("AST", live: \.assists, average: \.assists)
            Text("┃ season average")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    /// One stat drives four mirrored values; deriving them here means a row
    /// can't transpose a home/away or live/average pair.
    private func statRow(_ label: String,
                         live: KeyPath<StatLine, Int>,
                         average: KeyPath<SeasonAverages, Double>) -> StatComparisonRow {
        StatComparisonRow(label: label,
                          home: homeLine[keyPath: live],
                          away: awayLine[keyPath: live],
                          homeAverage: homeStar.seasonAverages[keyPath: average],
                          awayAverage: awayStar.seasonAverages[keyPath: average])
    }

    private var homeLine: StatLine { state.home.stats[homeStar.id] ?? StatLine() }
    private var awayLine: StatLine { state.away.stats[awayStar.id] ?? StatLine() }
}

struct StarAvatar: View {
    let player: Player
    let tint: Color

    private static let diameter: CGFloat = 26

    var body: some View {
        Text("\(player.number)")
            .font(.caption2.weight(.heavy))
            .foregroundStyle(tint)
            .frame(width: Self.diameter, height: Self.diameter)
            .background(Circle().fill(tint.opacity(0.15)))
    }
}

struct StarIdentity: View {
    let player: Player
    let tint: Color
    let alignment: HorizontalAlignment

    var body: some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(player.name)
                .font(.subheadline.weight(.bold))
            Text("#\(player.number)")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(tint)
        }
    }
}

/// One stat, mirrored: home bar grows leftward from center label, away bar
/// grows rightward. Season-average tick marks give the live number context.
struct StatComparisonRow: View {
    let label: String
    let home: Int
    let away: Int
    let homeAverage: Double
    let awayAverage: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let labelWidth: CGFloat = 36
    private static let valueWidth: CGFloat = 26
    private static let barAnimation = Animation.spring(duration: 0.5)
    /// Bars are scaled against the row's biggest number so they never clip,
    /// with a floor so early-game bars don't look maxed out.
    private static let minimumScale = 10.0

    private var scaleMax: Double {
        max(Double(max(home, away)), homeAverage, awayAverage, Self.minimumScale)
    }

    var body: some View {
        HStack(spacing: 8) {
            Text("\(home)")
                .font(.footnote.weight(.bold))
                .monospacedDigit()
                .frame(width: Self.valueWidth, alignment: .leading)
                .contentTransition(.numericText(value: Double(home)))
            StatBar(fraction: Double(home) / scaleMax,
                    averageFraction: homeAverage / scaleMax,
                    tint: CourtsideTheme.homeColor,
                    fillsFromTrailing: true)
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: Self.labelWidth)
            StatBar(fraction: Double(away) / scaleMax,
                    averageFraction: awayAverage / scaleMax,
                    tint: CourtsideTheme.awayColor,
                    fillsFromTrailing: false)
            Text("\(away)")
                .font(.footnote.weight(.bold))
                .monospacedDigit()
                .frame(width: Self.valueWidth, alignment: .trailing)
                .contentTransition(.numericText(value: Double(away)))
        }
        .animation(CourtsideTheme.motion(Self.barAnimation, reducedFor: reduceMotion), value: home)
        .animation(CourtsideTheme.motion(Self.barAnimation, reducedFor: reduceMotion), value: away)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): home \(home), away \(away)")
    }
}

struct StatBar: View {
    /// 0...1 share of the row's scale currently filled.
    let fraction: Double
    /// 0...1 position of the season-average tick.
    let averageFraction: Double
    let tint: Color
    /// Home bars grow from the center label outward (trailing edge fixed).
    let fillsFromTrailing: Bool

    private static let height: CGFloat = 9
    private static let trackOpacity = 0.14
    private static let averageTickWidth: CGFloat = 1.5

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: fillsFromTrailing ? .trailing : .leading) {
                Capsule().fill(tint.opacity(Self.trackOpacity))
                Capsule()
                    .fill(tint)
                    .frame(width: width * min(fraction, 1))
                Rectangle()
                    .fill(tint.opacity(0.7))
                    .frame(width: Self.averageTickWidth)
                    .padding(fillsFromTrailing ? .trailing : .leading,
                             width * min(averageFraction, 1))
            }
        }
        .frame(height: Self.height)
    }
}
