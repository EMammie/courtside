import SwiftUI

/// Shared visual constants, so no view hard-codes colors or dimensions.
enum CourtsideTheme {
    static let homeColor = Color.indigo
    static let awayColor = Color.orange
    static let liveColor = Color.red
    static let scoringColor = Color.green

    static let cardCornerRadius: CGFloat = 24
    static let cardPadding: CGFloat = 20
    static let sectionSpacing: CGFloat = 16

    // MARK: Reduce Motion policy
    //
    // One owner for how the setting is honored, so no view invents its own
    // rule: movement is suppressed outright (values snap; opacity
    // transitions carry the change), while fades stay animated — opacity
    // is the approved substitute for motion.

    /// For animations that move or scale views; nil under Reduce Motion.
    static func motion(_ animation: Animation, reducedFor reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : animation
    }

    /// For fade-only animations, which stay animated under Reduce Motion
    /// but lose any spring or bounce character.
    static func crossfade(_ animation: Animation, reducedFor reduceMotion: Bool) -> Animation {
        reduceMotion ? .default : animation
    }
}
