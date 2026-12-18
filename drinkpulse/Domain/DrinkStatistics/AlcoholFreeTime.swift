import Foundation

/// Alcohol-free days of a period, also as months put together (plan 0053, rule 10).
nonisolated struct AlcoholFreeTime: Equatable, Sendable {
    let free: Int
    let counted: Int

    /// 30.4375 days is the average month. Below half a month this is 0.
    var months: Int { Int((Double(free) / 30.4375).rounded()) }
}

nonisolated extension AlcoholFreeTime {
    init?(rule: AlcoholFreeDayRule, days: [Date], grams: (Date) -> Double) {
        let result = rule.alcoholFreeDays(in: days, grams: grams)
        guard result.total > 0 else { return nil }
        free = result.count
        counted = result.total
    }
}
