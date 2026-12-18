import Foundation

nonisolated struct GuidelineLimits: Sendable {
    let dailyGrams: Double
    let weeklyGrams: Double

    var effectiveDailyGrams: Double {
        dailyGrams > 0 ? dailyGrams : weeklyGrams / 7
    }

    /// The limit for a whole period: the weekly limit spread over its days. Never the daily limit
    /// times the days, because most guidelines allow less per week than seven daily limits.
    func periodLimitGrams(days: Int) -> Double {
        weeklyGrams / 7 * Double(days)
    }
}
