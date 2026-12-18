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
        let name: String?
        let category: String?
        let volume: Double
        let strength: Double

        init(_ drink: LoggedDrink) {
            name = drink.name?.lowercased()
            category = drink.name == nil ? drink.category.rawValue : nil
            volume = drink.volumeMl
            strength = AlcoholStrength.comparisonKey(drink.abv)
        }

        /// Orders rows with the same count and latest log, so the list never depends on input order.
        func precedes(_ other: Key) -> Bool {
            (name ?? category ?? "", volume, strength)
                < (other.name ?? other.category ?? "", other.volume, other.strength)
        }
    }

    /// The drinks with the most portions; ties go to the one logged last.
    static func top(_ limit: Int, of drinks: [LoggedDrink]) -> [RankedDrink] {
        let rows = Dictionary(grouping: drinks, by: Key.init).compactMap { key, logs -> (key: Key, row: RankedDrink)? in
            guard let newest = logs.max(by: { $0.date < $1.date }) else { return nil }
            return (key, RankedDrink(
                name: newest.name, category: newest.category, icon: newest.icon, volumeMl: newest.volumeMl,
                abv: newest.abv, count: logs.reduce(0) { $0 + $1.count }, lastLogged: newest.date))
        }
        let sorted = rows.sorted { a, b in
            if a.row.count != b.row.count { return a.row.count > b.row.count }
            if a.row.lastLogged != b.row.lastLogged { return a.row.lastLogged > b.row.lastLogged }
            return a.key.precedes(b.key)
        }
        return sorted.prefix(limit).map(\.row)
    }
}
