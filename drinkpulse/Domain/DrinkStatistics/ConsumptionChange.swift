import Foundation

/// Grams of a period against the period before it, in total and per drink type (plan 0053, rule 9).
nonisolated struct ConsumptionChange: Equatable, Sendable {
    nonisolated enum Kind: Equatable, Sendable { case less, more, same, noPrevious }

    nonisolated struct TypeChange: Equatable, Sendable {
        let type: DrinkTypeGroup
        let grams: Double
    }

    /// A change of at most 1 % (inclusive) reads as "the same", here and in the Insights trend.
    /// The tiny allowance keeps floating-point noise from deciding at exactly 1 %.
    static func isUnchanged(fraction: Double) -> Bool {
        abs(fraction) <= 0.01 + 1e-9
    }

    let kind: Kind
    /// Current minus previous.
    let grams: Double
    /// Types on either side, in chart order. They add up to `grams`.
    let byType: [TypeChange]

    /// The type that moved most in the direction of the total.
    var mainType: DrinkTypeGroup? {
        switch kind {
        case .less: byType.min { $0.grams < $1.grams }?.type
        case .more: byType.max { $0.grams < $1.grams }?.type
        case .same, .noPrevious: nil
        }
    }

    init?(current: [LoggedDrink], previous: [LoggedDrink], density: Double) {
        func grams(_ drinks: [LoggedDrink]) -> [DrinkTypeGroup: Double] {
            drinks.reduce(into: [:]) { $0[$1.type, default: 0] += $1.pureMl * density }
        }
        let (now, before) = (grams(current), grams(previous))
        guard !now.isEmpty || !before.isEmpty else { return nil }
        byType = DrinkTypeGroup.chartOrder.compactMap { type in
            guard now[type] != nil || before[type] != nil else { return nil }
            return TypeChange(type: type, grams: (now[type] ?? 0) - (before[type] ?? 0))
        }
        self.grams = byType.reduce(0) { $0 + $1.grams }
        let previousGrams = before.values.reduce(0, +)
        if previousGrams <= 0 {
            kind = .noPrevious
        } else if Self.isUnchanged(fraction: self.grams / previousGrams) {
            kind = .same
        } else {
            kind = self.grams < 0 ? .less : .more
        }
    }
}
