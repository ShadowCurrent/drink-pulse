import Foundation

/// A logged drink with alcohol, as the Your Drinks statistics see it (plan 0053). A drink without
/// alcohol gives no snapshot, so no figure can count it.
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
        guard event.volumeMl > 0, event.abv > 0, event.quantity > 0 else { return nil }
        let name = event.customName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.init(day: calendar.startOfDay(for: event.consumptionDate), date: event.consumptionDate,
                  name: name.isEmpty ? nil : name, category: event.category, icon: event.icon,
                  volumeMl: event.volumeMl, abv: event.abv, count: event.quantity)
    }
}
