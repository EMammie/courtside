/// An event plus how long to wait before emitting it at 1× speed.
public struct ScriptedEvent: Hashable, Sendable {
    public let delay: Duration
    public let event: GameEvent
}

/// Generates a full game as pure data, separately from playback timing.
/// This split is deliberate: script generation is deterministic and
/// synchronous (trivially testable), while the simulator only handles time.
///
/// The closing seconds of Q4 are scripted rather than sampled: the trailing
/// team's star closes the gap, and the game always ends on a buzzer-beater.
public enum GameScript {

    /// Every pacing and probability knob in one place. Rates are per
    /// possession; delays are seconds at 1× playback speed.
    enum Tuning {
        // Derived from GameState so script shape and state rules can't drift.
        static let quarterCount = GameState.finalQuarter
        static let quarterLengthSeconds = GameState.quarterLengthSeconds
        static let possessionClockBurnRange = 18...32
        /// Stop sampling a quarter when less than this remains after the floor.
        static let minSecondsForFullPossession = 30

        static let starUsageRate = 0.4
        static let assistRate = 0.55
        static let twoPointMakeRate = 0.42
        static let threePointMakeRate = 0.14
        static let turnoverRate = 0.10
        // Remaining probability mass is a miss + defensive rebound.

        /// Q4 sampling stops here; the scripted finale owns the rest.
        static let finaleFloorSeconds = 40
        static let finaleStartClockSeconds = 34
        static let finaleMinClockSeconds = 6
        static let finaleClockBurnRange = 6...9
        static let buzzerShotClockSeconds = 4
        /// The comeback stops once the deficit is at most this (a three wins).
        static let maxDeficitAtBuzzer = 2

        static let tipOffDelay = 0.8...1.2
        static let possessionDelay = 1.0...2.2
        static let playResultDelay = 0.4...0.9
        static let quarterBreakDelay = 1.2...1.8
        static let finaleDelay = 1.4...2.0
        static let finalShotSetupDelay = 1.6...2.2
        static let buzzerBeaterDelay = 2.8...3.2
        static let finalHornDelay = 1.0...1.4
    }

    public static func generate(matchup: Matchup, seed: UInt64) -> [ScriptedEvent] {
        var rng = SeededRNG(seed: seed)
        var events: [ScriptedEvent] = []
        var score: [Team.ID: Int] = [matchup.home.id: 0, matchup.away.id: 0]

        func append(_ event: GameEvent, after delay: ClosedRange<Double>) {
            events.append(ScriptedEvent(delay: .seconds(.random(in: delay, using: &rng)), event: event))
        }

        // Stars shoulder a realistic share of the offense.
        func featuredPlayer(on team: Team) -> Player {
            if Double.random(in: 0..<1, using: &rng) < Tuning.starUsageRate { return team.star }
            return team.players.dropFirst().randomElement(using: &rng) ?? team.star
        }

        func basket(by team: Team, points: Int, atBuzzer: Bool = false) {
            // The game-winner is the star's moment by design; ordinary
            // baskets spread across the roster at the star's usage rate.
            let shooter = atBuzzer ? team.star : featuredPlayer(on: team)
            score[team.id, default: 0] += points
            if atBuzzer {
                append(.buzzerBeater(teamID: team.id, playerID: shooter.id, points: points),
                       after: Tuning.buzzerBeaterDelay)
                return
            }
            var assist: Player.ID?
            if Double.random(in: 0..<1, using: &rng) < Tuning.assistRate {
                assist = team.players.filter { $0.id != shooter.id }.randomElement(using: &rng)?.id
            }
            append(.basket(teamID: team.id, playerID: shooter.id, points: points, assistedBy: assist),
                   after: Tuning.playResultDelay)
        }

        append(.tipOff, after: Tuning.tipOffDelay)

        for quarter in 1...Tuning.quarterCount {
            var seconds = Tuning.quarterLengthSeconds
            let isFinalQuarter = quarter == Tuning.quarterCount
            let floorSeconds = isFinalQuarter ? Tuning.finaleFloorSeconds : 0
            var offense = Bool.random(using: &rng) ? matchup.home : matchup.away

            while seconds - Tuning.minSecondsForFullPossession > floorSeconds {
                seconds = max(seconds - Int.random(in: Tuning.possessionClockBurnRange, using: &rng),
                              floorSeconds)
                append(.clock(quarter: quarter, secondsRemaining: seconds), after: Tuning.possessionDelay)

                let defense = offense.id == matchup.home.id ? matchup.away : matchup.home
                let roll = Double.random(in: 0..<1, using: &rng)
                if roll < Tuning.twoPointMakeRate {
                    basket(by: offense, points: 2)
                } else if roll < Tuning.twoPointMakeRate + Tuning.threePointMakeRate {
                    basket(by: offense, points: 3)
                } else if roll < Tuning.twoPointMakeRate + Tuning.threePointMakeRate + Tuning.turnoverRate {
                    append(.turnover(teamID: offense.id, playerID: featuredPlayer(on: offense).id),
                           after: Tuning.playResultDelay)
                } else {
                    append(.rebound(teamID: defense.id, playerID: featuredPlayer(on: defense).id),
                           after: Tuning.playResultDelay)
                }
                offense = defense
            }
            if !isFinalQuarter {
                append(.quarterEnd(quarter: quarter), after: Tuning.quarterBreakDelay)
            }
        }

        // Finale: trailing star cuts the deficit until a three wins it at the horn.
        let homeScore = score[matchup.home.id, default: 0]
        let awayScore = score[matchup.away.id, default: 0]
        let trailing = homeScore < awayScore ? matchup.home : matchup.away
        var deficit = abs(homeScore - awayScore)
        var clock = Tuning.finaleStartClockSeconds

        while deficit > Tuning.maxDeficitAtBuzzer {
            clock = max(clock - Int.random(in: Tuning.finaleClockBurnRange, using: &rng),
                        Tuning.finaleMinClockSeconds)
            append(.clock(quarter: Tuning.quarterCount, secondsRemaining: clock), after: Tuning.finaleDelay)
            basket(by: trailing, points: 3)
            deficit -= 3
        }

        append(.clock(quarter: Tuning.quarterCount, secondsRemaining: Tuning.buzzerShotClockSeconds),
               after: Tuning.finalShotSetupDelay)
        basket(by: trailing, points: 3, atBuzzer: true)
        append(.final, after: Tuning.finalHornDelay)

        return events
    }
}
