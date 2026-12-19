import Foundation

/// A logged drink as the Your Drinks statistics see it (plan 0053). `init?` gives no snapshot for a
/// drink without alcohol, so no figure about alcohol can count it; those have `alcoholFree` (plan 0054).
nonisolated struct LoggedDrink: Equatable, Sendable {
    /// Start of the local calendar day.
    let day: Date
    let date: Date
    /// Trimmed custom name, `nil` when the drink has none.
    let name: String?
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
        self.init(day: calendar.startOfDay(for: event.consumptionDate), date: event.consumptionDate,
                  name: name.isEmpty ? nil : name, category: event.category, icon: event.icon,
                  volumeMl: event.volumeMl, abv: max(0, event.abv), count: event.quantity)
    }
}
