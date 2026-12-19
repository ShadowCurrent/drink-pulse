import Foundation

/// One row of Most Logged: all logs with the same category, name and strength, whatever the volume.
nonisolated struct RankedDrink: Hashable, Sendable {
    /// The newest spelling, `nil` for an unnamed drink.
    let name: String?
    let category: DrinkCategory
    let icon: String
    let abv: Double
    let count: Int
    let lastLogged: Date

    var type: DrinkTypeGroup { DrinkTypeGroup(category: category) }
}

nonisolated enum DrinkRanking {
    /// Logs are the same drink when category, name (ignoring case) and strength match; the volume
    /// only says how much of it was drunk.
    private nonisolated struct Key: Hashable {
        let category: String
        /// The category for an unnamed drink, so it sorts next to a drink with that name.
        let label: String
        let isNamed: Bool
        let strength: Double

        init(_ drink: LoggedDrink) {
            category = drink.category.rawValue
            label = drink.name?.lowercased() ?? drink.category.rawValue
            isNamed = drink.name != nil
            strength = AlcoholStrength.comparisonKey(drink.abv)
        }

        /// Orders rows with the same count and latest log, so the list never depends on input order.
        func precedes(_ other: Key) -> Bool {
            (label, strength, isNamed ? 0 : 1, category)
                < (other.label, other.strength, other.isNamed ? 0 : 1, other.category)
        }
    }

    /// The drinks with the most portions; ties go to the one logged last.
    static func top(_ limit: Int, of drinks: [LoggedDrink]) -> [RankedDrink] {
        let rows = Dictionary(grouping: drinks, by: Key.init).compactMap { key, logs -> (key: Key, row: RankedDrink)? in
            logs.max { $0.date < $1.date }.map { newest in
                (key, RankedDrink(
                    name: newest.name, category: newest.category, icon: newest.icon, abv: newest.abv,
                    count: logs.reduce(0) { $0 + $1.count }, lastLogged: newest.date))
            }
        }
        let sorted = rows.sorted { a, b in
            if a.row.count != b.row.count { return a.row.count > b.row.count }
            if a.row.lastLogged != b.row.lastLogged { return a.row.lastLogged > b.row.lastLogged }
            return a.key.precedes(b.key)
        }
        return sorted.prefix(limit).map(\.row)
    }
}
