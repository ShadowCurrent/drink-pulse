import Foundation

/// The lightest and the heaviest finished month of a window (plan 0053, rule 11).
nonisolated struct MonthExtremes: Equatable, Sendable {
    nonisolated struct Month: Equatable, Sendable {
        let start: Date
        let grams: Double
    }

    /// Finished months that started inside the window, oldest first.
    let months: [Month]
    let lightest: Month
    let heaviest: Month

    /// `gramsByDay` is keyed by start of day. The window starts at the first log at the earliest, so
    /// the month of the first log competes only when it was logged from its first day.
    init?(gramsByDay: [Date: Double], window: ClosedRange<Date>, today: Date, calendar: Calendar) {
        var months: [Month] = []
        var next = calendar.dateInterval(of: .month, for: window.lowerBound)
        while let month = next, month.end <= today, month.start <= window.upperBound {
            if month.start >= window.lowerBound {
                let days = calendar.days(in: month.start...month.end.addingTimeInterval(-1))
                months.append(Month(start: month.start, grams: days.reduce(0) { $0 + (gramsByDay[$1] ?? 0) }))
            }
            next = calendar.dateInterval(of: .month, for: month.end)
        }
        // Compared in whole micrograms, so floating-point noise cannot decide a tie.
        func micrograms(_ month: Month) -> Double { (month.grams * 1_000_000).rounded() }
        guard months.count >= 2,
              let least = months.map(micrograms).min(), let most = months.map(micrograms).max(), least < most,
              let lightest = months.last(where: { micrograms($0) == least }),
              let heaviest = months.last(where: { micrograms($0) == most }) else { return nil }
        self.months = months
        self.lightest = lightest
        self.heaviest = heaviest
    }
}
