import Foundation

/// How a typical day with alcohol looks (plan 0053, rules 5 to 7).
nonisolated struct DrinkingHabits: Equatable, Sendable {
    nonisolated struct TypicalBreak: Equatable, Sendable {
        /// Median of the real breaks, half up; 0 when there was no break.
        let days: Int
        /// Number of breaks of at least one day.
        let count: Int
    }

    let drinkCount: Int
    let dayCount: Int
    let pureMlPerDay: Double
    /// `nil` with fewer than two days with alcohol.
    let typicalBreak: TypicalBreak?
    /// Days with one, two, three, and four or more drinks.
    let buckets: [Int]

    var drinksPerDay: Double { Double(drinkCount) / Double(dayCount) }

    init?(drinks: [LoggedDrink], calendar: Calendar) {
        guard !drinks.isEmpty else { return nil }
        let countByDay = drinks.reduce(into: [Date: Int]()) { $0[$1.day, default: 0] += $1.count }
        drinkCount = countByDay.values.reduce(0, +)
        dayCount = countByDay.count
        pureMlPerDay = drinks.reduce(0) { $0 + $1.pureMl } / Double(countByDay.count)
        typicalBreak = Self.typicalBreak(between: countByDay.keys.sorted(), calendar: calendar)
        buckets = countByDay.values.reduce(into: [0, 0, 0, 0]) { $0[min($1, 4) - 1] += 1 }
    }

    private static func typicalBreak(between days: [Date], calendar: Calendar) -> TypicalBreak? {
        guard days.count >= 2 else { return nil }
        // Day numbers, not elapsed time: a day that starts at 01:00 after a clock change is one day.
        let numbers = days.compactMap { calendar.ordinality(of: .day, in: .era, for: $0) }
        let breaks = zip(numbers.dropFirst(), numbers).map { $0 - $1 - 1 }.filter { $0 > 0 }.sorted()
        guard !breaks.isEmpty else { return TypicalBreak(days: 0, count: 0) }
        // The two middle values are the same one for an odd count; + 1 rounds a half up.
        let middle = breaks[(breaks.count - 1) / 2] + breaks[breaks.count / 2]
        return TypicalBreak(days: (middle + 1) / 2, count: breaks.count)
    }
}
