import Foundation

/// A drink the user logged before: a Recent row (D0047-4) or a history match in the Add Drink
/// search. It repeats the drink (type, serving, strength, name), never the occasion (count, date, notes,
/// price).
struct RecentDrink: Hashable, Identifiable {
    let category: DrinkCategory
    let icon: String
    let volumeMl: Double
    let abv: Double
    let customName: String?

    var id: DrinkIdentity {
        DrinkIdentity(category: category, volumeMl: volumeMl, abv: abv, name: customName)
    }
}

enum RecentDrinks {
    /// The newest distinct drinks in `events`, which must be sorted newest first. Two events are
    /// the same drink when their `DrinkIdentity` is equal; the count is ignored. `excluded` drinks do
    /// not use up the limit.
    static func make(
        from events: [ConsumptionEvent], limit: Int = 3, excluding excluded: Set<DrinkIdentity> = []
    ) -> [RecentDrink] {
        var seen = excluded
        var result: [RecentDrink] = []
        for event in events {
            guard result.count < limit else { break }
            let drink = RecentDrink(
                category: event.category,
                icon: event.icon,
                volumeMl: event.volumeMl,
                abv: event.abv,
                customName: DrinkIdentity.trimmedName(event.customName)
            )
            if seen.insert(drink.id).inserted {
                result.append(drink)
            }
        }
        return result
    }
}
