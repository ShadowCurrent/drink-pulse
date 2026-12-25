import Foundation

/// A logged drink as the Your Drinks statistics see it (plan 0053). `init?` gives no snapshot for a
/// drink without alcohol, so no figure about alcohol can count it; those have `alcoholFree` (plan 0054).
nonisolated struct LoggedDrink: Equatable, Sendable {
    /// The own day of the drink, as a start of day in the calendar of the phone (plan 0055).
    let day: Date
    let date: Date
    /// Trimmed custom name, `nil` when the drink has none.
    private(set) var name: String?
    let category: DrinkCategory
    let icon: String
    /// Volume of one portion.
    let volumeMl: Double
    let abv: Double
    /// Identical portions in this log.
    let count: Int

    var totalMl: Double { volumeMl * Double(count) }
    /// Pure alcohol in all portions. Grams are this times a density, which stays with the caller.
    var pureMl: Double { totalMl * abv }
    var type: DrinkTypeGroup { DrinkTypeGroup(category: category) }

    /// Without its name when that only repeats the name of the category (ignoring case): "beer" on a
    /// beer says the same as no name, "Beer" on a wine does not.
    func droppingName(equalTo categoryName: String) -> LoggedDrink {
        guard name?.lowercased() == categoryName.lowercased() else { return self }
        var drink = self
        drink.name = nil
        return drink
    }
}

extension LoggedDrink {
    @MainActor
    init?(_ event: ConsumptionEvent, calendar: Calendar) {
        guard LowAlcoholChoice(abv: event.abv) != .zero else { return nil }
        self.init(anyStrength: event, calendar: calendar)
    }

    /// The other half of `init?`: a snapshot of a 0 % drink, `nil` for a drink with any alcohol.
    @MainActor
    static func alcoholFree(_ event: ConsumptionEvent, calendar: Calendar) -> LoggedDrink? {
        guard LowAlcoholChoice(abv: event.abv) == .zero else { return nil }
        return LoggedDrink(anyStrength: event, calendar: calendar)
    }

    @MainActor
    private init?(anyStrength event: ConsumptionEvent, calendar: Calendar) {
        guard event.volumeMl > 0, event.quantity > 0 else { return nil }
        let name = event.customName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.init(day: event.day(in: calendar), date: event.consumptionDate,
                  name: name.isEmpty ? nil : name, category: event.category, icon: event.icon,
                  volumeMl: event.volumeMl, abv: max(0, event.abv), count: event.countedQuantity)
    }
}
