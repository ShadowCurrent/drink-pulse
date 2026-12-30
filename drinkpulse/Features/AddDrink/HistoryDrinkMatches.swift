import Foundation

/// Groups the events that match the Add Drink search into the drinks to offer.
enum HistoryDrinkMatches {
    private struct Key: Hashable {
        let category: DrinkCategory
        let name: String
        let strength: Double
    }

    /// One row per category, trimmed name (ignoring case) and exact strength.
    /// `events` must be sorted newest first; rows keep that order, but names that are exactly `query`
    /// come before the others, so the limit cannot hide them. The volume is the most frequent one
    /// among the row's events, the most recently used one on a tie. A row equal to one of `excluded` is
    /// left out before the limit applies.
    static func make(
        from events: [ConsumptionEvent], query: String, limit: Int = 10, excluding excluded: Set<DrinkIdentity> = []
    ) -> [RecentDrink] {
        var order: [Key] = []
        var groups: [Key: [ConsumptionEvent]] = [:]
        for event in events {
            guard let name = DrinkIdentity.trimmedName(event.customName) else { continue }
            let key = Key(
                category: event.category,
                name: name.lowercased(),
                strength: AlcoholStrength.comparisonKey(event.abv)
            )
            if groups[key] == nil { order.append(key) }
            groups[key, default: []].append(event)
        }
        var rows: [RecentDrink] = []
        for key in exactNamesFirst(order, query: query) {
            guard rows.count < limit else { break }
            guard let group = groups[key], let newest = group.first else { continue }
            let row = RecentDrink(
                category: newest.category,
                icon: newest.icon,
                volumeMl: mostFrequentVolume(in: group) ?? newest.volumeMl,
                abv: newest.abv,
                customName: DrinkIdentity.trimmedName(newest.customName)
            )
            if !excluded.contains(row.id) { rows.append(row) }
        }
        return rows
    }

    private static func exactNamesFirst(_ keys: [Key], query: String) -> [Key] {
        guard let query = DrinkIdentity.trimmedName(query) else { return keys }
        // A set, so a name with several strengths is matched once.
        let exactNames = Set(keys.map(\.name)).filter { SearchTextMatcher.isWholeMatch($0, query: query) }
        return keys.filter { exactNames.contains($0.name) } + keys.filter { !exactNames.contains($0.name) }
    }

    private static func mostFrequentVolume(in events: [ConsumptionEvent]) -> Double? {
        var counts: [Double: Int] = [:]
        for event in events { counts[event.volumeMl, default: 0] += 1 }
        let top = counts.values.max()
        return events.first { counts[$0.volumeMl] == top }?.volumeMl
    }
}
