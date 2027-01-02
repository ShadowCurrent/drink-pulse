import Foundation

nonisolated struct DrinksByDayResult: Equatable, Sendable {
    /// Portions, as in Your Drinks.
    let drinks: Int
    /// Days with at least one of these drinks.
    let days: Int
}

/// Adds up the drinks of a `DrinksByDayChoice`, in any order and any number of parts. A drink counts as in
/// `LoggedDrink`, which the widget cannot use: it also takes the name and the icon, and the widget reads neither.
nonisolated struct DrinksByDayTally {
    private let choice: DrinksByDayChoice
    private let now: Date
    private let calendar: Calendar
    /// The own days of all drinks, because the last one decides where the window ends.
    private var drinkDays: Set<Date> = []
    private var countByDay: [Date: Int] = [:]

    init(choice: DrinksByDayChoice, now: Date, calendar: Calendar) {
        self.choice = choice
        self.now = now
        self.calendar = calendar
    }

    mutating func add(_ drink: ConsumptionEvent) {
        let day = drink.day(in: calendar)
        drinkDays.insert(day)
        guard drink.volumeMl > 0, drink.quantity > 0, LowAlcoholChoice(abv: drink.abv) != .zero,
              choice.type == nil || choice.type == DrinkTypeGroup(category: drink.category),
              choice.days.contains(day, in: calendar)
        else { return }
        countByDay[day, default: 0] += drink.countedQuantity
    }

    /// Nil when the calendar cannot tell the period.
    var result: DrinksByDayResult? {
        guard let window = choice.period.window(now: now, drinkDays: drinkDays, calendar: calendar) else { return nil }
        let counts = countByDay.filter { window.contains($0.key) }
        return DrinksByDayResult(drinks: counts.values.reduce(0, +), days: counts.count)
    }
}
