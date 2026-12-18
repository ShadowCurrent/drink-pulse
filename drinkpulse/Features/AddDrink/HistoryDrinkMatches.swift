import Foundation

/// Groups the events that match the Add Drink search into the drinks to offer.
enum HistoryDrinkMatches {
    private struct Key: Hashable {
        let category: DrinkCategory
        let name: String
        let abvPermille: Int
    }

    /// One row per category, trimmed name (ignoring case) and strength as displayed (0.1 %).
    /// `events` must be sorted newest first; rows keep that order. The volume is the most
    /// frequent one among the row's events, the most recently used one on a tie.
    static func make(from events: [ConsumptionEvent], limit: Int = 10) -> [RecentDrink] {
        var order: [Key] = []
        var groups: [Key: [ConsumptionEvent]] = [:]
        for event in events {
            guard let name = RecentDrinks.trimmedName(event.customName) else { continue }
            let key = Key(
                category: event.category,
                name: name.lowercased(),
                abvPermille: DrinkServingOptions.permille(event.abv)
            )
            if groups[key] == nil { order.append(key) }
            groups[key, default: []].append(event)
        }
        return order.prefix(limit).compactMap { key in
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

    private static func mostFrequentVolume(in events: [ConsumptionEvent]) -> Double? {
        var counts: [Double: Int] = [:]
        for event in events { counts[event.volumeMl, default: 0] += 1 }
        let top = counts.values.max()
        return events.first { counts[$0.volumeMl] == top }?.volumeMl
    }
}
