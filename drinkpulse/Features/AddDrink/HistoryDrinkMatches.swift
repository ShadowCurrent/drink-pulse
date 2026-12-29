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
    /// among the row's events, the most recently used one on a tie.
    static func make(from events: [ConsumptionEvent], query: String = "", limit: Int = 10) -> [RecentDrink] {
        var order: [Key] = []
        var groups: [Key: [ConsumptionEvent]] = [:]
        for event in events {
            guard let name = RecentDrinks.trimmedName(event.customName) else { continue }
            let key = Key(
                category: event.category,
                name: name.lowercased(),
                strength: AlcoholStrength.comparisonKey(event.abv)
            )
            if groups[key] == nil { order.append(key) }
            groups[key, default: []].append(event)
        }
        return exactNamesFirst(order, query: query).prefix(limit).compactMap { key in
            guard let group = groups[key], let newest = group.first else { return nil }
            return RecentDrink(
                category: newest.category,
                icon: newest.icon,
                volumeMl: mostFrequentVolume(in: group) ?? newest.volumeMl,
                abv: newest.abv,
                customName: RecentDrinks.trimmedName(newest.customName)
            )
        }
    }

    private static func exactNamesFirst(_ keys: [Key], query: String) -> [Key] {
        guard let query = RecentDrinks.trimmedName(query) else { return keys }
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
