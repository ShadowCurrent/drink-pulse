import Foundation

/// Every figure of Your Drinks for one period (plan 0053). A part that the period hides, or that
/// has nothing to show, is `nil`, so the views only check for a value.
struct YourDrinksReport: Equatable {
    var drinkCount = 0
    var dayCount = 0
    var top: [RankedDrink] = []
    var split = DrinkTypeSplit(drinks: [])
    var byMonth: DrinkTypesByMonth?
    var habits: DrinkingHabits?
    var weekend: WeekendShare?
    var change: ConsumptionChange?
    var alcoholFree: AlcoholFreeTime?
    var extremes: MonthExtremes?
    var walk: WalkEquivalent?
    var previousWalk: WalkEquivalent?
    var glass = GlassContents(drinks: [])

    /// Without drinks the card is hidden.
    var hasDrinks: Bool { drinkCount > 0 }
}

extension YourDrinksReport {
    /// `window` holds the counted days of the period, `previous` the whole period before it (`nil` in
    /// All Time). Drinks outside both, such as ones dated after today, are ignored.
    init(drinks all: [LoggedDrink], period: InsightsPeriod, window: ClosedRange<Date>?, previous: ClosedRange<Date>?,
         today: Date, rule: AlcoholFreeDayRule, density: Double, calendar: Calendar) {
        guard let window else { return }
        let drinks = all.filter { window.contains($0.day) }
        let pureMlByDay = drinks.reduce(into: [Date: Double]()) { $0[$1.day, default: 0] += $1.pureMl }
        let days = calendar.days(in: window)

        drinkCount = drinks.reduce(0) { $0 + $1.count }
        dayCount = pureMlByDay.count
        top = DrinkRanking.top(5, of: drinks)
        split = DrinkTypeSplit(drinks: drinks)
        glass = GlassContents(drinks: drinks)
        walk = WalkEquivalent(pureMl: glass.pureMl, days: days.count)
        alcoholFree = AlcoholFreeTime(rule: rule, days: days) { pureMlByDay[$0] ?? 0 }

        if let previous {
            let before = all.filter { previous.contains($0.day) }
            change = ConsumptionChange(current: drinks, previous: before, density: density)
            previousWalk = WalkEquivalent(pureMl: GlassContents(drinks: before).pureMl, days: 1)
        }
        if period != .week {
            habits = DrinkingHabits(drinks: drinks, calendar: calendar)
            weekend = WeekendShare(drinks: drinks, window: window, calendar: calendar)
        }
        if period == .year || period == .allTime {
            byMonth = DrinkTypesByMonth(drinks: drinks, window: window, today: today,
                                        mode: period == .year ? .year : .allTime, calendar: calendar)
            extremes = MonthExtremes(gramsByDay: pureMlByDay.mapValues { $0 * density }, window: window, today: today,
                                     calendar: calendar)
        }
    }
}
