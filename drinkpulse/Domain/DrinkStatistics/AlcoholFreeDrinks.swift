import Foundation

/// The 0 % drinks of a period (plan 0054), kept apart from every figure about alcohol.
nonisolated struct AlcoholFreeDrinks: Equatable, Sendable {
    /// Portions, not logs.
    let count: Int
    /// Different days with at least one of them. Such a day can also have alcohol.
    let days: Int
    let top: RankedDrink
}

nonisolated extension AlcoholFreeDrinks {
    /// `nil` when no drink is inside the window.
    init?(drinks all: [LoggedDrink], window: ClosedRange<Date>) {
        let drinks = all.filter { window.contains($0.day) }
        guard let top = DrinkRanking.top(1, of: drinks).first else { return nil }
        self.init(count: drinks.reduce(0) { $0 + $1.count }, days: Set(drinks.map(\.day)).count, top: top)
    }
}
