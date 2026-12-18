import Foundation

/// One row of Most Logged: all logs with the same name, volume and strength.
nonisolated struct RankedDrink: Equatable, Sendable {
    /// The newest spelling, `nil` for an unnamed drink.
    let name: String?
    let category: DrinkCategory
    let icon: String
    let volumeMl: Double
    let abv: Double
    let count: Int
    let lastLogged: Date

    var type: DrinkTypeGroup { DrinkTypeGroup(category: category) }
}

nonisolated enum DrinkRanking {
    /// Logs are the same drink when name (ignoring case), volume and strength match. An unnamed
    /// drink is matched by its category instead.
    private nonisolated struct Key: Hashable {
        let label: String
        let isNamed: Bool
        let volume: Double
        let strength: Double

        init(_ drink: LoggedDrink) {
            label = drink.name?.lowercased() ?? drink.category.rawValue
            isNamed = drink.name != nil
            volume = drink.volumeMl
            strength = AlcoholStrength.comparisonKey(drink.abv)
        }

        /// Orders rows with the same count and latest log, so the list never depends on input order.
        func precedes(_ other: Key) -> Bool {
            (label, volume, strength, isNamed ? 0 : 1)
                < (other.label, other.volume, other.strength, other.isNamed ? 0 : 1)
        }
    }

    /// The drinks with the most portions; ties go to the one logged last.
    static func top(_ limit: Int, of drinks: [LoggedDrink]) -> [RankedDrink] {
        let rows = Dictionary(grouping: drinks, by: Key.init).compactMap { key, logs -> (key: Key, row: RankedDrink)? in
            logs.max { $0.date < $1.date }.map { newest in
                (key, RankedDrink(
                    name: newest.name, category: newest.category, icon: newest.icon, volumeMl: newest.volumeMl,
                    abv: newest.abv, count: logs.reduce(0) { $0 + $1.count }, lastLogged: newest.date))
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
