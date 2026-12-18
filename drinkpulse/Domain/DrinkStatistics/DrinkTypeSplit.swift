import Foundation

/// Portions per drink type with whole percentages that add up to 100.
nonisolated struct DrinkTypeSplit: Equatable, Sendable {
    nonisolated struct Part: Equatable, Sendable {
        let type: DrinkTypeGroup
        let count: Int
        let percent: Int
    }

    let parts: [Part]

    /// Largest remainder: every share is rounded down, then the missing points go to the largest
    /// remainders, in chart order on a tie. Integer arithmetic, so equal shares tie exactly.
    init(drinks: [LoggedDrink]) {
        var counts: [DrinkTypeGroup: Int] = [:]
        for drink in drinks { counts[drink.type, default: 0] += drink.count }
        let present = DrinkTypeGroup.chartOrder.compactMap { type in counts[type].map { (type: type, count: $0) } }
        let total = present.reduce(0) { $0 + $1.count }
        guard total > 0 else {
            parts = []
            return
        }
        var percents = present.map { $0.count * 100 / total }
        let byRemainder = present.indices.sorted {
            let (a, b) = (present[$0].count * 100 % total, present[$1].count * 100 % total)
            return a == b ? $0 < $1 : a > b
        }
        for index in byRemainder.prefix(100 - percents.reduce(0, +)) { percents[index] += 1 }
        parts = zip(present, percents).map { Part(type: $0.type, count: $0.count, percent: $1) }
    }
}
