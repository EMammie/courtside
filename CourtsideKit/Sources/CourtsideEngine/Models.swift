/// Entities — the innermost layer. Pure value types, no dependencies.

public struct SeasonAverages: Hashable, Sendable {
    public let points: Double
    public let rebounds: Double
    public let assists: Double

    public init(points: Double, rebounds: Double, assists: Double) {
        self.points = points
        self.rebounds = rebounds
        self.assists = assists
    }
}

public struct Player: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let number: Int
    public let seasonAverages: SeasonAverages

    public init(id: String, name: String, number: Int, seasonAverages: SeasonAverages) {
        self.id = id
        self.name = name
        self.number = number
        self.seasonAverages = seasonAverages
    }
}

public struct Team: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let abbreviation: String
    public let players: [Player]

    /// The featured player for head-to-head views. By convention the first
    /// roster entry; a real feed would carry this designation explicitly.
    public var star: Player { players[0] }

    public init(id: String, name: String, abbreviation: String, players: [Player]) {
        precondition(!players.isEmpty, "A team needs at least one player")
        self.id = id
        self.name = name
        self.abbreviation = abbreviation
        self.players = players
    }
}

public struct Matchup: Hashable, Sendable {
    public let home: Team
    public let away: Team

    public init(home: Team, away: Team) {
        self.home = home
        self.away = away
    }

    public func team(_ id: Team.ID) -> Team? {
        if home.id == id { return home }
        if away.id == id { return away }
        return nil
    }

    public func player(_ id: Player.ID) -> Player? {
        (home.players + away.players).first { $0.id == id }
    }

    /// Fictional teams — deliberately no real NBA marks in a work sample.
    public static let demo = Matchup(
        home: Team(id: "HRB", name: "Harbor City Sharks", abbreviation: "HRB", players: [
            Player(id: "hrb-7", name: "D. Cole", number: 7, seasonAverages: .init(points: 27.4, rebounds: 6.1, assists: 5.2)),
            Player(id: "hrb-23", name: "M. Ellis", number: 23, seasonAverages: .init(points: 18.9, rebounds: 8.4, assists: 2.7)),
            Player(id: "hrb-11", name: "T. Okafor", number: 11, seasonAverages: .init(points: 14.2, rebounds: 10.8, assists: 1.9)),
            Player(id: "hrb-3", name: "J. Rivera", number: 3, seasonAverages: .init(points: 11.6, rebounds: 3.2, assists: 6.8)),
            Player(id: "hrb-30", name: "S. Grant", number: 30, seasonAverages: .init(points: 9.8, rebounds: 4.5, assists: 2.1)),
        ]),
        away: Team(id: "GTH", name: "Gotham Guardians", abbreviation: "GTH", players: [
            Player(id: "gth-1", name: "A. Brooks", number: 1, seasonAverages: .init(points: 31.1, rebounds: 4.8, assists: 7.9)),
            Player(id: "gth-13", name: "K. Marsh", number: 13, seasonAverages: .init(points: 21.3, rebounds: 5.6, assists: 3.4)),
            Player(id: "gth-42", name: "R. Duval", number: 42, seasonAverages: .init(points: 12.7, rebounds: 11.2, assists: 1.4)),
            Player(id: "gth-8", name: "P. Nakamura", number: 8, seasonAverages: .init(points: 10.4, rebounds: 2.9, assists: 8.3)),
            Player(id: "gth-21", name: "C. Whitfield", number: 21, seasonAverages: .init(points: 8.9, rebounds: 6.7, assists: 1.8)),
        ])
    )
}
