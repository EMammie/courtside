import SwiftUI

/// Score differential over recent scoring plays, drawn as a centered bar
/// strip: home runs rise above the baseline, away runs dip below.
/// Canvas keeps this one draw call per frame no matter how many samples.
struct MomentumStrip: View {
    let samples: [Int]

    private static let stripHeight: CGFloat = 32
    private static let barSpacing: CGFloat = 3
    private static let minimumBarHeight: CGFloat = 1.5

    var body: some View {
        Canvas { context, size in
            let midY = size.height / 2

            guard !samples.isEmpty else {
                let baseline = CGRect(x: 0, y: midY - 0.5, width: size.width, height: 1)
                context.fill(Path(baseline), with: .color(.secondary.opacity(0.3)))
                return
            }

            let maxMagnitude = CGFloat(max(samples.map(\.magnitude).max() ?? 1, 1))
            let barWidth = max(
                (size.width - CGFloat(samples.count - 1) * Self.barSpacing) / CGFloat(samples.count),
                1
            )

            for (index, sample) in samples.enumerated() {
                let x = CGFloat(index) * (barWidth + Self.barSpacing)
                let height = max(CGFloat(sample.magnitude) / maxMagnitude * midY,
                                 Self.minimumBarHeight)
                let isHomeRun = sample >= 0
                let rect = CGRect(
                    x: x,
                    y: isHomeRun ? midY - height : midY,
                    width: barWidth,
                    height: height
                )
                context.fill(
                    Path(roundedRect: rect, cornerRadius: barWidth / 3),
                    with: .color(isHomeRun ? CourtsideTheme.homeColor : CourtsideTheme.awayColor)
                )
            }
        }
        .frame(height: Self.stripHeight)
        .accessibilityLabel("Momentum: score differential over recent plays")
    }
}
